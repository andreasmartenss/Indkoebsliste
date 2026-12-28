import XCTest
import ShoppingDomain
@testable import ShoppingFeatures

@MainActor
final class ShoppingStoreTests: XCTestCase {
    func testNewUserStartsWithOneList() async {
        let store = ShoppingStore(repository: InMemoryRepository())
        await store.load()

        XCTAssertEqual(store.phase, .ready)
        XCTAssertEqual(store.library.pinnedList?.name, "Ugens indkøb")
    }

    func testManyQuickChangesEndUpSaved() async {
        let list = ShoppingList(name: "Uge")
        let (store, repository) = await makeLoadedStore(lists: [list])

        for number in 1...50 { store.addItem(named: "Vare \(number)", toList: list.id) }
        await store.waitForPendingSave()

        let saved = await repository.saved
        let saveCount = await repository.saveCount
        XCTAssertEqual(saved, store.library)
        XCTAssertLessThan(saveCount, 50, "Quick changes should share a save")
    }

    func testFailedLoadNeverOverwritesTheFile() async {
        let repository = InMemoryRepository(loadError: .corrupted)
        let store = ShoppingStore(repository: repository)
        await store.load()
        XCTAssertEqual(store.phase, .failed(.corrupted))

        store.addList(ShoppingList(name: "Uge"))
        await store.waitForPendingSave()

        let saveCount = await repository.saveCount
        XCTAssertEqual(saveCount, 0)
    }

    func testStartingOverArchivesFirst() async {
        let repository = InMemoryRepository(loadError: .corrupted)
        let store = ShoppingStore(repository: repository)
        await store.load()

        await store.startOver()
        await store.waitForPendingSave()

        let hasArchived = await repository.hasArchived
        let saved = await repository.saved
        XCTAssertTrue(hasArchived)
        XCTAssertEqual(store.phase, .ready)
        XCTAssertEqual(saved, store.library)
    }

    func testFailedSaveIsReportedAndCanBeRetried() async {
        let (store, repository) = await makeLoadedStore(lists: [])
        await repository.failSaves(with: .unavailable("Disken er fuld"))
        store.addList(ShoppingList(name: "Uge"))
        await store.waitForPendingSave()
        XCTAssertTrue(store.hasSaveError)

        await repository.failSaves(with: nil)
        store.retrySave()
        await store.waitForPendingSave()

        let saved = await repository.saved
        XCTAssertFalse(store.hasSaveError)
        XCTAssertEqual(saved?.lists.map(\.name), ["Uge"])
    }

    func testRemembersDepartmentAndQuantityFromLastTime() async throws {
        let list = ShoppingList(name: "Uge")
        let (store, _) = await makeLoadedStore(lists: [list])
        let quantity = Quantity(amount: 2, unit: .litre)
        let item = ShoppingItem(name: "Mælk", quantity: quantity, department: .frozen)
        store.addItem(item, toList: list.id)
        store.togglePurchased(itemID: item.id, inList: list.id)
        store.removePurchasedItems(fromList: list.id)

        store.addItem(named: "mælk", toList: list.id)

        let added = try XCTUnwrap(store.library.list(withID: list.id)?.items.first)
        XCTAssertEqual(added.department, .frozen)
        XCTAssertEqual(added.quantity, quantity)
    }

    func testWeeklyItemsAreReopenedOnLoad() async {
        let milk = ShoppingItem(name: "Mælk", department: .dairy, isWeekly: true, purchasedAt: monday)
        let (store, _) = await makeLoadedStore(
            lists: [ShoppingList(name: "Uge", items: [milk])],
            now: daysAfterMonday(8)
        )
        XCTAssertEqual(store.library.pinnedList?.openItems.count, 1)
    }
}

@MainActor
final class ViewModelTests: XCTestCase {
    private let list = makeWeeklyShopping()

    // MARK: List detail

    func testSectionsFollowTheStoreAndCanHidePurchased() async {
        let (store, _) = await makeLoadedStore(lists: [list])
        let viewModel = ListDetailViewModel(store: store, listID: list.id)
        XCTAssertEqual(viewModel.sections.map(\.department), [.produce, .dairy, .bakery, .pantry])
        XCTAssertEqual(viewModel.sections.map(\.openCount), [2, 2, 1, 3])

        viewModel.hidesPurchased = true
        XCTAssertEqual(viewModel.sections.map(\.items.count), [2, 2, 1, 3])
    }

    func testDraftIsAddedAndConfirmed() async {
        let (store, _) = await makeLoadedStore(lists: [list])
        let viewModel = ListDetailViewModel(store: store, listID: list.id)

        viewModel.draft = "  ost "
        viewModel.submitDraft()
        XCTAssertEqual(viewModel.confirmation, "Ost ligger under Mejeri")
        XCTAssertEqual(viewModel.draft, "")

        viewModel.draft = "avocado"
        viewModel.submitDraft()
        XCTAssertEqual(viewModel.confirmation, "Avocado står allerede på listen")

        viewModel.draft = "   "
        viewModel.submitDraft()
        XCTAssertEqual(viewModel.list?.items.count, 13)
    }

    // MARK: Item editor

    func testDepartmentFollowsTheNameUntilTheUserChooses() async {
        let (store, _) = await makeLoadedStore(lists: [list])
        let editor = ItemEditorViewModel(store: store, listID: list.id)
        XCTAssertFalse(editor.canSave)

        editor.name = "Skæreost"
        XCTAssertEqual(editor.department, .dairy)

        editor.choose(Department.household)
        editor.name = "Bananer"
        XCTAssertEqual(editor.department, .household)
    }

    func testNewItemIsSavedWithAllFields() async throws {
        let (store, _) = await makeLoadedStore(lists: [list])
        let editor = ItemEditorViewModel(store: store, listID: list.id, name: "smør")
        editor.choose(MeasurementUnit.gram)
        editor.decreaseAmount()
        editor.note = " Usaltet "
        editor.isWeekly = true

        XCTAssertTrue(editor.save())

        let item = try XCTUnwrap(store.library.list(withID: list.id)?.item(named: "Smør"))
        XCTAssertEqual(item.quantity, Quantity(amount: 450, unit: .gram))
        XCTAssertEqual(item.note, "Usaltet")
        XCTAssertEqual(item.department, .dairy)
        XCTAssertTrue(item.isWeekly)
    }

    func testNameAlreadyOnTheListIsRejected() async {
        let (store, _) = await makeLoadedStore(lists: [list])
        let editor = ItemEditorViewModel(store: store, listID: list.id, name: "avocado")

        XCTAssertFalse(editor.save())
        XCTAssertEqual(editor.errorMessage, "Avocado står allerede på listen")

        editor.name = "Avocadoolie"
        XCTAssertNil(editor.errorMessage)
    }

    func testRenamingToAnExistingNameIsRejected() async throws {
        let (store, _) = await makeLoadedStore(lists: [list])
        let pasta = try XCTUnwrap(list.item(named: "Pasta"))
        let editor = ItemEditorViewModel(store: store, listID: list.id, item: pasta)

        editor.name = "Bananer"

        XCTAssertFalse(editor.save())
    }

    func testNewItemTakesThePlaceOfABoughtOne() async throws {
        let (store, _) = await makeLoadedStore(lists: [list])
        let editor = ItemEditorViewModel(store: store, listID: list.id, name: "bananer")
        editor.increaseAmount()

        XCTAssertTrue(editor.save())

        let current = try XCTUnwrap(store.library.list(withID: list.id))
        XCTAssertEqual(current.items.count, 12)
        XCTAssertEqual(current.item(named: "Bananer")?.isPurchased, false)
        XCTAssertEqual(current.item(named: "Bananer")?.quantity.amount, 2)
    }

    // MARK: List editor

    func testListIsCreatedAndChanged() async throws {
        let (store, _) = await makeLoadedStore(lists: [])
        let creator = ListEditorViewModel(store: store)
        creator.name = " Fest "
        creator.symbol = .party
        creator.save()
        let party = try XCTUnwrap(store.library.lists.first)
        XCTAssertEqual(party.name, "Fest")
        XCTAssertNil(party.date)

        let editor = ListEditorViewModel(store: store, list: party)
        editor.hasDate = true
        editor.date = monday
        editor.save()
        XCTAssertEqual(store.library.lists.first?.date, monday)
        XCTAssertEqual(store.library.lists.count, 1)
    }

    // MARK: Store mode

    func testStoreModeWalksThroughDepartmentsWithSomethingLeft() async {
        let (store, _) = await makeLoadedStore(lists: [list])
        let viewModel = StoreModeViewModel(store: store, listID: list.id)
        XCTAssertEqual(viewModel.currentDepartment, .produce)
        XCTAssertEqual(viewModel.items.map(\.name), ["Avocado", "Cherrytomater", "Bananer", "Spinat"])
        XCTAssertEqual(viewModel.totalText, "4/12")
        XCTAssertEqual(viewModel.remainingText, "2 varer tilbage her")
        XCTAssertEqual(viewModel.nextAction, .goTo(.dairy))

        // Rows stay in place when they are ticked off.
        viewModel.toggle(viewModel.items[0])
        XCTAssertEqual(viewModel.items.map(\.name), ["Avocado", "Cherrytomater", "Bananer", "Spinat"])

        viewModel.show(.pantry)
        XCTAssertEqual(viewModel.nextAction, .goTo(.produce), "Produce still has something left")
    }

    func testStoreModeFinishesWhenNothingIsLeftElsewhere() async {
        let single = ShoppingList(name: "Uge", items: [ShoppingItem(name: "Ost", department: .dairy)])
        let (store, _) = await makeLoadedStore(lists: [single])
        let viewModel = StoreModeViewModel(store: store, listID: single.id)

        XCTAssertEqual(viewModel.nextAction, .finish)
        XCTAssertFalse(viewModel.isDepartmentDone)
        viewModel.toggle(viewModel.items[0])
        XCTAssertTrue(viewModel.isDepartmentDone)
        XCTAssertEqual(viewModel.steps.map(\.progress), [1])
    }

    // MARK: Front page

    func testSearchFindsListsAndItems() async {
        let party = ShoppingList(name: "Fest", items: [ShoppingItem(name: "Tomatsuppe", department: .pantry)])
        let (store, _) = await makeLoadedStore(lists: [list, party])
        let viewModel = ListsViewModel(store: store)

        viewModel.searchText = "tomat"
        XCTAssertEqual(viewModel.searchResults.map { $0.items.count }, [2, 1])

        viewModel.searchText = "fest"
        XCTAssertEqual(viewModel.searchResults.map(\.list.name), ["Fest"])
    }

    func testSuggestionsCanBeAddedAndRemoved() async throws {
        let empty = ShoppingList(name: "Uge")
        let (store, _) = await makeLoadedStore(lists: [empty])
        let coffee = ShoppingItem(name: "Kaffe", department: .pantry)
        store.addItem(coffee, toList: empty.id)
        store.togglePurchased(itemID: coffee.id, inList: empty.id)
        store.removePurchasedItems(fromList: empty.id)
        let viewModel = ListsViewModel(store: store)

        let suggestion = try XCTUnwrap(viewModel.suggestions.first)
        XCTAssertEqual(suggestion, .init(name: "Kaffe", isOnList: false))
        viewModel.toggle(suggestion)
        XCTAssertEqual(viewModel.suggestions.first?.isOnList, true)
        viewModel.toggle(suggestion)
        XCTAssertEqual(store.library.pinnedList?.items, [])
    }
}

final class DanishTextTests: XCTestCase {
    func testQuantities() {
        XCTAssertEqual(Quantity(amount: 1.5, unit: .kilogram).text, "1,5 kg")
        XCTAssertEqual(Quantity(amount: 2, unit: .bag).text, "2 poser")
        XCTAssertEqual(Quantity.single.text, "1 stk.")
    }

    func testStatus() {
        XCTAssertEqual(makeWeeklyShopping().statusText, "8 varer tilbage af 12")
        XCTAssertEqual(ShoppingList(name: "Tom").statusText, "Listen er tom")
    }

    func testSummary() {
        let items = makeWeeklyShopping().openItems
        XCTAssertEqual(DanishText.summary(of: items), "Avocado, cherrytomater, letmælk og 5 andre")
        XCTAssertEqual(DanishText.summary(of: Array(items.prefix(2))), "Avocado og cherrytomater")
        XCTAssertEqual(DanishText.summary(of: []), "")
    }

    func testDays() {
        func text(_ date: Date?) -> String { DanishText.day(date, now: monday, calendar: copenhagen) }
        XCTAssertEqual(text(nil), "Ingen dato")
        XCTAssertEqual(text(monday), "I dag")
        XCTAssertEqual(text(daysAfterMonday(1)), "I morgen")
        XCTAssertEqual(text(daysAfterMonday(3)), "Torsdag")
        XCTAssertEqual(text(daysAfterMonday(10)), "7. januar")
    }
}
