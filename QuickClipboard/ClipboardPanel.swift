import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class ClipboardPanelController: ObservableObject {
    enum SaveStep {
        case chooseSlot(text: String)
        case confirmReplace(slot: SavedSlot, text: String)
    }

    private static let cardSpacing: CGFloat = 8
    private static let padding: CGFloat = 12
    private static let height: CGFloat = 180

    private lazy var panel = ShelfPanel(acceptsKeyboard: false)
    private let shortcut: GlobalShortcut
    private let pasteboard: NSPasteboard
    private var editor: ShelfPanel?
    private var previewTimer: Timer?
    private var localMonitor: Any?
    private var outsideMonitor: Any?
    private var lastClipboardChange: Int?

    @Published private var store: SlotStore
    @Published private(set) var clipboard: ClipboardRead = .empty
    @Published private(set) var saveStep: SaveStep?
    @Published private(set) var notice: String?
    @Published private(set) var escapeAvailable = true

    var slots: [SavedSlot] { store.slots }
    var storageAvailable: Bool { !store.loadFailed }
    var isVisible: Bool { panel.isVisible }

    var isConfirmingReplacement: Bool {
        if case .confirmReplace = saveStep { return true }
        return false
    }

    init(
        shortcut: GlobalShortcut,
        pasteboard: NSPasteboard,
        storageURL: URL = URL.applicationSupportDirectory
            .appendingPathComponent("Quick Clipboard")
            .appendingPathComponent("slots.json")
    ) {
        self.shortcut = shortcut
        self.pasteboard = pasteboard
        store = SlotStore(fileURL: storageURL)
    }

    func show(on screen: NSScreen) {
        let visible = screen.visibleFrame
        let width = min(960, visible.width)
        let bottomInset = min(12, max(0, visible.height - Self.height))
        let origin = NSPoint(x: visible.midX - width / 2, y: visible.minY + bottomInset)

        notice = storageAvailable ? nil : "Saved slots couldn’t be read. The slot file is protected from changes."
        refreshClipboard()
        escapeAvailable = shortcut.registerEscape() == noErr

        panel.setFrame(NSRect(origin: origin, size: NSSize(width: width, height: Self.height)), display: false)
        panel.contentView = ShelfHostingView(rootView: ShelfView(
            controller: self,
            spacing: Self.cardSpacing,
            padding: Self.padding
        ))
        panel.orderFrontRegardless()
        installDismissalMonitors()

        let timer = Timer(timeInterval: 0.3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshClipboard() }
        }
        previewTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func dismiss() {
        guard isVisible else { return }
        dismissEditor()
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let outsideMonitor { NSEvent.removeMonitor(outsideMonitor) }
        localMonitor = nil
        outsideMonitor = nil
        shortcut.unregisterEscape()
        previewTimer?.invalidate()
        previewTimer = nil
        lastClipboardChange = nil
        panel.orderOut(nil)
        panel.contentView = nil
        clipboard = .empty
        saveStep = nil
        notice = nil
    }

    func handleEscape() {
        if editor != nil {
            dismissEditor()
        } else if saveStep != nil {
            cancelSave()
        } else {
            dismiss()
        }
    }

    func beginSave() {
        notice = nil
        let captured = Clipboard.read(from: pasteboard)
        switch captured {
        case .text(let text):
            saveStep = .chooseSlot(text: text)
        case .empty, .unsupported:
            notice = "There’s no text to save."
        case .unavailable:
            notice = "Couldn’t read the clipboard. Try again."
        }
    }

    func selectSlot(_ slot: SavedSlot) {
        switch saveStep {
        case .chooseSlot(let text):
            if slot.hasText {
                saveStep = .confirmReplace(slot: slot, text: text)
            } else {
                saveClipboardText(text, to: slot)
            }
        case .confirmReplace:
            break
        case nil:
            copy(slot)
        }
    }

    func confirmReplace() {
        guard case .confirmReplace(let slot, let text) = saveStep else { return }
        saveClipboardText(text, to: slot)
    }

    func cancelSave() {
        saveStep = nil
        notice = nil
    }

    private func copy(_ slot: SavedSlot) {
        guard slot.hasText else { return }
        if Clipboard.copy(slot.text, to: pasteboard) {
            dismiss()
        } else {
            notice = "Couldn’t copy the slot. The system clipboard may have changed."
        }
    }

    func edit(_ slot: SavedSlot) {
        guard let visible = panel.screen?.visibleFrame, storageAvailable else { return }
        dismissEditor()
        cancelSave()

        let width = min(420, visible.width)
        let height = min(280, visible.height)
        let firstCard = panel.frame.minX + Self.padding
        let cardWidth = (panel.frame.width - 2 * Self.padding - 5 * Self.cardSpacing) / 6
        let cardCenter = firstCard + CGFloat(slot.id) * (cardWidth + Self.cardSpacing) + cardWidth / 2
        let left = min(max(cardCenter - width / 2, visible.minX), visible.maxX - width)
        let bottom = min(panel.frame.maxY + 6, visible.maxY - height)

        let editorPanel = ShelfPanel(acceptsKeyboard: true)
        editorPanel.setFrame(NSRect(x: left, y: bottom, width: width, height: height), display: false)
        editorPanel.contentView = ShelfHostingView(rootView: SlotEditorView(
            slot: slot,
            save: { [weak self] text in
                guard let self else { return }
                try self.store.replaceText(in: slot.id, with: text)
                self.dismissEditor()
                self.notice = "Saved changes to Slot \(slot.id)."
            },
            clear: { [weak self] in
                guard let self else { return }
                try self.store.clear(slot.id)
                self.dismissEditor()
                self.notice = "Cleared Slot \(slot.id)."
            },
            cancel: { [weak self] in self?.dismissEditor() }
        ))
        editor = editorPanel
        panel.addChildWindow(editorPanel, ordered: .above)
        editorPanel.makeKeyAndOrderFront(nil)
    }

    private func dismissEditor() {
        guard let editor else { return }
        panel.removeChildWindow(editor)
        editor.orderOut(nil)
        editor.contentView = nil
        self.editor = nil
    }

    private func saveClipboardText(_ text: String, to slot: SavedSlot) {
        do {
            try store.replaceText(in: slot.id, with: text)
            saveStep = nil
            notice = "Saved to Slot \(slot.id)."
        } catch {
            notice = "Couldn’t save Slot \(slot.id). Your previous saved text is intact."
        }
    }

    private func refreshClipboard() {
        let change = pasteboard.changeCount
        guard change != lastClipboardChange else { return }
        lastClipboardChange = change
        clipboard = Clipboard.read(from: pasteboard)
    }

    private func installDismissalMonitors() {
        let mouseDown: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        outsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseDown) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [mouseDown, .keyDown]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self else { return event }
                if event.type == .keyDown {
                    if !self.escapeAvailable, event.keyCode == UInt16(kVK_Escape) {
                        if !event.isARepeat { self.handleEscape() }
                        return nil
                    }
                } else if let window = event.window, window !== self.editor {
                    if window === self.panel {
                        self.dismissEditor()
                    } else {
                        self.dismiss()
                    }
                }
                return event
            }
        }
    }
}

private final class ShelfPanel: NSPanel {
    private let acceptsKeyboard: Bool

    override var canBecomeKey: Bool { acceptsKeyboard }
    override var canBecomeMain: Bool { false }

    init(acceptsKeyboard: Bool) {
        self.acceptsKeyboard = acceptsKeyboard
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        isReleasedWhenClosed = false
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        isMovable = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if super.performKeyEquivalent(with: event) { return true }
        guard acceptsKeyboard, event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command else {
            return false
        }

        // The menu bar utility has no Edit menu. Let the editor's responder handle these commands.
        let action: Selector
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "a": action = #selector(NSText.selectAll(_:))
        case "c": action = #selector(NSText.copy(_:))
        case "v": action = #selector(NSText.paste(_:))
        case "x": action = #selector(NSText.cut(_:))
        default: return false
        }
        return firstResponder?.tryToPerform(action, with: self) ?? false
    }
}

private final class ShelfHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

private struct ShelfView: View {
    @ObservedObject var controller: ClipboardPanelController
    @Environment(\.colorScheme) private var colorScheme
    let spacing: CGFloat
    let padding: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: spacing) {
                clipboardCard
                ForEach(controller.slots) { slot in
                    slotCard(slot)
                }
            }
            .frame(height: 100)

            VStack(alignment: .leading, spacing: 3) {
                actions
                if let notice = controller.notice {
                    Text(notice)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(padding)
        .background(panelColor, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.primary.opacity(0.12))
                .allowsHitTesting(false)
        }
    }

    private var clipboardCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("System clipboard")
                .font(.caption.weight(.semibold))
                .lineLimit(1)
            Text(verbatim: controller.clipboard.preview)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .padding(9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 9))
    }

    private func slotCard(_ slot: SavedSlot) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Button {
                controller.selectSlot(slot)
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Text(slot.id, format: .number)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .accessibilityLabel("Slot \(slot.id)")
                    Text(verbatim: slot.hasText ? Clipboard.preview(of: slot.text) : "Empty")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding([.top, .horizontal], 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(controller.isConfirmingReplacement)
            .help(cardActionHint(slot))

            Button("Edit") { controller.edit(slot) }
                .buttonStyle(.link)
                .font(.caption)
                .accessibilityLabel("Edit Slot \(slot.id)")
                .disabled(!controller.storageAvailable || controller.saveStep != nil)
                .padding([.horizontal, .bottom], 9)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(cardColor, in: RoundedRectangle(cornerRadius: 9))
    }

    private func cardActionHint(_ slot: SavedSlot) -> String {
        if controller.saveStep != nil { return "Save clipboard text to Slot \(slot.id)" }
        return slot.hasText ? "Copy Slot \(slot.id) to the system clipboard" : "This slot is empty"
    }

    @ViewBuilder
    private var actions: some View {
        switch controller.saveStep {
        case .chooseSlot:
            HStack {
                Text("Choose a slot to save to.").font(.callout)
                Spacer()
                Button("Cancel") { controller.cancelSave() }
            }
            .controlSize(.small)

        case .confirmReplace(let slot, let text):
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Replace the saved text in Slot \(slot.id)?")
                        .font(.callout.weight(.medium))
                    Text(verbatim: Clipboard.preview(of: text))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Button("Cancel") { controller.cancelSave() }
                Button("Replace") { controller.confirmReplace() }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.small)

        case nil:
            HStack {
                Button("Save Clipboard…") { controller.beginSave() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!controller.storageAvailable)
                Spacer()
                if !controller.escapeAvailable {
                    Text("Escape unavailable. Use the shortcut or click outside.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .controlSize(.small)
        }
    }

    private var panelColor: Color {
        colorScheme == .dark ? Color(nsColor: .windowBackgroundColor) : Color(red: 0.98, green: 0.97, blue: 0.94)
    }

    private var cardColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.75)
    }
}
