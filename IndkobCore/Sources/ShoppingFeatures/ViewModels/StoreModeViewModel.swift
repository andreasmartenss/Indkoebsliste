import Observation
import ShoppingDomain

/// Shopping in the store, one department at a time.
@MainActor
@Observable
public final class StoreModeViewModel {
    public struct Step: Identifiable, Equatable {
        public let department: Department
        public let progress: Double
        public let isCurrent: Bool
        public var id: Department { department }
    }

    public enum NextAction: Equatable {
        case goTo(Department)
        case finish
    }

    public private(set) var currentDepartment: Department

    /// The order is fixed when shopping starts, so rows don't move under the user's thumb.
    @ObservationIgnored private let itemOrder: [ShoppingItem.ID]
    @ObservationIgnored private let listID: ShoppingList.ID
    @ObservationIgnored private let store: ShoppingStore

    public init(store: ShoppingStore, listID: ShoppingList.ID) {
        let items = store.library.list(withID: listID)?.items ?? []
        let openItems = items.filter { !$0.isPurchased }
        let purchasedItems = items.filter(\.isPurchased)

        self.store = store
        self.listID = listID
        self.itemOrder = (openItems + purchasedItems).map(\.id)
        self.currentDepartment = Department.allCases.first { department in
            openItems.contains { $0.department == department }
        } ?? .produce
    }

    /// The items in the current department.
    public var items: [ShoppingItem] { items(in: currentDepartment) }

    public var steps: [Step] {
        departments.map { department in
            let items = items(in: department)
            return Step(
                department: department,
                progress: Double(items.filter(\.isPurchased).count) / Double(items.count),
                isCurrent: department == currentDepartment
            )
        }
    }

    /// "4/12"
    public var totalText: String {
        "\(allItems.filter(\.isPurchased).count)/\(allItems.count)"
    }

    public var remainingText: String {
        let count = items.filter { !$0.isPurchased }.count
        return count == 0 ? "Du har det hele herfra" : "\(DanishText.itemCount(count)) tilbage her"
    }

    public var isDepartmentDone: Bool { items.allSatisfy(\.isPurchased) }

    /// The next department with something left to buy, starting over from the top if needed.
    public var nextAction: NextAction {
        let departments = departments
        let currentIndex = departments.firstIndex(of: currentDepartment) ?? 0
        let upcoming = departments.dropFirst(currentIndex + 1) + departments.prefix(currentIndex)
        let next = upcoming.first { department in
            items(in: department).contains { !$0.isPurchased }
        }
        return next.map(NextAction.goTo) ?? .finish
    }
}

// MARK: - Actions

extension StoreModeViewModel {
    public func toggle(_ item: ShoppingItem) {
        store.togglePurchased(itemID: item.id, inList: listID)
    }

    public func show(_ department: Department) {
        currentDepartment = department
    }
}

// MARK: - Helpers

extension StoreModeViewModel {
    private var allItems: [ShoppingItem] {
        guard let list = store.library.list(withID: listID) else { return [] }
        return itemOrder.compactMap(list.item(withID:))
    }

    private var departments: [Department] {
        let present = Set(allItems.map(\.department))
        return Department.allCases.filter(present.contains)
    }

    private func items(in department: Department) -> [ShoppingItem] {
        allItems.filter { $0.department == department }
    }
}
