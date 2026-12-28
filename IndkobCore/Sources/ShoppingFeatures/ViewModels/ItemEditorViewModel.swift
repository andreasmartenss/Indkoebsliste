import Observation
import ShoppingDomain

/// The form for a new item, or for changing an existing one.
@MainActor
@Observable
public final class ItemEditorViewModel {
    public var name: String {
        didSet { suggestDepartment() }
    }
    public var note: String
    public var isWeekly: Bool
    public private(set) var quantity: Quantity
    public private(set) var department: Department
    /// Set when the item can't be saved because the name is taken.
    public private(set) var errorMessage: String?

    /// Once the user has picked a department, typing no longer changes it.
    @ObservationIgnored private var hasChosenDepartment: Bool
    @ObservationIgnored private let editedItem: ShoppingItem?
    @ObservationIgnored private let listID: ShoppingList.ID
    @ObservationIgnored private let store: ShoppingStore

    /// - Parameter item: The item to change, or `nil` to create a new one.
    public init(store: ShoppingStore, listID: ShoppingList.ID, item: ShoppingItem? = nil, name: String = "") {
        self.store = store
        self.listID = listID
        self.editedItem = item
        self.name = item?.name ?? name
        self.note = item?.note ?? ""
        self.isWeekly = item?.isWeekly ?? false
        self.quantity = item?.quantity ?? .single
        self.department = item?.department ?? store.suggestedDepartment(forItemNamed: name) ?? .pantry
        self.hasChosenDepartment = item != nil
    }

    public var title: String { editedItem == nil ? "Ny vare" : "Rediger vare" }

    public var canSave: Bool { name.trimmedOrNil != nil }
}

// MARK: - Actions

extension ItemEditorViewModel {
    public func increaseAmount() {
        quantity = quantity.increased()
    }

    public func decreaseAmount() {
        quantity = quantity.decreased()
    }

    public func choose(_ unit: MeasurementUnit) {
        guard unit != quantity.unit else { return }
        quantity = Quantity(unit: unit)
    }

    public func choose(_ department: Department) {
        self.department = department
        hasChosenDepartment = true
    }

    /// Returns true when the item was saved and the form can close.
    public func save() -> Bool {
        guard let name = name.trimmedOrNil?.capitalizedFirstLetter else { return false }

        let existing = store.library.list(withID: listID)?.item(named: name)
        if let existing, existing.id != editedItem?.id, !(editedItem == nil && existing.isPurchased) {
            errorMessage = "\(existing.name) står allerede på listen"
            return false
        }

        // A new item with the name of one already bought takes that item's place.
        let replaced = editedItem ?? existing
        var item = replaced ?? ShoppingItem(name: name, department: department)
        item.name = name
        item.note = note.trimmedOrNil ?? ""
        item.quantity = quantity
        item.department = department
        item.isWeekly = isWeekly

        guard replaced != nil else { return store.addItem(item, toList: listID) != nil }
        store.updateItem(item, inList: listID)
        if editedItem == nil { store.addItem(item, toList: listID) }
        return true
    }

    private func suggestDepartment() {
        errorMessage = nil
        guard !hasChosenDepartment, let suggestion = store.suggestedDepartment(forItemNamed: name) else { return }
        department = suggestion
    }
}
