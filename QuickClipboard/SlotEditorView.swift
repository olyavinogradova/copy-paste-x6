import SwiftUI

struct SlotEditorView: View {
    let slot: SavedSlot
    let save: (String) throws -> Void
    let clear: () throws -> Void
    let cancel: () -> Void

    @State private var text: String
    @State private var confirmingClear = false
    @State private var error: String?
    @FocusState private var textFocused: Bool

    init(
        slot: SavedSlot,
        save: @escaping (String) throws -> Void,
        clear: @escaping () throws -> Void,
        cancel: @escaping () -> Void
    ) {
        self.slot = slot
        self.save = save
        self.clear = clear
        self.cancel = cancel
        _text = State(initialValue: slot.text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Edit Slot \(slot.id)")
                .font(.headline)
            TextEditor(text: $text)
                .font(.body)
                .accessibilityLabel("Slot text")
                .focused($textFocused)
                .padding(4)
                .background(.background, in: RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(.primary.opacity(0.15))
                        .allowsHitTesting(false)
                }
                .disabled(confirmingClear)

            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                if confirmingClear {
                    Text("Clear the saved text?")
                        .font(.callout)
                    Spacer()
                    Button("Cancel") {
                        confirmingClear = false
                        error = nil
                        textFocused = true
                    }
                    Button("Clear", role: .destructive) {
                        perform(clear)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Clear…", role: .destructive) {
                        error = nil
                        confirmingClear = true
                    }
                    .disabled(!slot.hasText)
                    Spacer()
                    Button("Cancel", action: cancel)
                    Button("Save") {
                        if text.isEmpty && slot.hasText {
                            error = nil
                            confirmingClear = true
                        } else {
                            perform { try save(text) }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 13))
        .overlay {
            RoundedRectangle(cornerRadius: 13)
                .strokeBorder(.primary.opacity(0.16))
                .allowsHitTesting(false)
        }
        .task { textFocused = true }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            self.error = "Couldn’t save changes. Your previous saved text is intact."
        }
    }
}
