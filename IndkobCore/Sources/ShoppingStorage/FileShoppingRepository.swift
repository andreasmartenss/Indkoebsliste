import Foundation
import ShoppingDomain

/// Keeps the library in one JSON file.
///
/// Three things protect the user's data:
/// - Writes are atomic: a crash halfway leaves the old file in place.
/// - The previous version is kept as a backup, and used if the file can't be read.
/// - Unreadable files are moved aside, never deleted.
public actor FileShoppingRepository: ShoppingRepository {
    private let directory: URL
    private let fileManager = FileManager.default

    private var fileURL: URL { directory.appendingPathComponent("library.json") }
    private var backupURL: URL { directory.appendingPathComponent("library.backup.json") }

    public init(directory: URL) {
        self.directory = directory
    }

    public func load() throws(ShoppingRepositoryError) -> ShoppingLibrary? {
        let fileExists = exists(fileURL)
        let backupExists = exists(backupURL)
        guard fileExists || backupExists else { return nil }

        if fileExists {
            do {
                return try read(fileURL)
            } catch .corrupted where backupExists {
                // Fall through to the backup.
            }
        }
        return try read(backupURL)
    }

    public func save(_ library: ShoppingLibrary) throws(ShoppingRepositoryError) {
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(StoredLibrary(library: library))
            try backUpCurrentFile()
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw .unavailable(error.localizedDescription)
        }
    }

    public func archiveUnreadableData() throws(ShoppingRepositoryError) {
        do {
            for url in [fileURL, backupURL] where exists(url) {
                let name = "unreadable-\(UUID().uuidString)-\(url.lastPathComponent)"
                try fileManager.moveItem(at: url, to: directory.appendingPathComponent(name))
            }
        } catch {
            throw .unavailable(error.localizedDescription)
        }
    }
}

// MARK: - Helpers

extension FileShoppingRepository {
    private func exists(_ url: URL) -> Bool {
        fileManager.fileExists(atPath: url.path)
    }

    private func read(_ url: URL) throws(ShoppingRepositoryError) -> ShoppingLibrary {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw .unavailable(error.localizedDescription)
        }
        return try StoredLibrary.decode(from: data)
    }

    /// A file that can't be read must not replace a good backup.
    private func backUpCurrentFile() throws {
        guard exists(fileURL), (try? read(fileURL)) != nil else { return }
        try Data(contentsOf: fileURL).write(to: backupURL, options: .atomic)
    }
}
