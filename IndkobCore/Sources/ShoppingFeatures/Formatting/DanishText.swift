import Foundation
import ShoppingDomain

// Every Danish label that belongs to a domain type is defined here.

extension Locale {
    static let danish = Locale(identifier: "da_DK")
}

extension Department {
    public var title: String {
        switch self {
        case .produce: "Frugt og grønt"
        case .dairy: "Mejeri"
        case .bakery: "Brød"
        case .pantry: "Kolonial"
        case .frozen: "Frost"
        case .household: "Husholdning"
        }
    }
}

extension ListSymbol {
    public var title: String {
        switch self {
        case .basket: "Kurv"
        case .party: "Fest"
        case .tools: "Værktøj"
        case .pharmacy: "Apotek"
        case .gift: "Gave"
        case .home: "Hjem"
        }
    }
}

extension MeasurementUnit {
    public var title: String {
        switch self {
        case .piece: "stk."
        case .gram: "g"
        case .kilogram: "kg"
        case .litre: "l"
        case .bag: "pose"
        }
    }
}

extension Quantity {
    /// "1,5"
    public var amountText: String {
        amount.formatted(.number.precision(.fractionLength(0...2)).locale(.danish))
    }

    /// "1,5 kg"
    public var text: String {
        let isPlural = unit == .bag && amount > 1
        return "\(amountText) \(isPlural ? "poser" : unit.title)"
    }
}

extension ShoppingList {
    /// "8 varer tilbage af 12"
    public var statusText: String {
        if items.isEmpty { return "Listen er tom" }
        if openItems.isEmpty { return "Alt er købt" }
        return "\(DanishText.itemCount(openItems.count)) tilbage af \(items.count)"
    }

    /// The list as plain text, for sharing in a message.
    public var shareText: String {
        ([name] + openItems.map { "• \($0.name), \($0.quantity.text)" }).joined(separator: "\n")
    }
}

public enum DanishText {
    /// "1 vare", "3 varer"
    public static func itemCount(_ count: Int) -> String {
        count == 1 ? "1 vare" : "\(count) varer"
    }

    /// "Avocado, letmælk, rugbrød og 5 andre"
    public static func summary(of items: [ShoppingItem], limit: Int = 3) -> String {
        let names = items.enumerated().map { index, item in
            index == 0 ? item.name : item.name.lowercased()
        }
        let hiddenCount = names.count - limit
        if hiddenCount > 0 {
            let others = hiddenCount == 1 ? "1 anden" : "\(hiddenCount) andre"
            return "\(names.prefix(limit).joined(separator: ", ")) og \(others)"
        }
        guard names.count > 1, let last = names.last else { return names.first ?? "" }
        return "\(names.dropLast().joined(separator: ", ")) og \(last)"
    }

    /// "I dag", "Torsdag" or "24. december"
    public static func day(_ date: Date?, now: Date = Date(), calendar: Calendar = .mondayFirst) -> String {
        guard let date else { return "Ingen dato" }
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: date)
        ).day ?? 0

        switch days {
        case 0: return "I dag"
        case 1: return "I morgen"
        case 2...6: return formatted(date, as: "EEEE", calendar: calendar).capitalizedFirstLetter
        default: return formatted(date, as: "d. MMMM", calendar: calendar)
        }
    }

    private static func formatted(_ date: Date, as format: String, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = .danish
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
}
