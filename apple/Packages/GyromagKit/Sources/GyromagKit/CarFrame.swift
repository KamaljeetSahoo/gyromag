import Foundation
import simd

public typealias Vec3 = SIMD3<Double>

/// Acceleration in the car's own frame, in g. Forward is positive longitudinal (accelerating),
/// right is positive lateral (a right-hand bend), up is positive vertical.
public struct CarG: Equatable, Codable, Sendable {
    public var longitudinal: Double
    public var lateral: Double
    public var vertical: Double

    public init(longitudinal: Double = 0, lateral: Double = 0, vertical: Double = 0) {
        self.longitudinal = longitudinal
        self.lateral = lateral
        self.vertical = vertical
    }

    public static let zero = CarG()

    /// How hard the car is pulling in the road's plane.
    public var horizontal: Double { (longitudinal * longitudinal + lateral * lateral).squareRoot() }
}

/// How Core Motion's numbers point. `userAcceleration` is the reaction the phone feels, the way
/// a pendulum swings back when the car drives off: the negative of where the car is going. The
/// engine never relies on this: forward is learned from the reading itself while the GPS speed
/// climbs, so a wrong constant here only changes the first guess, and the person's Flip fixes
/// that in one tap.
public enum Convention {
    public static let readingIsReaction = true

    /// A true direction in the car, as the reading would show it.
    public static func measured(_ trueDirection: Vec3) -> Vec3 {
        readingIsReaction ? -trueDirection : trueDirection
    }
}

/// The car's axes written in the phone's. Built from gravity (which way is down) and the
/// direction the acceleration reading points when the car speeds up (`forward`, in the reading's
/// own sense). Right follows from the two, so every sign comes out right whichever way Core
/// Motion's numbers point.
public struct CarFrame: Equatable, Sendable {
    public let up: Vec3
    public let forward: Vec3
    public let right: Vec3

    /// Nil when gravity has not settled or `forward` points straight up or down (the phone is
    /// mid-move).
    public init?(gravity: Vec3, forward guess: Vec3) {
        let g = simd_length(gravity)
        guard g > 0.5 else { return nil }
        let up = -gravity / g
        var f = guess - simd_dot(guess, up) * up
        let fl = simd_length(f)
        guard fl > 0.05 else { return nil }
        f /= fl
        self.up = up
        self.forward = f
        self.right = simd_cross(f, up)
    }

    /// A reading in the phone's frame, in the car's.
    public func resolve(_ reading: Vec3) -> CarG {
        CarG(longitudinal: simd_dot(reading, forward), lateral: simd_dot(reading, right), vertical: simd_dot(reading, up))
    }

    /// The part of a reading that lies in the road's plane.
    public func horizontal(_ reading: Vec3) -> Vec3 {
        reading - simd_dot(reading, up) * up
    }
}

/// The first guess at forward, from how a phone sits on a car mount. The phone's axes: x to the
/// right, y to the top, z out of the screen.
public enum MountGuess {
    /// Upright on a MagSafe arm the screen faces the driver, so the back of the phone looks up
    /// the road. Flat on a tray the top of the phone does. Returned in the reading's sense.
    public static func forward(gravity: Vec3) -> Vec3 {
        let g = simd_length(gravity)
        guard g > 0.5 else { return Convention.measured(Vec3(0, 0, -1)) }
        let up = -gravity / g
        let screenNormal = Vec3(0, 0, 1)
        var horizontal = screenNormal - simd_dot(screenNormal, up) * up
        if simd_length(horizontal) > 0.35 {
            // Upright, or leaning back: the back of the phone points forward.
            return Convention.measured(-simd_normalize(horizontal))
        }
        // Flat: the top of the phone points forward.
        let top = Vec3(0, 1, 0)
        horizontal = top - simd_dot(top, up) * up
        guard simd_length(horizontal) > 0.05 else { return Convention.measured(Vec3(0, 1, 0)) }
        return Convention.measured(simd_normalize(horizontal))
    }
}
