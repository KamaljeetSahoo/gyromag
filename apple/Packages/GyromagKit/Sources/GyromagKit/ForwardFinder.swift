import Foundation
import simd

/// Learns which way is forward, in the phone's frame, from the acceleration reading while the
/// GPS speed climbs (or falls: braking points the other way). Starts from the mount's guess and
/// says so until enough clear acceleration has agreed. Says so again when the readings stop
/// agreeing: a phone held in a hand has no one forward, and must not be read as if it had.
public struct ForwardFinder: Equatable, Sendable {
    /// Forward in the reading's sense, a unit vector in the phone's frame.
    public private(set) var forward: Vec3
    public private(set) var confirmed = false
    /// How much the samples agreed, 0 to 1, once there are any.
    public private(set) var coherence: Double = 0

    private var sum = Vec3()
    private var weight: Double = 0

    /// g·seconds of clear acceleration before forward counts as found: 0.15 g for 2 s.
    public static let needed = 0.3
    /// Below this the GPS is not clearly speeding up or slowing down (m/s²).
    public static let minimumTrend = 0.6
    /// Below this the reading is vibration, not the car (g).
    public static let minimumReading = 0.06
    /// Agreement needed to confirm.
    public static let minimumCoherence = 0.7
    /// Agreement below which a found forward is unsure again.
    public static let lapseCoherence = 0.5

    public init(guess: Vec3) {
        forward = simd_length(guess) > 0 ? simd_normalize(guess) : Vec3(0, 0, 1)
    }

    /// One reading, already flattened to the road's plane, with the GPS speed's trend (m/s²).
    public mutating func observe(horizontal reading: Vec3, speedTrend: Double, dt: Double) {
        guard abs(speedTrend) >= Self.minimumTrend else { return }
        let size = simd_length(reading)
        guard size >= Self.minimumReading, dt > 0 else { return }
        let sign = speedTrend > 0 ? 1.0 : -1.0
        sum += sign * reading * dt
        weight += size * dt
        // Keep the last stretch only, so a re-seated phone is learned again within a drive.
        if weight > 2 {
            let scale = 2 / weight
            sum *= scale
            weight = 2
        }
        coherence = weight > 0 ? simd_length(sum) / weight : 0
        guard weight >= Self.needed else { return }
        if coherence >= Self.minimumCoherence {
            forward = simd_normalize(sum)
            confirmed = true
        } else if coherence < Self.lapseCoherence {
            confirmed = false
        }
    }

    /// The person says it is the other way round.
    public mutating func flip() {
        forward = -forward
        sum = -sum
    }

    /// Start again from a new guess: the phone was moved on its mount.
    public mutating func reset(guess: Vec3) {
        self = ForwardFinder(guess: guess)
    }
}
