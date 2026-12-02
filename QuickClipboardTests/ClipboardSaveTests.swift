import AppKit
import XCTest

final class ClipboardSaveTests: XCTestCase {
    @MainActor
    func testReplacementUsesCapturedTextAfterClipboardChanges() async throws {
        try withController { controller, board, file in
            XCTAssertTrue(board.writeObjects(["Orange" as NSString]))
            controller.beginSave()
            controller.selectSlot(controller.slots[1])
            board.clearContents()
            XCTAssertTrue(board.writeObjects(["Apple" as NSString]))

            controller.beginSave()
            controller.selectSlot(controller.slots[1])
            guard case .confirmReplace(let slot, let text) = controller.saveStep else {
                return XCTFail("Expected replacement confirmation")
            }
            XCTAssertEqual(slot.id, 2)
            XCTAssertEqual(text, "Apple")
            XCTAssertEqual(controller.slots[1].text, "Orange")

            board.clearContents()
            XCTAssertTrue(board.writeObjects(["Banana" as NSString]))
            let change = board.changeCount
            controller.confirmReplace()

            XCTAssertEqual(board.changeCount, change)
            XCTAssertEqual(board.string(forType: .string), "Banana")
            XCTAssertEqual(SlotStore(fileURL: file).slots[1].text, "Apple")
            XCTAssertNil(controller.saveStep)
        }
    }

    @MainActor
    func testCanceledReplacementAndInvalidInputPreserveStoredText() async throws {
        try withController { controller, board, file in
            let text = "Orange\n  https://example.com?a=1&b=2  "
            XCTAssertTrue(board.writeObjects([text as NSString]))
            let change = board.changeCount
            controller.beginSave()
            controller.selectSlot(controller.slots[1])
            XCTAssertEqual(board.changeCount, change)

            board.clearContents()
            XCTAssertTrue(board.writeObjects(["Apple" as NSString]))
            controller.beginSave()
            controller.selectSlot(controller.slots[1])
            controller.cancelSave()
            controller.confirmReplace()

            board.clearContents()
            let item = NSPasteboardItem()
            XCTAssertTrue(item.setString("file:///tmp/fixture.txt", forType: .fileURL))
            XCTAssertTrue(board.writeObjects([item]))
            let fileChange = board.changeCount
            controller.beginSave()

            XCTAssertNil(controller.saveStep)
            XCTAssertNotNil(controller.notice)
            XCTAssertEqual(board.changeCount, fileChange)
            XCTAssertEqual(SlotStore(fileURL: file).slots[1].text, text)
        }
    }

    @MainActor
    private func withController(
        _ run: (ClipboardPanelController, NSPasteboard, URL) throws -> Void
    ) throws {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("slots.json")
        let shortcut = GlobalShortcut(togglePanel: {}, escape: {})
        let controller = ClipboardPanelController(shortcut: shortcut, pasteboard: board, storageURL: file)
        try run(controller, board, file)
    }
}
