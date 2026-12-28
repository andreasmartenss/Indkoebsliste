import Observation
import ShoppingDomain

/// The front page: all lists, search and items the user often buys.
@MainActor
@Observable
public final class ListsViewModel {
    public struct Suggestion: Identifiable, Equatable {
        public let name: String
        public let isOnList: Bool
        public var id: String { name }
    }

    public struct SearchResult: Identifiable, Equatable {
        public let list: ShoppingList
        /// The items that match. Empty when only the list's name does.
        public let items: [ShoppingItem]
        public var id: ShoppingList.ID { list.id }
    }

    private static let suggestionLimit = 6

    public var searchText = ""

    @ObservationIgnored private let store: ShoppingStore

    public init(store: ShoppingStore) {
        self.store = store
    }

    public var pinnedList: ShoppingList? { store.library.pinnedList }

    public var otherLists: [ShoppingList] {
        store.library.lists.filter { $0.id != pinnedList?.id }
    }

    public func pin(_ list: ShoppingList) {
        store.pinList(withID: list.id)
    }

    public func delete(_ list: ShoppingList) {
        store.removeList(withID: list.id)
    }
}

// MARK: - Search

extension ListsViewModel {
    public var isSearching: Bool { searchText.trimmedOrNil != nil }

    public var searchResults: [SearchResult] {
        guard let query = searchText.trimmedOrNil?.lowercased() else { return [] }
        return store.library.lists.compactMap { list in
            let items = list.items.filter { $0.name.lowercased().contains(query) }
            let isMatch = !items.isEmpty || list.name.lowercased().contains(query)
            return isMatch ? SearchResult(list: list, items: items) : nil
        }
    }
}

// MARK: - Suggestions

extension ListsViewModel {
    public var suggestions: [Suggestion] {
        store.library.history.mostFrequent(limit: Self.suggestionLimit).map { entry in
            Suggestion(name: entry.name, isOnList: openItem(named: entry.name) != nil)
        }
    }

    /// Adds the item to the pinned list, or removes it again.
    public func toggle(_ suggestion: Suggestion) {
        guard let pinnedList else { return }
        if let item = openItem(named: suggestion.name) {
            store.removeItem(withID: item.id, fromList: pinnedList.id)
        } else {
            store.addItem(named: suggestion.name, toList: pinnedList.id)
        }
    }

    private func openItem(named name: String) -> ShoppingItem? {
        guard let item = pinnedList?.item(named: name), !item.isPurchased else { return nil }
        return item
    }
}
