import Foundation

/// Everything the user has saved. All changes go through the methods here,
/// so the rules live in one place and can be tested without a screen or a disk.
public struct ShoppingLibrary: Codable, Equatable, Sendable {
    public private(set) var lists: [ShoppingList]
    public private(set) var history: PurchaseHistory
    private var pinnedListID: ShoppingList.ID?

    public init(lists: [ShoppingList] = [], history: PurchaseHistory = PurchaseHistory()) {
        self.lists = lists
        self.history = history
        self.pinnedListID = lists.first?.id
    }

    /// What a new user starts with.
    public static func starter() -> ShoppingLibrary {
        ShoppingLibrary(lists: [ShoppingList(name: "Ugens indkøb")])
    }

    /// The list highlighted on the front page.
    public var pinnedList: ShoppingList? {
        lists.first { $0.id == pinnedListID } ?? lists.first
    }

    public func list(withID id: ShoppingList.ID) -> ShoppingList? {
        lists.first { $0.id == id }
    }
}

// MARK: - Lists

extension ShoppingLibrary {
    public mutating func addList(_ list: ShoppingList) {
        lists.append(list)
        if lists.count == 1 { pinnedListID = list.id }
    }

    public mutating func updateList(
        withID id: ShoppingList.ID,
        name: String,
        symbol: ListSymbol,
        date: Date?
    ) {
        changeList(withID: id) { list in
            list.name = name
            list.symbol = symbol
            list.date = date
        }
    }

    public mutating func removeList(withID id: ShoppingList.ID) {
        lists.removeAll { $0.id == id }
        if pinnedListID == id { pinnedListID = lists.first?.id }
    }

    public mutating func pinList(withID id: ShoppingList.ID) {
        guard list(withID: id) != nil else { return }
        pinnedListID = id
    }
}

// MARK: - Items

/// What happened when an item was added by name.
public enum AddItemOutcome: Equatable, Sendable {
    case added(ShoppingItem)
    /// The item was already bought and has been put back on the list.
    case reopened(ShoppingItem)
    case alreadyOnList(ShoppingItem)
}

extension ShoppingLibrary {
    /// Adds an item unless the list already has one with the same name.
    /// Returns `nil` if the list doesn't exist.
    @discardableResult
    public mutating func addItem(_ item: ShoppingItem, toList listID: ShoppingList.ID) -> AddItemOutcome? {
        guard let list = list(withID: listID) else { return nil }
        guard let existing = list.item(named: item.name) else {
            changeList(withID: listID) { $0.items.append(item) }
            return .added(item)
        }
        guard existing.isPurchased else { return .alreadyOnList(existing) }

        var reopened = existing
        reopened.purchasedAt = nil
        replaceItem(reopened, inList: listID)
        return .reopened(reopened)
    }

    /// Saves edits to an item. The tick itself is changed with `setPurchased`.
    public mutating func updateItem(_ item: ShoppingItem, inList listID: ShoppingList.ID) {
        guard let current = list(withID: listID)?.item(withID: item.id) else { return }
        var updated = item
        updated.purchasedAt = current.purchasedAt
        replaceItem(updated, inList: listID)
    }

    public mutating func removeItem(withID itemID: ShoppingItem.ID, fromList listID: ShoppingList.ID) {
        changeList(withID: listID) { $0.items.removeAll { $0.id == itemID } }
    }

    /// Ticks an item off, or takes the tick back.
    public mutating func setPurchased(
        _ isPurchased: Bool,
        itemID: ShoppingItem.ID,
        inList listID: ShoppingList.ID,
        at date: Date
    ) {
        guard
            var item = list(withID: listID)?.item(withID: itemID),
            item.isPurchased != isPurchased
        else { return }

        item.purchasedAt = isPurchased ? date : nil
        replaceItem(item, inList: listID)

        if isPurchased {
            history.recordPurchase(of: item)
        } else {
            history.revertPurchase(of: item)
        }
    }

    /// Cleans up after shopping. Weekly items stay ticked off until the next week.
    public mutating func removePurchasedItems(fromList listID: ShoppingList.ID) {
        changeList(withID: listID) { $0.items.removeAll { $0.isPurchased && !$0.isWeekly } }
    }

    /// Puts weekly items back on their lists if they were bought in an earlier week.
    public mutating func reopenWeeklyItems(at now: Date, calendar: Calendar) {
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return }
        for listIndex in lists.indices {
            for itemIndex in lists[listIndex].items.indices {
                let item = lists[listIndex].items[itemIndex]
                guard item.isWeekly, let purchasedAt = item.purchasedAt, purchasedAt < weekStart else { continue }
                lists[listIndex].items[itemIndex].purchasedAt = nil
            }
        }
    }
}

// MARK: - Helpers

extension ShoppingLibrary {
    private mutating func changeList(withID id: ShoppingList.ID, _ change: (inout ShoppingList) -> Void) {
        guard let index = lists.firstIndex(where: { $0.id == id }) else { return }
        change(&lists[index])
    }

    private mutating func replaceItem(_ item: ShoppingItem, inList listID: ShoppingList.ID) {
        changeList(withID: listID) { list in
            guard let index = list.items.firstIndex(where: { $0.id == item.id }) else { return }
            list.items[index] = item
        }
    }
}
