import XCTest
import ShoppingDomain
import ShoppingStorage

final class FileShoppingRepositoryTests: XCTestCase {
    private var directory: URL!
    private var repository: FileShoppingRepository!

    private var fileURL: URL { directory.appendingPathComponent("library.json") }

    override func setUp() {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        repository = FileShoppingRepository(directory: directory)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    func testNothingSavedGivesNil() async throws {
        let library = try await repository.load()
        XCTAssertNil(library)
    }

    func testSavedLibraryIsLoadedUnchanged() async throws {
        let library = ShoppingLibrary(lists: [makeWeeklyShopping()])
        try await repository.save(library)

        let loaded = try await FileShoppingRepository(directory: directory).load()

        XCTAssertEqual(loaded, library)
    }

    func testDamagedFileFallsBackToTheBackup() async throws {
        let first = ShoppingLibrary(lists: [ShoppingList(name: "Første")])
        let second = ShoppingLibrary(lists: [ShoppingList(name: "Anden")])
        try await repository.save(first)
        try await repository.save(second)
        try Data("{ødelagt".utf8).write(to: fileURL)

        let loaded = try await repository.load()

        XCTAssertEqual(loaded, first)
    }

    func testDamagedFileNeverReplacesTheBackup() async throws {
        let first = ShoppingLibrary(lists: [ShoppingList(name: "Første")])
        try await repository.save(first)
        try await repository.save(ShoppingLibrary())
        try Data("{ødelagt".utf8).write(to: fileURL)

        try await repository.save(ShoppingLibrary())
        try Data("{ødelagt".utf8).write(to: fileURL)

        let loaded = try await repository.load()
        XCTAssertEqual(loaded, first)
    }

    func testDamagedFileWithoutBackupIsReportedAndCanBeSetAside() async throws {
        try await repository.save(ShoppingLibrary())
        try Data("{ødelagt".utf8).write(to: fileURL)
        await assertLoadFails(with: .corrupted)

        try await repository.archiveUnreadableData()

        let loaded = try await repository.load()
        XCTAssertNil(loaded)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertEqual(files.filter { $0.hasPrefix("unreadable-") }.count, 1)
    }

    func testFileFromANewerVersionIsNotReplacedByTheBackup() async throws {
        try await repository.save(ShoppingLibrary())
        try await repository.save(ShoppingLibrary())
        try Data(#"{"version": 99, "somethingNew": true}"#.utf8).write(to: fileURL)

        await assertLoadFails(with: .newerVersion(99))
    }

    private func assertLoadFails(with expected: ShoppingRepositoryError) async {
        do {
            _ = try await repository.load()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error, expected)
        }
    }
}
