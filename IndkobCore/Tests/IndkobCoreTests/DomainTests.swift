import XCTest
import ShoppingDomain

final class QuantityTests: XCTestCase {
    func testStepDependsOnUnit() {
        XCTAssertEqual(Quantity(amount: 500, unit: .gram).increased().amount, 550)
        XCTAssertEqual(Quantity(amount: 1, unit: .kilogram).increased().amount, 1.5)
        XCTAssertEqual(Quantity.single.increased().amount, 2)
    }

    func testNeverGoesBelowOneStep() {
        XCTAssertEqual(Quantity.single.decreased().amount, 1)
        XCTAssertEqual(Quantity(amount: 0.5, unit: .litre).decreased().amount, 0.5)
    }

    func testInvalidAmountsFallBackToTheDefault() {
        XCTAssertEqual(Quantity(amount: -3, unit: .gram).amount, 500)
        XCTAssertEqual(Quantity(amount: .nan, unit: .piece).amount, 1)
        XCTAssertEqual(Quantity(amount: .infinity, unit: .piece).amount, 1)
    }
}

final class DepartmentClassifierTests: XCTestCase {
    private let classifier = KeywordDepartmentClassifier()

    func testRecognisesCommonItems() {
        let expected: [String: Department] = [
            "Bananer": .produce, "Hvidløg": .produce, "Jordbær": .produce, "Radiser": .produce,
            "Letmælk": .dairy, "Skæreost": .dairy, "Æg": .dairy, "Pålæg": .dairy,
            "Rugbrød": .bakery, "Boller": .bakery, "Toastbrød": .bakery,
            "Hakkede tomater": .pantry, "Kokosmælk": .pantry, "Ris": .pantry, "Olivenolie": .pantry,
            "Frosne ærter": .frozen, "Vaniljeis": .frozen,
            "Toiletpapir": .household, "Opvasketabs": .household
        ]
        for (name, department) in expected {
            XCTAssertEqual(classifier.department(forItemNamed: name), department, name)
        }
    }

    func testUnknownItemsGiveNoGuess() {
        XCTAssertNil(classifier.department(forItemNamed: "Xyz"))
        XCTAssertNil(classifier.department(forItemNamed: ""))
    }
}

final class ShoppingLibraryTests: XCTestCase {
    private var list = ShoppingList(name: "Uge")
    private lazy var library = ShoppingLibrary(lists: [list])

    private var current: ShoppingList { library.list(withID: list.id)! }

    private func add(_ item: ShoppingItem) {
        library.addItem(item, toList: list.id)
    }

    func testSameNameIsNotAddedTwice() {
        let milk = ShoppingItem(name: "Mælk", department: .dairy)
        add(milk)

        let outcome = library.addItem(ShoppingItem(name: " mælk ", department: .pantry), toList: list.id)

        XCTAssertEqual(outcome, .alreadyOnList(milk))
        XCTAssertEqual(current.items, [milk])
    }

    func testAddingABoughtItemPutsItBack() {
        let milk = ShoppingItem(name: "Mælk", department: .dairy)
        add(milk)
        library.setPurchased(true, itemID: milk.id, inList: list.id, at: monday)

        let outcome = library.addItem(ShoppingItem(name: "Mælk", department: .dairy), toList: list.id)

        XCTAssertEqual(outcome, .reopened(milk))
        XCTAssertEqual(current.openItems, [milk])
    }

    func testAddingToAMissingListDoesNothing() {
        XCTAssertNil(library.addItem(ShoppingItem(name: "Mælk", department: .dairy), toList: UUID()))
    }

    func testHistoryCountsPurchasesAndForgetsMistakes() {
        let milk = ShoppingItem(name: "Mælk", department: .dairy)
        add(milk)

        library.setPurchased(true, itemID: milk.id, inList: list.id, at: monday)
        library.setPurchased(true, itemID: milk.id, inList: list.id, at: monday)
        XCTAssertEqual(library.history.entry(named: "mælk")?.purchaseCount, 1)

        library.setPurchased(false, itemID: milk.id, inList: list.id, at: monday)
        XCTAssertNil(library.history.entry(named: "mælk"))
    }

    func testMostFrequentIsSortedByCountThenName() {
        for (name, count) in [("Ost", 1), ("Kaffe", 3), ("Brød", 1)] {
            let item = ShoppingItem(name: name, department: .pantry)
            add(item)
            for _ in 0..<count {
                library.addItem(item, toList: list.id)
                library.setPurchased(true, itemID: item.id, inList: list.id, at: monday)
            }
        }
        XCTAssertEqual(library.history.mostFrequent(limit: 5).map(\.name), ["Kaffe", "Brød", "Ost"])
        XCTAssertEqual(library.history.mostFrequent(limit: 1).map(\.name), ["Kaffe"])
    }

    func testCleaningUpKeepsOpenAndWeeklyItems() {
        add(ShoppingItem(name: "Mælk", department: .dairy, isWeekly: true, purchasedAt: monday))
        add(ShoppingItem(name: "Ost", department: .dairy, purchasedAt: monday))
        add(ShoppingItem(name: "Smør", department: .dairy))

        library.removePurchasedItems(fromList: list.id)

        XCTAssertEqual(current.items.map(\.name), ["Mælk", "Smør"])
    }

    func testWeeklyItemsComeBackWhenANewWeekStarts() {
        add(ShoppingItem(name: "Mælk", department: .dairy, isWeekly: true, purchasedAt: monday))
        add(ShoppingItem(name: "Ost", department: .dairy, purchasedAt: monday))

        library.reopenWeeklyItems(at: daysAfterMonday(6), calendar: copenhagen)
        XCTAssertTrue(current.openItems.isEmpty, "Sunday is still the same week")

        library.reopenWeeklyItems(at: daysAfterMonday(7), calendar: copenhagen)
        XCTAssertEqual(current.openItems.map(\.name), ["Mælk"])
    }

    func testDeletingThePinnedListPinsAnother() {
        let party = ShoppingList(name: "Fest")
        library.addList(party)
        library.pinList(withID: party.id)
        XCTAssertEqual(library.pinnedList, party)

        library.removeList(withID: party.id)
        XCTAssertEqual(library.pinnedList, list)

        library.removeList(withID: list.id)
        XCTAssertNil(library.pinnedList)
    }

    func testEditingAnItemKeepsItsTick() {
        var milk = ShoppingItem(name: "Mælk", department: .dairy)
        add(milk)
        library.setPurchased(true, itemID: milk.id, inList: list.id, at: monday)

        milk.name = "Sødmælk"
        library.updateItem(milk, inList: list.id)

        XCTAssertEqual(current.items.first?.name, "Sødmælk")
        XCTAssertEqual(current.items.first?.isPurchased, true)
    }

    func testProgress() {
        XCTAssertEqual(ShoppingList(name: "Tom").progress, 0)
        XCTAssertEqual(makeWeeklyShopping().progress, 4.0 / 12, accuracy: 0.0001)
    }
}
