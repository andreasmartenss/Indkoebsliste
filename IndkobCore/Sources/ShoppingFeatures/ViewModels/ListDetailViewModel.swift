import Observation
import ShoppingDomain

/// One list, grouped by department.
@MainActor
@Observable
public final class ListDetailViewModel {
    public struct Section: Identifiable, Equatable {
        public let department: Department
        public let items: [ShoppingItem]
        public let openCount: Int
        public var id: Department { department }
    }

    public let listID: ShoppingList.ID
    public var draft = ""
    public var hidesPurchased = false
    /// A short message about the last item added. The view clears it after a moment.
    public var confirmation: String?

    @ObservationIgnored private let store: ShoppingStore

    public init(store: ShoppingStore, listID: ShoppingList.ID) {
        self.store = store
        self.listID = listID
    }

    /// `nil` when the list has been deleted.
    public var list: ShoppingList? { store.library.list(withID: listID) }

    public var sections: [Section] {
        guard let list else { return [] }
        return Department.allCases.compactMap { department in
            let items = list.items.filter { $0.department == department }
            let openItems = items.filter { !$0.isPurchased }
            let visibleItems = hidesPurchased ? openItems : items
            guard !visibleItems.isEmpty else { return nil }
            return Section(department: department, items: visibleItems, openCount: openItems.count)
        }
    }

    public var canStartShopping: Bool { list?.openItems.isEmpty == false }

    public var canRemovePurchased: Bool {
        list?.items.contains { $0.isPurchased && !$0.isWeekly } == true
    }
}

// MARK: - Actions

extension ListDetailViewModel {
    /// Adds the item typed in the field at the bottom.
    public func submitDraft() {
        guard let outcome = store.addItem(named: draft, toList: listID) else { return }
        draft = ""
        confirmation = message(for: outcome)
    }

    public func toggle(_ item: ShoppingItem) {
        store.togglePurchased(itemID: item.id, inList: listID)
    }

    public func delete(_ item: ShoppingItem) {
        store.removeItem(withID: item.id, fromList: listID)
    }

    public func removePurchased() {
        store.removePurchasedItems(fromList: listID)
    }

    private func message(for outcome: AddItemOutcome) -> String {
        switch outcome {
        case .added(let item): "\(item.name) ligger under \(item.department.title)"
        case .reopened(let item): "\(item.name) er sat på listen igen"
        case .alreadyOnList(let item): "\(item.name) står allerede på listen"
        }
    }
}
