import Foundation

/// A first-order low pass with a time constant: vibration out, the car's pull in.
public struct Smoother: Equatable, Sendable {
    public private(set) var value: CarG = .zero
    public let timeConstant: Double
    private var primed = false

    public init(timeConstant: Double) {
        self.timeConstant = timeConstant
    }

    @discardableResult
    public mutating func update(_ input: CarG, dt: Double) -> CarG {
        guard primed else {
            value = input
            primed = true
            return value
        }
        let a = dt / (timeConstant + dt)
        value.longitudinal += a * (input.longitudinal - value.longitudinal)
        value.lateral += a * (input.lateral - value.lateral)
        value.vertical += a * (input.vertical - value.vertical)
        return value
    }

    public mutating func reset() {
        primed = false
        value = .zero
    }
}
