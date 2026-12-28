/// Where the library is kept. The rest of the app only knows this protocol,
/// so the storage can be swapped (SwiftData, iCloud) without touching a screen.
public protocol ShoppingRepository: Sendable {
    /// Returns `nil` when nothing has been saved yet.
    func load() async throws(ShoppingRepositoryError) -> ShoppingLibrary?

    func save(_ library: ShoppingLibrary) async throws(ShoppingRepositoryError)

    /// Sets unreadable data aside, without deleting it, so the user can start over.
    func archiveUnreadableData() async throws(ShoppingRepositoryError)
}

public enum ShoppingRepositoryError: Error, Equatable, Sendable {
    /// The data exists but can't be understood.
    case corrupted
    /// The data was saved by a newer version of the app.
    case newerVersion(Int)
    /// The disk refused to read or write.
    case unavailable(String)
}
