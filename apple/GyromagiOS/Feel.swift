import GyromagKit
import SwiftUI

/// The haptics, one meaning each: the system's own patterns, each answering something the person
/// did, and sparingly. Never while a drive is being measured: a buzz is a reading. They follow
/// Settings › Haptics: each asks for the switch the moment it would play, so off means none.
enum Feel {
    static var on: Bool { HapticsChoice.stored().isOn }

    /// A choice changed under the person's finger: a unit, forward flipped.
    static var choice: SensoryFeedback? { play(.selection) }
    /// A drive began: a firm tap.
    static var started: SensoryFeedback? { play(.impact(weight: .medium, intensity: 0.7)) }
    /// A drive ended and was kept.
    static var success: SensoryFeedback? { play(.success) }
    /// Something was taken away: a drive deleted.
    static var aside: SensoryFeedback? { play(.impact(weight: .medium, intensity: 0.5)) }
    /// The phone came to sit square to the world: one light tap, as a bubble settling.
    static var level: SensoryFeedback? { play(.impact(weight: .light, intensity: 0.4)) }
    /// Haptics switched on in Settings: one medium tap, so the person feels what they chose.
    static var switchedOn: SensoryFeedback? { play(.impact(weight: .medium, intensity: 0.7)) }

    private static func play(_ feedback: SensoryFeedback) -> SensoryFeedback? {
        on ? feedback : nil
    }
}

extension View {
    /// `.sensoryFeedback(Feel.choice, trigger:)`: Feel's optional, asked when the trigger changes
    /// rather than when the view is made, so the switch in Settings holds from the next tap.
    func sensoryFeedback<T: Equatable>(_ feedback: @autoclosure @escaping () -> SensoryFeedback?, trigger: T) -> some View {
        sensoryFeedback(trigger: trigger) { _, _ in feedback() }
    }
}
