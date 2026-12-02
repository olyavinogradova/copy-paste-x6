import Carbon.HIToolbox

final class GlobalShortcut {
    private static let signature: OSType = 0x5143_4C50 // QCLP
    private static let panelID: UInt32 = 1
    private static let escapeID: UInt32 = 2

    private var hotKey: EventHotKeyRef?
    private var escapeKey: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private let togglePanel: () -> Void
    private let escape: () -> Void

    init(togglePanel: @escaping () -> Void, escape: @escaping () -> Void) {
        self.togglePanel = togglePanel
        self.escape = escape
    }

    func register() -> OSStatus {
        let status = installHandler()
        guard status == noErr else { return status }
        return RegisterEventHotKey(
            UInt32(kVK_ANSI_V), UInt32(controlKey | shiftKey),
            EventHotKeyID(signature: Self.signature, id: Self.panelID),
            GetEventDispatcherTarget(), UInt32(kEventHotKeyExclusive), &hotKey
        )
    }

    func registerEscape() -> OSStatus {
        let status = installHandler()
        guard status == noErr else { return status }
        return RegisterEventHotKey(
            UInt32(kVK_Escape), 0,
            EventHotKeyID(signature: Self.signature, id: Self.escapeID),
            GetEventDispatcherTarget(), UInt32(kEventHotKeyExclusive), &escapeKey
        )
    }

    func unregisterEscape() {
        if let escapeKey { UnregisterEventHotKey(escapeKey) }
        escapeKey = nil
    }

    func unregister() {
        unregisterEscape()
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let eventHandler { RemoveEventHandler(eventHandler) }
        hotKey = nil
        eventHandler = nil
    }

    private func installHandler() -> OSStatus {
        guard eventHandler == nil else { return noErr }
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyReleased)
        )
        return InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, context in
                guard let event, let context else { return OSStatus(eventNotHandledErr) }
                var identifier = EventHotKeyID()
                let result = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &identifier
                )
                guard result == noErr, identifier.signature == GlobalShortcut.signature else {
                    return OSStatus(eventNotHandledErr)
                }

                let shortcut = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
                switch identifier.id {
                case GlobalShortcut.panelID: shortcut.togglePanel()
                case GlobalShortcut.escapeID: shortcut.escape()
                default: return OSStatus(eventNotHandledErr)
                }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }

    deinit { unregister() }
}
