import Foundation
import ShoppingDomain
import ShoppingFeatures

/// Monday 28 December 2026 at noon, in Copenhagen.
let monday = Date(timeIntervalSince1970: 1_798_455_600)

func daysAfterMonday(_ days: Int) -> Date {
    monday.addingTimeInterval(Double(days) * 86_400)
}

let copenhagen: Calendar = {
    var calendar = Calendar.mondayFirst
    calendar.timeZone = TimeZone(identifier: "Europe/Copenhagen")!
    return calendar
}()

/// Keeps the library in memory and can be told to fail.
actor InMemoryRepository: ShoppingRepository {
    private(set) var saved: ShoppingLibrary?
    private(set) var saveCount = 0
    private(set) var hasArchived = false
    private var loadError: ShoppingRepositoryError?
    private var saveError: ShoppingRepositoryError?

    init(saved: ShoppingLibrary? = nil, loadError: ShoppingRepositoryError? = nil) {
        self.saved = saved
        self.loadError = loadError
    }

    func failSaves(with error: ShoppingRepositoryError?) {
        saveError = error
    }

    func load() async throws(ShoppingRepositoryError) -> ShoppingLibrary? {
        if let loadError { throw loadError }
        return saved
    }

    func save(_ library: ShoppingLibrary) async throws(ShoppingRepositoryError) {
        await Task.yield()
        if let saveError { throw saveError }
        saved = library
        saveCount += 1
    }

    func archiveUnreadableData() async throws(ShoppingRepositoryError) {
        hasArchived = true
        loadError = nil
    }
}

/// The list from the design: 12 items, 4 of them bought.
func makeWeeklyShopping() -> ShoppingList {
    func item(_ name: String, _ department: Department, bought: Bool = false) -> ShoppingItem {
        ShoppingItem(name: name, department: department, purchasedAt: bought ? monday : nil)
    }
    return ShoppingList(name: "Ugens indkøb", items: [
        item("Bananer", .produce, bought: true),
        item("Avocado", .produce),
        item("Cherrytomater", .produce),
        item("Spinat", .produce, bought: true),
        item("Letmælk", .dairy),
        item("Skyr naturel", .dairy),
        item("Æg", .dairy, bought: true),
        item("Rugbrød", .bakery),
        item("Boller", .bakery, bought: true),
        item("Havregryn", .pantry),
        item("Hakkede tomater", .pantry),
        item("Pasta", .pantry)
    ])
}

@MainActor
func makeLoadedStore(
    lists: [ShoppingList],
    now: Date = monday
) async -> (store: ShoppingStore, repository: InMemoryRepository) {
    let repository = InMemoryRepository(saved: ShoppingLibrary(lists: lists))
    let store = ShoppingStore(repository: repository, calendar: copenhagen, now: { now })
    await store.load()
    return (store, repository)
}
