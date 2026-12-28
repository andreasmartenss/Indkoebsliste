/// The unit an item is bought in.
public enum MeasurementUnit: String, Codable, CaseIterable, Sendable {
    case piece
    case gram
    case kilogram
    case litre
    case bag

    /// How much one tap on plus or minus changes the amount.
    public var step: Double {
        switch self {
        case .piece, .bag: 1
        case .gram: 50
        case .kilogram, .litre: 0.5
        }
    }

    /// The amount to start from when the unit is chosen.
    public var defaultAmount: Double {
        self == .gram ? 500 : 1
    }
}

/// An amount and its unit. The amount is always finite and above zero.
public struct Quantity: Codable, Hashable, Sendable {
    public let amount: Double
    public let unit: MeasurementUnit

    public static let single = Quantity(amount: 1, unit: .piece)

    public init(amount: Double, unit: MeasurementUnit) {
        self.amount = amount.isFinite && amount > 0 ? amount : unit.defaultAmount
        self.unit = unit
    }

    public init(unit: MeasurementUnit) {
        self.init(amount: unit.defaultAmount, unit: unit)
    }

    public func increased() -> Quantity {
        Quantity(amount: amount + unit.step, unit: unit)
    }

    /// Never goes below one step.
    public func decreased() -> Quantity {
        Quantity(amount: max(unit.step, amount - unit.step), unit: unit)
    }
}
