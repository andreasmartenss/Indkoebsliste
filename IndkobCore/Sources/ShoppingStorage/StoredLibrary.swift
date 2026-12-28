import Foundation
import ShoppingDomain

/// The file format: the library plus the version it was written in.
///
/// When the format changes, raise `currentVersion` and convert older
/// versions in `decode(from:)`.
struct StoredLibrary: Codable {
    static let currentVersion = 1

    let version: Int
    let library: ShoppingLibrary

    init(library: ShoppingLibrary) {
        self.version = Self.currentVersion
        self.library = library
    }

    static func decode(from data: Data) throws(ShoppingRepositoryError) -> ShoppingLibrary {
        let decoder = JSONDecoder()

        // The version is read on its own first, because the rest may have changed shape.
        guard let header = try? decoder.decode(Header.self, from: data) else { throw .corrupted }
        guard header.version <= currentVersion else { throw .newerVersion(header.version) }
        guard let stored = try? decoder.decode(StoredLibrary.self, from: data) else { throw .corrupted }
        return stored.library
    }

    private struct Header: Decodable {
        let version: Int
    }
}
