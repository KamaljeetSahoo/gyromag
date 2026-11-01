import Foundation
import simd

/// A scripted drive for the Simulator and the tests: the phone upright on its mount, leaning
/// back a little, the car pulling away, cruising, bending, stopping. Produces exactly what
/// Core Motion and Core Location would.
public struct DemoDrive: Sendable {
    /// One stretch of road: how long, and the pull.
    public struct Leg: Sendable {
        public var seconds: Double
        public var longitudinal: Double
        public var lateral: Double

        public init(_ seconds: Double, lon: Double, lat: Double = 0) {
            self.seconds = seconds
            self.longitudinal = lon
            self.lateral = lat
        }
    }

    /// Still, a gentle drive-off and stop (forward is learned here), still, a hard pull to about
    /// 108 km/h, cruise, right bend, left bend, hard stop, still.
    public static let script: [Leg] = [
        Leg(2, lon: 0),
        Leg(4, lon: 0.25),
        Leg(4, lon: -0.25),
        Leg(3, lon: 0),
        Leg(9, lon: 0.35),
        Leg(5, lon: 0),
        Leg(4, lon: 0, lat: 0.6),
        Leg(1.5, lon: 0),
        Leg(4, lon: 0, lat: -0.5),
        Leg(2, lon: 0),
        Leg(4, lon: -0.9),
        Leg(4, lon: 0),
    ]

    public var legs: [Leg]
    /// How far back the phone leans on its mount, radians.
    public var lean: Double = 25 * .pi / 180
    /// Readings a second.
    public var rate: Double = 50

    public init(legs: [Leg] = DemoDrive.script) {
        self.legs = legs
    }

    public var duration: Double { legs.reduce(0) { $0 + $1.seconds } }

    /// The script's own pull at a moment, looping.
    public func pull(at time: Double) -> (lon: Double, lat: Double) {
        var t = time.truncatingRemainder(dividingBy: max(duration, 0.001))
        for leg in legs {
            if t < leg.seconds {
                // Ease in and out over a quarter second, as a real pedal does.
                let edge = min(t, leg.seconds - t, 0.25) / 0.25
                return (leg.longitudinal * edge, leg.lateral * edge)
            }
            t -= leg.seconds
        }
        return (0, 0)
    }

    /// Gravity in the phone's frame, for a phone upright and leaning back by `lean`.
    public var gravity: Vec3 { Vec3(0, -cos(lean), -sin(lean)) }

    /// The reading for a pull, with a little vibration.
    public func sample(at t: Double, lon: Double, lat: Double, speed: Double, noise: Double = 0.012) -> MotionSample {
        // True acceleration in the car: forward and right. In the phone's frame x is right, y leans
        // forward with the top, z (the screen) leans up and points back.
        let trueDevice = Vec3(lat, lon * sin(lean), -lon * cos(lean))
        let reading = Convention.measured(trueDevice)
        let shake = Vec3(Self.wobble(t * 37), Self.wobble(t * 41 + 1), Self.wobble(t * 43 + 2)) * (noise + speed * 0.0004)
        return MotionSample(t: t, gravity: gravity, userAcceleration: reading + shake, rotationRate: Vec3(0, lat * 0.3, 0))
    }

    /// A deterministic jitter in -1…1.
    public static func wobble(_ x: Double) -> Double {
        sin(x) * 0.6 + sin(x * 2.7) * 0.4
    }

    /// Where the scripted car is: metres east and north of a corner of Cupertino, and its
    /// heading, turned by each bend as a real car would at that speed.
    public struct Car: Sendable {
        public var east = 0.0
        public var north = 0.0
        public var heading = 20.0
        public static let origin = (latitude: 37.3349, longitude: -122.0090)

        public init() {}

        public mutating func advance(speed: Double, lateralG: Double, dt: Double) {
            guard speed > 0.5 else { return }
            heading += lateralG * SpeedFuser.g / max(speed, 3) * dt * 180 / .pi
            east += speed * dt * sin(heading * .pi / 180)
            north += speed * dt * cos(heading * .pi / 180)
        }

        /// What the compass would say here: the heading, bent twelve degrees by the car's steel.
        public var compassHeading: Double {
            (heading + 12 + 360).truncatingRemainder(dividingBy: 360)
        }

        /// The fix the phone would give here.
        public func fix(at t: Double, speed: Double) -> LocationFix {
            LocationFix(
                t: t,
                speed: speed + DemoDrive.wobble(t * 3) * 0.15,
                accuracy: 0.8,
                latitude: Self.origin.latitude + north / Route.metresPerDegree,
                longitude: Self.origin.longitude + east / (Route.metresPerDegree * cos(Self.origin.latitude * .pi / 180)),
                course: speed > 0.5 ? (heading + 360).truncatingRemainder(dividingBy: 360) : nil
            )
        }
    }

    /// Runs the whole script once through an engine, in clock time from `start`, with a fix a
    /// second. Returns the moment it ended.
    @discardableResult
    public func run(through engine: DriveEngine, from start: Double, cycles: Int = 1, seconds: Double? = nil) -> Double {
        var speed = 0.0
        var t = start
        var nextFix = start
        var car = Car()
        let dt = 1 / rate
        let total = seconds ?? duration * Double(cycles)
        var elapsed = 0.0
        while elapsed < total {
            let p = pull(at: elapsed)
            speed = max(0, speed + p.lon * SpeedFuser.g * dt)
            car.advance(speed: speed, lateralG: p.lat, dt: dt)
            engine.motion(sample(at: t, lon: p.lon, lat: p.lat, speed: speed))
            if t >= nextFix {
                engine.location(car.fix(at: t, speed: speed))
                engine.heading(car.compassHeading)
                nextFix += 1
            }
            t += dt
            elapsed += dt
        }
        return t
    }
}
