import AppKit

enum ClipboardRead: Equatable {
    case text(String)
    case empty
    case unsupported
    case unavailable

    var preview: String {
        switch self {
        case .text(let text): Clipboard.preview(of: text)
        case .empty: "Clipboard is empty"
        case .unsupported: "No plain-text representation"
        case .unavailable: "Plain text unavailable"
        }
    }
}

enum Clipboard {
    static func read(from pasteboard: NSPasteboard) -> ClipboardRead {
        let before = pasteboard.changeCount
        guard let types = pasteboard.types, !types.isEmpty else { return .empty }
        guard types.contains(.string) else { return .unsupported }
        guard let text = pasteboard.string(forType: .string), before == pasteboard.changeCount else {
            return .unavailable
        }
        return text.isEmpty ? .empty : .text(text)
    }

    static func preview(of text: String, limit: Int = 240) -> String {
        guard let end = text.index(text.startIndex, offsetBy: limit, limitedBy: text.endIndex),
              end != text.endIndex
        else {
            return text
        }
        return String(text[..<end]) + "…"
    }

    static func copy(_ text: String, to pasteboard: NSPasteboard) -> Bool {
        guard !text.isEmpty else { return false }

        let item = NSPasteboardItem()
        guard item.setString(text, forType: .string) else { return false }
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }
}
