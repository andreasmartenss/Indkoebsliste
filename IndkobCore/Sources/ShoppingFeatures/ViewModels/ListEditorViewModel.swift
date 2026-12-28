import Foundation
import Observation
import ShoppingDomain

/// The form for a new list, or for changing an existing one.
@MainActor
@Observable
public final class ListEditorViewModel {
    public var name: String
    public var symbol: ListSymbol
    public var hasDate: Bool
    public var date: Date

    @ObservationIgnored private let editedList: ShoppingList?
    @ObservationIgnored private let store: ShoppingStore

    /// - Parameter list: The list to change, or `nil` to create a new one.
    public init(store: ShoppingStore, list: ShoppingList? = nil, today: Date = Date()) {
        self.store = store
        self.editedList = list
        self.name = list?.name ?? ""
        self.symbol = list?.symbol ?? .basket
        self.hasDate = list?.date != nil
        self.date = list?.date ?? today
    }

    public var title: String { editedList == nil ? "Ny liste" : "Rediger liste" }

    public var canSave: Bool { name.trimmedOrNil != nil }

    public func save() {
        guard let name = name.trimmedOrNil else { return }
        let chosenDate = hasDate ? date : nil
        if let editedList {
            store.updateList(withID: editedList.id, name: name, symbol: symbol, date: chosenDate)
        } else {
            store.addList(ShoppingList(name: name, symbol: symbol, date: chosenDate))
        }
    }
}
