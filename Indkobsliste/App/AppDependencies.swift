import Foundation
import ShoppingFeatures
import ShoppingStorage

/// The only place that knows which concrete types the app is built from.
/// To use another storage, change it here.
@MainActor
enum AppDependencies {
    static func makeStore() -> ShoppingStore {
        ShoppingStore(repository: FileShoppingRepository(directory: dataDirectory))
    }

    private static var dataDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Indkobsliste", directoryHint: .isDirectory)
    }
}
