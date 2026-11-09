import Foundation
import simd

/// One motion reading, as Core Motion gives it: on the motion clock (seconds since boot), in g,
/// in the phone's frame.
public struct MotionSample: Equatable, Sendable {
    public var t: Double
    public var gravity: Vec3
    public var userAcceleration: Vec3
    /// rad/s.
    public var rotationRate: Vec3

    public init(t: Double, gravity: Vec3, userAcceleration: Vec3, rotationRate: Vec3) {
        self.t = t
        self.gravity = gravity
        self.userAcceleration = userAcceleration
        self.rotationRate = rotationRate
    }
}

/// One GPS fix, on the motion clock. Speed and accuracy in m/s; negative means none. Where it
/// was, in degrees, when the fix carried a place.
public struct LocationFix: Equatable, Sendable {
    public var t: Double
    public var speed: Double
    public var accuracy: Double
    public var latitude: Double?
    public var longitude: Double?
    /// Degrees clockwise from true north, when the fix carried one.
    public var course: Double?

    public init(t: Double, speed: Double, accuracy: Double, latitude: Double? = nil, longitude: Double? = nil, course: Double? = nil) {
        self.t = t
        self.speed = speed
        self.accuracy = accuracy
        self.latitude = latitude
        self.longitude = longitude
        self.course = course
    }
}

/// What the screens show. A value, copied out of the engine thirty times a second.
public struct Reading: Equatable, Sendable {
    public enum Forward: Equatable, Sendable {
        case guess
        case found
    }

    /// The pull now, smoothed for the eye.
    public var g: CarG = .zero
    /// The hardest horizontal pull since the drive (or the app) began.
    public var peak: CarG = .zero
    /// m/s.
    public var speed: Double = 0
    /// A GPS fix in the last few seconds stands behind the speed.
    public var speedKnown = false
    public var forward: Forward = .guess
    public var mountMoving = false
    public var atRest = true
    /// Seconds since the drive began, while one runs.
    public var elapsed: Double?
    /// Metres since the drive began, or since the app opened.
    public var distance: Double = 0
    public var recording: Bool { elapsed != nil }
    /// The figures that just landed, newest batch: "0–100 in 7.8 s". A stop lands two at once
    /// (100–0 and 60–0); the screen shows the one in its unit.
    public var latestMarks: [Mark] = []
    /// Whether any motion has arrived yet.
    public var live = false
    /// Which way the car points, degrees clockwise from north. The compass (magnetometer) the
    /// moment it speaks, so the rose turns in the hand; corrected by the GPS course while
    /// driving, since a car bends the compass. Without a compass, the course alone, held while
    /// still. Nil until either has spoken.
    public var heading: Double?
    /// Where the car has been lately, one point a fix, the last ten minutes.
    public var route: [PathPoint] = []
    /// How far the phone leans to one side, degrees, 0 when its edges stand square to the
    /// world (90, 180, 270 when turned on its side or upside down); nil when it lies flat.
    public var roll: Double?

    public init() {}
}

/// The engine: readings in, a `Reading` out, and a drive kept when asked. Plain Swift, no Core
/// Motion in it, so it runs on a Mac under test and on the Simulator from a scripted drive.
/// Safe to feed from any thread; `reading` and the drive calls lock the same way.
public final class DriveEngine: @unchecked Sendable {
    private let lock = NSLock()

    private var state = Reading()
    private var finder: ForwardFinder?
    /// The reading the learner sees: the road's plane only, vibration smoothed out.
    private var learnReading = Vec3()
    private var learnPrimed = false
    private var display = Smoother(timeConstant: 0.08)
    private var steady = Smoother(timeConstant: 0.15)
    private var fuser = SpeedFuser()
    private var launch = LaunchTimer()
    private var braking = BrakingTimer()
    private var recorder: DriveRecorder?
    private var bias = CarG.zero
    private var distance: Double = 0
    private var lastT: Double?
    private var movingUntil: Double = -1
    private var lastFix: LocationFix?
    private var trend: Double = 0
    private var trendAt: Double = -100
    private var peakHorizontal: Double = 0
    private var launchMarksSeen = 0
    private var brakeMarksSeen = 0
    private var routeBuffer: [PathPoint] = []
    private var driveStartDistance: Double = 0
    private var compass: Double?
    /// Degrees to add to the compass to match the road, learned while driving.
    private var compassCorrection: Double = 0
    private var correctionLearned = false

    /// Fixes the live route keeps: ten minutes at one a second.
    public static let routeLength = 600

    /// Spinning faster than this is a hand, not a car (rad/s).
    public static let handSpin = 1.8
    /// Time constant of the smoothing the forward learner sees (s).
    public static let learnTime = 0.15

    public init() {}

    public var reading: Reading {
        lock.lock(); defer { lock.unlock() }
        return state
    }

    // MARK: - Readings in

    public func motion(_ s: MotionSample) {
        lock.lock(); defer { lock.unlock() }
        let dt = lastT.map { min(max(s.t - $0, 0.001), 0.1) } ?? 0.02
        lastT = s.t
        state.live = true

        // A hand on the phone: say so, and learn forward again once it settles.
        state.roll = Self.roll(of: s.gravity)
        if simd_length(s.rotationRate) > Self.handSpin { movingUntil = s.t + 1.5 }
        let moving = s.t < movingUntil
        if state.mountMoving, !moving { finder = nil }
        state.mountMoving = moving
        if finder == nil {
            finder = ForwardFinder(guess: MountGuess.forward(gravity: s.gravity))
            bias = .zero
            learnPrimed = false
        }
        guard var finder, let frame = CarFrame(gravity: s.gravity, forward: finder.forward) else { return }

        // Vibration at 50 Hz would drown the car's pull in the learner's sum; smooth it first.
        let horizontal = frame.horizontal(s.userAcceleration)
        if learnPrimed {
            learnReading += dt / (Self.learnTime + dt) * (horizontal - learnReading)
        } else {
            learnReading = horizontal
            learnPrimed = true
        }
        if !moving, s.t - trendAt < 1.5 {
            finder.observe(horizontal: learnReading, speedTrend: trend, dt: dt)
        }
        self.finder = finder
        state.forward = finder.confirmed ? .found : .guess
        let trusted = finder.confirmed
        // The frame may have turned with what was learned.
        let resolved = (CarFrame(gravity: s.gravity, forward: finder.forward) ?? frame).resolve(s.userAcceleration)

        var g = steady.update(resolved, dt: dt)
        if fuser.atRest, !moving {
            // Standing still, anything left over is the sensor's own offset.
            let a = dt / (2 + dt)
            bias.longitudinal += a * (g.longitudinal - bias.longitudinal)
            bias.lateral += a * (g.lateral - bias.lateral)
        }
        g.longitudinal -= bias.longitudinal
        g.lateral -= bias.lateral
        var shown = display.update(resolved, dt: dt)
        shown.longitudinal -= bias.longitudinal
        shown.lateral -= bias.lateral

        // Until forward is known the pull cannot be read as speed: the GPS carries it alone.
        fuser.advance(longitudinalG: g.longitudinal, horizontalG: g.horizontal, dt: dt, at: s.t, trusted: trusted)
        distance += fuser.speed * dt
        if trusted {
            launch.observe(t: s.t, speed: fuser.speed, distance: distance, atRest: fuser.atRest)
            braking.observe(t: s.t, speed: fuser.speed, distance: distance, atRest: fuser.atRest)
        } else {
            // A time needs a speed worth the hundredth; the GPS alone is not. Wait for the next
            // standstill after forward is found.
            launch = LaunchTimer()
            braking = BrakingTimer()
            launchMarksSeen = 0
            brakeMarksSeen = 0
        }

        state.g = shown
        state.distance = distance - driveStartDistance
        state.speed = fuser.speed
        state.speedKnown = fuser.hasFix(at: s.t)
        state.atRest = fuser.atRest
        if g.horizontal > peakHorizontal {
            peakHorizontal = g.horizontal
            state.peak = g
        }
        var landed: [Mark] = []
        if launch.marks.count > launchMarksSeen {
            landed += launch.marks[launchMarksSeen...]
            launchMarksSeen = launch.marks.count
        }
        if braking.marks.count > brakeMarksSeen {
            landed += braking.marks[brakeMarksSeen...]
            brakeMarksSeen = braking.marks.count
        }
        if !landed.isEmpty {
            state.latestMarks = landed
            for mark in landed { recorder?.mark(mark) }
        }
        if var recorder {
            recorder.add(t: s.t, g: g, speed: fuser.speed, speedKnown: state.speedKnown, distance: distance)
            recorder.forward(confirmed: finder.confirmed)
            self.recorder = recorder
            state.elapsed = s.t - recorder.startedAt
        }
    }

    public func location(_ f: LocationFix) {
        lock.lock(); defer { lock.unlock() }
        guard f.speed >= 0 else { return }
        if let last = lastFix, f.t > last.t {
            trend = (f.speed - last.speed) / (f.t - last.t)
            trendAt = f.t
        }
        lastFix = f
        fuser.fix(speed: f.speed, accuracy: f.accuracy, at: f.t, trusted: finder?.confirmed ?? false)
        recorder?.fix(f)
        if let course = f.course, course >= 0, f.speed > 1.5 {
            if let compass {
                // The road knows better than a compass inside a car: learn the difference.
                let wanted = Route.turn(from: compass, to: course)
                if correctionLearned {
                    compassCorrection += 0.15 * Route.turn(from: compassCorrection, to: wanted)
                } else {
                    compassCorrection = wanted
                    correctionLearned = true
                }
                state.heading = Self.wrap(compass + compassCorrection)
            } else {
                state.heading = course
            }
        }
        if let latitude = f.latitude, let longitude = f.longitude {
            routeBuffer.append(PathPoint(t: f.t, latitude: latitude, longitude: longitude, speed: max(0, f.speed)))
            if routeBuffer.count > Self.routeLength { routeBuffer.removeFirst(routeBuffer.count - Self.routeLength) }
            state.route = routeBuffer
        }
    }

    /// The compass: degrees clockwise from north, as Core Location's heading gives it.
    public func heading(_ degrees: Double) {
        lock.lock(); defer { lock.unlock() }
        guard degrees >= 0 else { return }
        compass = degrees
        state.heading = Self.wrap(degrees + compassCorrection)
    }

    /// The lean of the phone's edges against gravity, as a bubble level would read it.
    static func roll(of gravity: Vec3) -> Double? {
        guard (gravity.x * gravity.x + gravity.y * gravity.y).squareRoot() > 0.3 else { return nil }
        return wrap(atan2(gravity.x, -gravity.y) * 180 / .pi)
    }

    /// Degrees off the nearest square angle (0, 90, 180, 270), 0 to 45.
    public static func offSquare(_ roll: Double) -> Double {
        let r = abs(roll.truncatingRemainder(dividingBy: 90))
        return min(r, 90 - r)
    }

    static func wrap(_ degrees: Double) -> Double {
        let d = degrees.truncatingRemainder(dividingBy: 360)
        return d < 0 ? d + 360 : d
    }

    // MARK: - The person

    /// Keep a drive from now. `now` on the motion clock, `date` on the wall clock.
    public func start(at now: Double, date: Date = Date()) {
        lock.lock(); defer { lock.unlock() }
        recorder = DriveRecorder(startedAt: now, started: date)
        driveStartDistance = distance
        peakHorizontal = 0
        state.peak = .zero
        state.latestMarks = []
        state.elapsed = 0
    }

    /// The drive so far, still running, for keeping as it goes. Nil when none is running.
    public func snapshot(date: Date = Date()) -> Drive? {
        lock.lock(); defer { lock.unlock() }
        return recorder?.finish(at: date)
    }

    /// Stop, and hand over what was kept. Nil when no drive was running.
    public func stop(date: Date = Date()) -> Drive? {
        lock.lock(); defer { lock.unlock() }
        defer {
            recorder = nil
            state.elapsed = nil
        }
        return recorder?.finish(at: date)
    }

    /// The person says forward is the other way.
    public func flipForward() {
        lock.lock(); defer { lock.unlock() }
        finder?.flip()
        steady.reset()
        display.reset()
        bias = .zero
    }

    /// Forget the peak marker.
    public func clearPeak() {
        lock.lock(); defer { lock.unlock() }
        peakHorizontal = 0
        state.peak = .zero
    }
}
