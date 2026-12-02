import Foundation

struct SavedSlot: Codable, Equatable, Identifiable {
    let id: Int
    var text: String

    var hasText: Bool { !text.isEmpty }
}

struct SlotStore {
    enum StoreError: Error {
        case invalidSlotData
        case unreadableFile
        case unknownSlot
    }

    private static let slotIDs = Array(1...5)

    private let fileURL: URL
    private(set) var slots: [SavedSlot]
    private(set) var loadFailed = false

    init(fileURL: URL) {
        self.fileURL = fileURL
        self.slots = Self.slotIDs.map { SavedSlot(id: $0, text: "") }

        do {
            let data = try Data(contentsOf: fileURL)
            let saved = try JSONDecoder().decode([SavedSlot].self, from: data)
            guard saved.map(\.id) == Self.slotIDs else { throw StoreError.invalidSlotData }
            slots = saved
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            // The slot file is created by the first successful save.
        } catch {
            loadFailed = true
        }
    }

    mutating func replaceText(in id: Int, with text: String) throws {
        guard !loadFailed else { throw StoreError.unreadableFile }
        guard let index = slots.firstIndex(where: { $0.id == id }) else {
            throw StoreError.unknownSlot
        }

        var updated = slots
        updated[index].text = text
        let data = try JSONEncoder().encode(updated)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        try data.write(to: fileURL, options: .atomic)
        slots = updated
    }

    mutating func clear(_ id: Int) throws {
        try replaceText(in: id, with: "")
    }
}
