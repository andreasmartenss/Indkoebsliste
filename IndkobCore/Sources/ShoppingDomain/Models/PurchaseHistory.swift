/// Remembers what has been bought, so the app can suggest it again
/// with the quantity and department used last time.
public struct PurchaseHistory: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var name: String
        public var quantity: Quantity
        public var department: Department
        public var purchaseCount: Int
    }

    private var entries: [String: Entry]

    public init() {
        entries = [:]
    }

    public func entry(named name: String) -> Entry? {
        entries[name.lookupKey]
    }

    /// The items bought most often. Ties are sorted by name, so the order is stable.
    public func mostFrequent(limit: Int) -> [Entry] {
        let sorted = entries.values.sorted {
            ($1.purchaseCount, $0.name) < ($0.purchaseCount, $1.name)
        }
        return Array(sorted.prefix(max(0, limit)))
    }

    mutating func recordPurchase(of item: ShoppingItem) {
        let key = item.name.lookupKey
        entries[key] = Entry(
            name: item.name,
            quantity: item.quantity,
            department: item.department,
            purchaseCount: (entries[key]?.purchaseCount ?? 0) + 1
        )
    }

    /// Called when a tick is taken back, so a mistake doesn't count as a purchase.
    mutating func revertPurchase(of item: ShoppingItem) {
        let key = item.name.lookupKey
        guard var entry = entries[key] else { return }
        entry.purchaseCount -= 1
        entries[key] = entry.purchaseCount > 0 ? entry : nil
    }
}
