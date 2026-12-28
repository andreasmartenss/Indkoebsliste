import ShoppingDomain
import ShoppingFeatures
import SwiftUI

/// Shows a view with sample data in Xcode's preview. Nothing is written to disk.
struct PreviewStore<Content: View>: View {
    @State private var store = ShoppingStore(repository: PreviewRepository())
    @ViewBuilder let content: (ShoppingStore) -> Content

    var body: some View {
        Group {
            if store.phase == .ready {
                content(store)
            } else {
                ProgressView()
            }
        }
        .tint(.brand)
        .task { await store.load() }
    }
}

private struct PreviewRepository: ShoppingRepository {
    func load() async throws(ShoppingRepositoryError) -> ShoppingLibrary? {
        ShoppingLibrary(lists: [PreviewData.weeklyShopping, PreviewData.newYear])
    }

    func save(_ library: ShoppingLibrary) async throws(ShoppingRepositoryError) {}

    func archiveUnreadableData() async throws(ShoppingRepositoryError) {}
}

enum PreviewData {
    static let weeklyShopping = ShoppingList(name: "Ugens indkøb", items: [
        ShoppingItem(name: "Bananer", quantity: Quantity(amount: 6, unit: .piece), department: .produce, purchasedAt: Date()),
        ShoppingItem(name: "Avocado", quantity: Quantity(amount: 2, unit: .piece), department: .produce),
        ShoppingItem(name: "Cherrytomater", quantity: Quantity(amount: 250, unit: .gram), department: .produce),
        ShoppingItem(name: "Letmælk", quantity: Quantity(amount: 2, unit: .litre), department: .dairy, isWeekly: true),
        ShoppingItem(name: "Skyr naturel", quantity: Quantity(amount: 1, unit: .kilogram), department: .dairy),
        ShoppingItem(name: "Rugbrød", note: "Med kerner", department: .bakery),
        ShoppingItem(name: "Havregryn", quantity: Quantity(amount: 1, unit: .kilogram), department: .pantry)
    ])

    static let newYear = ShoppingList(name: "Nytårsaften", symbol: .party, items: [
        ShoppingItem(name: "Kransekage", department: .bakery)
    ])
}
