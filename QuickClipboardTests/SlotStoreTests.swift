import Foundation
import XCTest

final class SlotStoreTests: XCTestCase {
    func testEmptyStoreStartsWithFiveNumberedSlots() throws {
        try withStoreFile { file in
            let store = SlotStore(fileURL: file)
            XCTAssertFalse(store.loadFailed)
            XCTAssertEqual(store.slots.map(\.id), [1, 2, 3, 4, 5])
            XCTAssertTrue(store.slots.allSatisfy { !$0.hasText })
            XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        }
    }

    func testSavesAndReloadsFiveIndependentValues() throws {
        try withStoreFile { file in
            var store = SlotStore(fileURL: file)
            let longText = "  \n" + String(repeating: "👩🏽‍💻é", count: 250) + "\nhttps://example.com?a=1&b=2  "
            for slot in store.slots {
                try store.replaceText(in: slot.id, with: "\(slot.id)\(longText)")
            }
            let reloaded = SlotStore(fileURL: file)
            XCTAssertEqual(reloaded.slots, store.slots)
            for slot in reloaded.slots {
                XCTAssertEqual(slot.text, "\(slot.id)\(longText)")
            }
        }
    }

    func testClipboardReplacementPreservesOtherSlots() throws {
        try withStoreFile { file in
            var store = SlotStore(fileURL: file)
            try store.replaceText(in: 2, with: "Orange")
            let before = store.slots
            try store.replaceText(in: 2, with: "Apple")

            let reloaded = SlotStore(fileURL: file)
            XCTAssertEqual(reloaded.slots[1], SavedSlot(id: 2, text: "Apple"))
            XCTAssertEqual(reloaded.slots.filter { $0.id != 2 }, before.filter { $0.id != 2 })
        }
    }

    func testClearEmptiesTextAndWhitespaceCountsAsContent() throws {
        try withStoreFile { file in
            var store = SlotStore(fileURL: file)
            try store.replaceText(in: 2, with: "Orange")
            try store.clear(2)
            XCTAssertEqual(SlotStore(fileURL: file).slots[1], SavedSlot(id: 2, text: ""))
            try store.replaceText(in: 2, with: "  ")
            let slot = SlotStore(fileURL: file).slots[1]
            XCTAssertEqual(slot.text, "  ")
            XCTAssertTrue(slot.hasText)
        }
    }

    func testLoadsOlderSlotTextAndOmitsNamesOnSave() throws {
        try withStoreFile { file in
            let legacySlots: [[String: Any]] = (1...5).map { id in
                ["id": id, "name": "Snippet \(id)", "text": "Text \(id)\n🎉"]
            }
            try JSONSerialization.data(withJSONObject: legacySlots).write(to: file)

            var store = SlotStore(fileURL: file)
            XCTAssertFalse(store.loadFailed)
            XCTAssertEqual(store.slots.map(\.text), (1...5).map { "Text \($0)\n🎉" })
            try store.replaceText(in: 2, with: "Updated")

            let data = try Data(contentsOf: file)
            let contents = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
            XCTAssertEqual(contents.map { Set($0.keys) }, Array(repeating: ["id", "text"], count: 5))
            XCTAssertEqual(SlotStore(fileURL: file).slots, store.slots)
        }
    }

    func testFailedWritesPreserveLastCommittedState() throws {
        try withStoreFile { file in
            var store = SlotStore(fileURL: file)
            try store.replaceText(in: 2, with: "Orange")
            let before = store.slots

            let folder = file.deletingLastPathComponent()
            let committed = folder.appendingPathExtension("backup")
            try FileManager.default.moveItem(at: folder, to: committed)
            try Data().write(to: folder)
            defer {
                try? FileManager.default.removeItem(at: folder)
                try? FileManager.default.removeItem(at: committed)
            }

            XCTAssertThrowsError(try store.replaceText(in: 2, with: "Apple"))
            XCTAssertThrowsError(try store.clear(2))
            XCTAssertEqual(store.slots, before)
            let onDisk = SlotStore(fileURL: committed.appendingPathComponent(file.lastPathComponent))
            XCTAssertEqual(onDisk.slots, before)
        }
    }

    func testInvalidExistingFileIsProtectedFromOverwrite() throws {
        try withStoreFile { file in
            let damaged = Data("invalid slot data".utf8)
            try damaged.write(to: file)
            var store = SlotStore(fileURL: file)

            XCTAssertTrue(store.loadFailed)
            XCTAssertThrowsError(try store.replaceText(in: 2, with: "Apple"))
            XCTAssertEqual(try Data(contentsOf: file), damaged)
        }
    }

    func testDataWithDuplicateSlotIDsIsProtectedFromOverwrite() throws {
        try withStoreFile { file in
            let duplicated = Array(repeating: SavedSlot(id: 1, text: "Test"), count: 5)
            let data = try JSONEncoder().encode(duplicated)
            try data.write(to: file)
            var store = SlotStore(fileURL: file)

            XCTAssertTrue(store.loadFailed)
            XCTAssertThrowsError(try store.clear(1))
            XCTAssertEqual(try Data(contentsOf: file), data)
        }
    }

    private func withStoreFile(_ run: (URL) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        try run(directory.appendingPathComponent("slots.json"))
    }
}
