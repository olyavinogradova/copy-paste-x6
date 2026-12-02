import AppKit

@main
enum QuickClipboardApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        withExtendedLifetime(delegate) {
            application.run()
        }
    }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate {
    private lazy var shortcut: GlobalShortcut = .init(
        togglePanel: { [weak self] in
            DispatchQueue.main.async { [weak self] in self?.togglePanel() }
        },
        escape: { [weak self] in
            DispatchQueue.main.async { [weak self] in self?.handleEscape() }
        }
    )
    private lazy var panel = ClipboardPanelController(shortcut: shortcut, pasteboard: .general)
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let status = shortcut.register()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "Clipboard"
        item.button?.toolTip = "Quick Clipboard"

        let menu = NSMenu()
        if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            menu.addItem(NSMenuItem(title: "Quick Clipboard \(version)", action: nil, keyEquivalent: ""))
        }
        let shortcutInfo = status == 0 ? "Control + Shift + V" : "Shortcut unavailable (\(status))"
        menu.addItem(NSMenuItem(title: shortcutInfo, action: nil, keyEquivalent: ""))

        let toggle = NSMenuItem(title: "Toggle Clipboard Panel", action: #selector(togglePanel), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit Quick Clipboard", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        quit.target = NSApp
        menu.addItem(quit)

        item.menu = menu
        statusItem = item
    }

    func applicationWillTerminate(_ notification: Notification) {
        panel.dismiss()
        shortcut.unregister()
    }

    private func handleEscape() {
        panel.handleEscape()
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            panel.dismiss()
        } else if let screen = NSScreen.main ?? NSScreen.screens.first {
            panel.show(on: screen)
        }
    }
}
