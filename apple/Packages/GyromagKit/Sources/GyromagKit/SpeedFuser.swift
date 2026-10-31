import Foundation

/// Speed between GPS fixes: the accelerometer carries it forward, each fix pulls it back. At
/// rest (a fresh fix near zero, or no fix and nothing moving) it is pinned to zero, so a launch
/// starts from a true standstill.
public struct SpeedFuser: Equatable, Sendable {
    /// m/s, never negative.
    public private(set) var speed: Double = 0
    public private(set) var atRest = true
    /// When the last usable fix arrived, on the motion clock.
    public private(set) var lastFixAt: Double?
    public private(set) var lastFixSpeed: Double?

    private var stillFor: Double = 0

    public static let g = 9.80665
    /// A fix older than this no longer says anything about now.
    public static let fixLifetime = 3.0

    public init() {}

    public func hasFix(at t: Double) -> Bool {
        guard let lastFixAt else { return false }
        return t - lastFixAt < Self.fixLifetime
    }

    /// One motion sample: the car's longitudinal pull (g), its horizontal pull (g) and the time
    /// since the last sample.
    public mutating func advance(longitudinalG: Double, horizontalG: Double, dt: Double, at t: Double) {
        speed = max(0, speed + longitudinalG * Self.g * dt)
        let fix = hasFix(at: t)
        let quiet = horizontalG < 0.03
        let slow = fix ? (lastFixSpeed ?? 0) < 0.5 : speed < 1.5
        if quiet && slow {
            stillFor += dt
        } else {
            stillFor = 0
        }
        let resting = stillFor > (fix ? 0.6 : 2.0)
        if resting { speed = 0 }
        atRest = resting
    }

    /// A GPS fix: speed in m/s (negative when the phone has none) and its accuracy in m/s
    /// (negative when unknown).
    public mutating func fix(speed gps: Double, accuracy: Double, at t: Double) {
        guard gps >= 0 else { return }
        lastFixAt = t
        lastFixSpeed = gps
        // A sharp fix is trusted more; a poor one nudges.
        let k: Double = accuracy < 0 ? 0.5 : accuracy < 1 ? 0.7 : accuracy < 3 ? 0.4 : 0.15
        speed = max(0, speed + k * (gps - speed))
    }
}
