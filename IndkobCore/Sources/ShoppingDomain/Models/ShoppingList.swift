import Foundation

/// The icon a list is shown with. The app layer decides how each one looks.
public enum ListSymbol: String, Codable, CaseIterable, Sendable {
    case basket
    case party
    case tools
    case pharmacy
    case gift
    case home
}

public struct ShoppingList: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public var name: String
    public var symbol: ListSymbol
    /// The day the shopping is for, if there is one.
    public var date: Date?
    public internal(set) var items: [ShoppingItem]

    public init(
        id: UUID = UUID(),
        name: String,
        symbol: ListSymbol = .basket,
        date: Date? = nil,
        items: [ShoppingItem] = []
    ) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.date = date
        self.items = items
    }

    public var openItems: [ShoppingItem] { items.filter { !$0.isPurchased } }

    public var purchasedCount: Int { items.count - openItems.count }

    /// From 0 to 1. An empty list has no progress.
    public var progress: Double {
        items.isEmpty ? 0 : Double(purchasedCount) / Double(items.count)
    }

    public func item(withID id: ShoppingItem.ID) -> ShoppingItem? {
        items.first { $0.id == id }
    }

    public func item(named name: String) -> ShoppingItem? {
        let key = name.lookupKey
        return items.first { $0.name.lookupKey == key }
    }
}
