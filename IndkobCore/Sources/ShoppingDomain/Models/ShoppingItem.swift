import Foundation

public struct ShoppingItem: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public var name: String
    public var note: String
    public var quantity: Quantity
    public var department: Department
    /// A weekly item comes back on the list when a new week starts.
    public var isWeekly: Bool
    /// When the item was ticked off, or `nil` while it still has to be bought.
    public internal(set) var purchasedAt: Date?

    public var isPurchased: Bool { purchasedAt != nil }

    public init(
        id: UUID = UUID(),
        name: String,
        note: String = "",
        quantity: Quantity = .single,
        department: Department,
        isWeekly: Bool = false,
        purchasedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.note = note
        self.quantity = quantity
        self.department = department
        self.isWeekly = isWeekly
        self.purchasedAt = purchasedAt
    }
}
