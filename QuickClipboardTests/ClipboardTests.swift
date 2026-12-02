import AppKit
import XCTest

final class ClipboardTests: XCTestCase {
    @MainActor
    func testEmptyBoardAndEmptyString() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        board.clearContents()
        XCTAssertEqual(Clipboard.read(from: board).preview, "Clipboard is empty")

        XCTAssertTrue(board.writeObjects(["" as NSString]))
        XCTAssertEqual(Clipboard.read(from: board).preview, "Clipboard is empty")
    }

    @MainActor
    func testPreviewPreservesPlainTextAndRichText() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        let text = "Hello, Mac\nhttps://example.com"
        let rtf = Data("{\\rtf1\\ansi Hello, Mac}".utf8)
        let item = NSPasteboardItem()
        XCTAssertTrue(item.setString(text, forType: .string))
        XCTAssertTrue(item.setData(rtf, forType: .rtf))
        XCTAssertTrue(board.writeObjects([item]))
        let before = board.changeCount

        XCTAssertEqual(Clipboard.read(from: board).preview, text)
        XCTAssertEqual(board.changeCount, before)
        XCTAssertEqual(board.string(forType: .string), text)
        XCTAssertEqual(board.data(forType: .rtf), rtf)
    }

    @MainActor
    func testNonTextPreviewPreservesImageAndFileURL() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        let image = NSImage(size: NSSize(width: 4, height: 4), flipped: false) { rect in
            NSColor.systemBlue.setFill()
            NSBezierPath(rect: rect).fill()
            return true
        }
        guard let tiff = image.tiffRepresentation else { return XCTFail("Couldn’t make a TIFF fixture") }
        let item = NSPasteboardItem()
        let file = URL(fileURLWithPath: "/tmp/quick-clipboard-fixture.txt").absoluteString
        XCTAssertTrue(item.setData(tiff, forType: .tiff))
        XCTAssertTrue(item.setString(file, forType: .fileURL))
        XCTAssertTrue(board.writeObjects([item]))
        let before = board.changeCount

        XCTAssertEqual(Clipboard.read(from: board).preview, "No plain-text representation")
        XCTAssertEqual(board.changeCount, before)
        XCTAssertEqual(board.data(forType: .tiff), tiff)
        XCTAssertEqual(board.string(forType: .fileURL), file)
    }

    @MainActor
    func testLongPreviewRespectsGraphemeBoundaries() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        let prefix = String(repeating: "👩🏽‍💻", count: 240)
        XCTAssertTrue(board.writeObjects([(prefix + "tail") as NSString]))
        let before = board.changeCount

        XCTAssertEqual(Clipboard.read(from: board).preview, prefix + "…")
        XCTAssertEqual(board.changeCount, before)
        XCTAssertEqual(board.string(forType: .string), prefix + "tail")
    }

    @MainActor
    func testCopiesFullSavedTextIncludingWhitespaceAndUnicode() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        let text = "  \n" + String(repeating: "👩🏽‍💻é", count: 260) + "\nhttps://example.com?a=1&b=2  "
        XCTAssertTrue(Clipboard.copy(text, to: board))
        XCTAssertEqual(board.string(forType: .string), text)
    }

    @MainActor
    func testEmptyCopyLeavesPasteboardUntouched() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        XCTAssertTrue(board.writeObjects(["Before" as NSString]))
        let before = board.changeCount
        XCTAssertFalse(Clipboard.copy("", to: board))
        XCTAssertEqual(board.string(forType: .string), "Before")
        XCTAssertEqual(board.changeCount, before)
    }

    @MainActor
    func testSnippetReplacesPreviousRichClipboardItem() async {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }

        let oldItem = NSPasteboardItem()
        XCTAssertTrue(oldItem.setString("Before", forType: .string))
        XCTAssertTrue(oldItem.setData(Data("{\\rtf1\\ansi Before}".utf8), forType: .rtf))
        XCTAssertTrue(board.writeObjects([oldItem]))

        XCTAssertTrue(Clipboard.copy("Saved snippet", to: board))
        XCTAssertEqual(board.string(forType: .string), "Saved snippet")
        XCTAssertEqual(board.pasteboardItems?.count, 1)
        XCTAssertNil(board.data(forType: .rtf))
    }
}
