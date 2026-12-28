import Foundation
import Observation
import ShoppingDomain

/// The single source of truth while the app runs.
///
/// View models read `library` and change it through the methods here.
/// Every change is saved automatically, one save at a time and in order.
@MainActor
@Observable
public final class ShoppingStore {
    public enum Phase: Equatable, Sendable {
        case loading
        case ready
        /// Nothing is saved in this phase, so the file on disk is left untouched.
        case failed(ShoppingRepositoryError)
    }

    public private(set) var phase: Phase = .loading
    public private(set) var library = ShoppingLibrary()
    /// True when the latest change isn't on disk yet because a save failed.
    public private(set) var hasSaveError = false

    @ObservationIgnored private let repository: any ShoppingRepository
    @ObservationIgnored private let classifier: any DepartmentClassifier
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var needsSave = false
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    public init(
        repository: any ShoppingRepository,
        classifier: any DepartmentClassifier = KeywordDepartmentClassifier(),
        calendar: Calendar = .mondayFirst,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.repository = repository
        self.classifier = classifier
        self.calendar = calendar
        self.now = now
    }
}

// MARK: - Loading

extension ShoppingStore {
    public func load() async {
        guard phase != .ready else { return }
        phase = .loading
        do {
            library = try await repository.load() ?? .starter()
            phase = .ready
            reopenWeeklyItems()
        } catch {
            phase = .failed(error)
        }
    }

    /// Sets the unreadable file aside and begins with an empty library.
    public func startOver() async {
        guard case .failed = phase else { return }
        do {
            try await repository.archiveUnreadableData()
            library = .starter()
            phase = .ready
            scheduleSave()
        } catch {
            phase = .failed(error)
        }
    }

    /// Called when the app opens or comes back to the foreground.
    public func reopenWeeklyItems() {
        change { $0.reopenWeeklyItems(at: now(), calendar: calendar) }
    }
}

// MARK: - Lists

extension ShoppingStore {
    public func addList(_ list: ShoppingList) {
        change { $0.addList(list) }
    }

    public func updateList(withID id: ShoppingList.ID, name: String, symbol: ListSymbol, date: Date?) {
        change { $0.updateList(withID: id, name: name, symbol: symbol, date: date) }
    }

    public func removeList(withID id: ShoppingList.ID) {
        change { $0.removeList(withID: id) }
    }

    public func pinList(withID id: ShoppingList.ID) {
        change { $0.pinList(withID: id) }
    }
}

// MARK: - Items

extension ShoppingStore {
    /// Adds an item from its name alone. Quantity and department come from
    /// the last time it was bought, or from a guess.
    @discardableResult
    public func addItem(named name: String, toList listID: ShoppingList.ID) -> AddItemOutcome? {
        guard let name = name.trimmedOrNil else { return nil }
        let item = ShoppingItem(
            name: name.capitalizedFirstLetter,
            quantity: library.history.entry(named: name)?.quantity ?? .single,
            department: suggestedDepartment(forItemNamed: name) ?? .pantry
        )
        return addItem(item, toList: listID)
    }

    @discardableResult
    public func addItem(_ item: ShoppingItem, toList listID: ShoppingList.ID) -> AddItemOutcome? {
        change { $0.addItem(item, toList: listID) }
    }

    public func updateItem(_ item: ShoppingItem, inList listID: ShoppingList.ID) {
        change { $0.updateItem(item, inList: listID) }
    }

    public func removeItem(withID itemID: ShoppingItem.ID, fromList listID: ShoppingList.ID) {
        change { $0.removeItem(withID: itemID, fromList: listID) }
    }

    public func togglePurchased(itemID: ShoppingItem.ID, inList listID: ShoppingList.ID) {
        guard let item = library.list(withID: listID)?.item(withID: itemID) else { return }
        change { $0.setPurchased(!item.isPurchased, itemID: itemID, inList: listID, at: now()) }
    }

    public func removePurchasedItems(fromList listID: ShoppingList.ID) {
        change { $0.removePurchasedItems(fromList: listID) }
    }

    /// What the user chose last time beats a guess from the name.
    public func suggestedDepartment(forItemNamed name: String) -> Department? {
        library.history.entry(named: name)?.department ?? classifier.department(forItemNamed: name)
    }
}

// MARK: - Saving

extension ShoppingStore {
    public func retrySave() {
        guard hasSaveError else { return }
        scheduleSave()
    }

    /// Returns when everything changed so far has been written, or has failed.
    public func waitForPendingSave() async {
        await saveTask?.value
    }

    private func change<Result>(_ body: (inout ShoppingLibrary) -> Result) -> Result {
        var updated = library
        let result = body(&updated)
        if phase == .ready, updated != library {
            library = updated
            scheduleSave()
        }
        return result
    }

    private func scheduleSave() {
        needsSave = true
        guard saveTask == nil else { return }
        saveTask = Task { await saveUntilUpToDate() }
    }

    /// Changes made during a save are picked up by the next round, so a slow
    /// save can never overwrite a newer one.
    private func saveUntilUpToDate() async {
        while needsSave {
            needsSave = false
            do {
                try await repository.save(library)
                hasSaveError = false
            } catch {
                hasSaveError = true
                break
            }
        }
        saveTask = nil
    }
}

extension Calendar {
    /// The Danish week: starts on Monday.
    public static var mondayFirst: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .danish
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }
}
