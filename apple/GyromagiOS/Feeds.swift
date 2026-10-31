import CoreLocation
import CoreMotion
import Foundation
import GyromagKit

/// Where readings come from: the phone's own sensors, or a scripted drive on the Simulator.
@MainActor
protocol SensorFeed: AnyObject {
    func start()
    func stop()
    /// Which way up the phone is held, so the compass reads the way the driver faces.
    func orient(_ orientation: CLDeviceOrientation)
}

extension SensorFeed {
    func orient(_ orientation: CLDeviceOrientation) {}
}

/// Core Motion at 50 a second and Core Location's speed, both into the engine. Motion arrives on
/// its own serial queue; fixes on the main thread; the engine locks.
@MainActor
final class LiveFeed: NSObject, SensorFeed, CLLocationManagerDelegate {
    let engine: DriveEngine
    /// Told whenever iOS says whether speed may be read.
    var onAuthorization: ((CLAuthorizationStatus) -> Void)?

    private let motion = CMMotionManager()
    private let location = CLLocationManager()
    private let queue: OperationQueue = {
        let q = OperationQueue()
        q.maxConcurrentOperationCount = 1
        q.qualityOfService = .userInteractive
        q.name = "gyromag.motion"
        return q
    }()

    static var hasSensors: Bool { CMMotionManager().isDeviceMotionAvailable }

    init(engine: DriveEngine) {
        self.engine = engine
        super.init()
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        location.activityType = .automotiveNavigation
        location.pausesLocationUpdatesAutomatically = false
        location.allowsBackgroundLocationUpdates = true
        location.showsBackgroundLocationIndicator = true
        // Upright on the mount, the screen to the driver: the heading is the way the driver faces.
        location.headingOrientation = .portrait
        location.headingFilter = 1
    }

    func start() {
        let engine = engine
        motion.deviceMotionUpdateInterval = 1 / 50
        motion.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: queue) { dm, _ in
            guard let dm else { return }
            engine.motion(MotionSample(
                t: dm.timestamp,
                gravity: Vec3(dm.gravity.x, dm.gravity.y, dm.gravity.z),
                userAcceleration: Vec3(dm.userAcceleration.x, dm.userAcceleration.y, dm.userAcceleration.z),
                rotationRate: Vec3(dm.rotationRate.x, dm.rotationRate.y, dm.rotationRate.z)
            ))
        }
        if location.authorizationStatus == .notDetermined {
            location.requestWhenInUseAuthorization()
        } else {
            onAuthorization?(location.authorizationStatus)
        }
        location.startUpdatingLocation()
        if CLLocationManager.headingAvailable() { location.startUpdatingHeading() }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        location.stopUpdatingLocation()
        location.stopUpdatingHeading()
    }

    func orient(_ orientation: CLDeviceOrientation) {
        location.headingOrientation = orientation
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        engine.heading(h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading)
    }

    /// Never the figure-of-eight sheet: the road corrects the compass while driving.
    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { false }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            onAuthorization?(status)
            if status == .authorizedWhenInUse || status == .authorizedAlways { location.startUpdatingLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Fixes carry wall-clock dates; the engine runs on the motion clock (seconds since boot).
        let bootOffset = Date().timeIntervalSinceReferenceDate - ProcessInfo.processInfo.systemUptime
        for l in locations {
            let placed = l.horizontalAccuracy >= 0
            engine.location(LocationFix(
                t: l.timestamp.timeIntervalSinceReferenceDate - bootOffset,
                speed: l.speed,
                accuracy: l.speedAccuracy,
                latitude: placed ? l.coordinate.latitude : nil,
                longitude: placed ? l.coordinate.longitude : nil,
                course: l.course >= 0 ? l.course : nil
            ))
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

/// The scripted drive, 50 a second on a background timer, looping. The Simulator's feed, and the
/// screens' stand-in for design review.
@MainActor
final class DemoFeed: SensorFeed {
    let engine: DriveEngine
    let demo = DemoDrive()
    /// Seconds into the script to begin.
    var startAt: Double = 0
    /// Whether GPS fixes come too; off, the screens show speed as a guess.
    var sendsFixes = true

    private var timer: DispatchSourceTimer?

    init(engine: DriveEngine) {
        self.engine = engine
    }

    func start() {
        stop()
        let engine = engine, demo = demo, sendsFixes = sendsFixes
        let queue = DispatchQueue(label: "gyromag.demo", qos: .userInteractive)
        let timer = DispatchSource.makeTimerSource(queue: queue)
        let dt = 1 / demo.rate
        var elapsed = startAt
        var speed = 0.0
        var nextFix = startAt
        var car = DemoDrive.Car()
        // Begun mid-script, the speed is what the script would have made by then.
        var warm = 0.0
        while warm < startAt {
            speed = max(0, speed + demo.pull(at: warm).lon * SpeedFuser.g * dt)
            warm += dt
        }
        timer.schedule(deadline: .now(), repeating: dt)
        timer.setEventHandler {
            let t = ProcessInfo.processInfo.systemUptime
            let p = demo.pull(at: elapsed)
            speed = max(0, speed + p.lon * SpeedFuser.g * dt)
            car.advance(speed: speed, lateralG: p.lat, dt: dt)
            engine.motion(demo.sample(at: t, lon: p.lon, lat: p.lat, speed: speed))
            // The compass speaks every reading, as a phone's does when turned.
            engine.heading(car.compassHeading)
            if sendsFixes, elapsed >= nextFix {
                engine.location(car.fix(at: t, speed: speed))
                nextFix += 1
            }
            elapsed += dt
        }
        timer.resume()
        self.timer = timer
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }
}
