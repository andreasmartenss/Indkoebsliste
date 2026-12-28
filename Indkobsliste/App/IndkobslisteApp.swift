import ShoppingFeatures
import SwiftUI

@main
struct IndkobslisteApp: App {
    @State private var store = AppDependencies.makeStore()

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                .tint(.brand)
                .environment(\.locale, Locale(identifier: "da_DK"))
        }
    }
}
