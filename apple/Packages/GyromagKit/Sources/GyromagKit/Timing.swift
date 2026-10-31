import Foundation

/// One figure a drive produced: 0 to a speed, or 0 to a distance with the speed through the
/// trap, or a speed down to a stop with the distance it took.
public struct Mark: Equatable, Codable, Sendable, Hashable {
    public enum Kind: String, Codable, Sendable {
        /// From a standstill to `target` m/s, in `seconds`.
        case launchToSpeed
        /// From a standstill over `target` metres, in `seconds`, crossing at `trapSpeed` m/s.
        case launchToDistance
        /// From `target` m/s to a standstill, in `metres`.
        case brakeToStop
    }

    public var kind: Kind
    public var target: Double
    public var seconds: Double
    public var metres: Double
    public var trapSpeed: Double

    public init(kind: Kind, target: Double, seconds: Double = 0, metres: Double = 0, trapSpeed: Double = 0) {
        self.kind = kind
        self.target = target
        self.seconds = seconds
        self.metres = metres
        self.trapSpeed = trapSpeed
    }
}

/// Speeds and distances people time.
public enum Targets {
    public static let kmh50 = 50 / 3.6
    public static let kmh100 = 100 / 3.6
    public static let mph30 = 30 * 0.44704
    public static let mph60 = 60 * 0.44704
    public static let eighthMile = 201.168
    public static let quarterMile = 402.336

    public static let launchSpeeds = [kmh50, mph30, kmh100, mph60]
    public static let launchDistances = [eighthMile, quarterMile]
    public static let brakeSpeeds = [kmh100, mph60]

    /// Rolling at 1 km/h: the launch has begun.
    public static let rolling = 1 / 3.6
}

/// Times a launch from a standstill: each speed and distance the car reaches, interpolated
/// between samples so a 50 Hz clock reads to a hundredth.
public struct LaunchTimer: Sendable {
    public private(set) var marks: [Mark] = []
    /// The newest mark, for the line that announces it.
    public private(set) var latest: Mark?

    private var startT: Double?
    private var startDistance: Double = 0
    private var hitSpeeds: Set<Double> = []
    private var hitDistances: Set<Double> = []
    /// The car has stood still since the last run: only then does rolling start a launch, so
    /// a car already moving never gets a time it did not earn.
    private var stoodStill = false
    private var previous: (t: Double, speed: Double, distance: Double)?

    public init() {}

    public mutating func observe(t: Double, speed: Double, distance: Double, atRest: Bool) {
        defer { previous = (t, speed, distance) }
        if atRest {
            startT = nil
            hitSpeeds = []
            hitDistances = []
            stoodStill = true
            return
        }
        guard let p = previous, t > p.t else { return }
        if startT == nil {
            guard stoodStill, p.speed < Targets.rolling, speed >= Targets.rolling else { return }
            startT = Self.crossing(p.t, t, p.speed, speed, Targets.rolling)
            startDistance = p.distance
            stoodStill = false
        }
        guard let start = startT else { return }
        for target in Targets.launchSpeeds where !hitSpeeds.contains(target) && p.speed < target && speed >= target {
            hitSpeeds.insert(target)
            let at = Self.crossing(p.t, t, p.speed, speed, target)
            let mark = Mark(kind: .launchToSpeed, target: target, seconds: at - start)
            marks.append(mark)
            latest = mark
        }
        let ranBefore = p.distance - startDistance, ran = distance - startDistance
        for target in Targets.launchDistances where !hitDistances.contains(target) && ranBefore < target && ran >= target {
            hitDistances.insert(target)
            let at = Self.crossing(p.t, t, ranBefore, ran, target)
            let mark = Mark(kind: .launchToDistance, target: target, seconds: at - start, trapSpeed: speed)
            marks.append(mark)
            latest = mark
        }
    }

    static func crossing(_ t0: Double, _ t1: Double, _ v0: Double, _ v1: Double, _ target: Double) -> Double {
        guard v1 != v0 else { return t1 }
        return t0 + (target - v0) / (v1 - v0) * (t1 - t0)
    }
}

/// Measures a stop: from a target speed down to standing still, the distance it took.
public struct BrakingTimer: Sendable {
    public private(set) var marks: [Mark] = []
    public private(set) var latest: Mark?

    private var armed: [Double: Double] = [:]
    private var previous: (t: Double, speed: Double, distance: Double)?

    public init() {}

    public mutating func observe(t: Double, speed: Double, distance: Double, atRest: Bool) {
        defer { previous = (t, speed, distance) }
        guard let p = previous, t > p.t else { return }
        for target in Targets.brakeSpeeds {
            if p.speed >= target, speed < target {
                // Falling through the target: where it happened.
                let frac = (p.speed - target) / max(p.speed - speed, 1e-6)
                armed[target] = p.distance + frac * (distance - p.distance)
            } else if let _ = armed[target], speed > target + 0.5 {
                // Sped up again: not a stop.
                armed[target] = nil
            }
        }
        if atRest, !armed.isEmpty {
            for (target, from) in armed {
                let mark = Mark(kind: .brakeToStop, target: target, metres: max(0, distance - from))
                marks.append(mark)
                latest = mark
            }
            armed = [:]
        }
    }
}
