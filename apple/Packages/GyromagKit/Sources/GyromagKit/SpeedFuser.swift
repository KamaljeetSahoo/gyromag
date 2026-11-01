import Foundation

/// Speed between GPS fixes: the accelerometer carries it forward, each fix pulls it back. At
/// rest (a fresh fix near zero, or no fix and nothing moving) it is pinned to zero, so a launch
/// starts from a true standstill.
///
/// Until forward is known the accelerometer cannot be read as speed, so the fuser rides the GPS
/// instead: each fix is taken as it is, and between fixes the speed runs on along the GPS's own
/// trend. Rougher, but never wrong by much.
public struct SpeedFuser: Equatable, Sendable {
    /// m/s, never negative.
    public private(set) var speed: Double = 0
    public private(set) var atRest = true
    /// When the last usable fix arrived, on the motion clock.
    public private(set) var lastFixAt: Double?
    public private(set) var lastFixSpeed: Double?

    private var stillFor: Double = 0
    private var previousFixAt: Double?
    private var previousFixSpeed: Double?
    /// m/s², from the last two fixes.
    private var trend: Double = 0

    public static let g = 9.80665
    /// A fix older than this no longer says anything about now.
    public static let fixLifetime = 3.0
    /// How quickly the shown speed closes on the GPS while the accelerometer is not trusted.
    public static let followTime = 0.25

    public init() {}

    public func hasFix(at t: Double) -> Bool {
        guard let lastFixAt else { return false }
        return t - lastFixAt < Self.fixLifetime
    }

    /// One motion sample: the car's longitudinal pull (g), its horizontal pull (g) and the time
    /// since the last sample. `trusted` says whether the pull is along a known forward; when it
    /// is not, the GPS alone carries the speed.
    public mutating func advance(longitudinalG: Double, horizontalG: Double, dt: Double, at t: Double, trusted: Bool = true) {
        let fix = hasFix(at: t)
        if trusted {
            speed = max(0, speed + longitudinalG * Self.g * dt)
        } else if fix, let lastFixAt, let lastFixSpeed {
            // Lean toward where the GPS is going, at half its trend, so the speed neither lags a
            // whole fix behind nor runs past the next one.
            let expected = max(0, lastFixSpeed + 0.5 * trend * (t - lastFixAt))
            speed += dt / (Self.followTime + dt) * (expected - speed)
        } else if !fix {
            // No fix and no trusted pull: whatever speed was left is not known to be real.
            speed += dt / (2 + dt) * (0 - speed)
        }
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
    /// (negative when unknown). `trusted` as for `advance`: an untrusted speed takes the fix as
    /// it is.
    public mutating func fix(speed gps: Double, accuracy: Double, at t: Double, trusted: Bool = true) {
        guard gps >= 0 else { return }
        if let previousFixAt, let previousFixSpeed, t > previousFixAt, t - previousFixAt < Self.fixLifetime {
            trend = (gps - previousFixSpeed) / (t - previousFixAt)
        } else {
            trend = 0
        }
        previousFixAt = t
        previousFixSpeed = gps
        lastFixAt = t
        lastFixSpeed = gps
        guard trusted else {
            speed = max(0, speed + 0.8 * (gps - speed))
            return
        }
        // A sharp fix is trusted more; a poor one nudges.
        let k: Double = accuracy < 0 ? 0.5 : accuracy < 1 ? 0.7 : accuracy < 3 ? 0.4 : 0.15
        speed = max(0, speed + k * (gps - speed))
    }
}
