import AppKit
import Carbon.HIToolbox

/// Reads which of our keys was pressed from a Carbon hot-key event.
private func hotKeyID(_ event: EventRef?) -> EventHotKeyID? {
    guard let event else { return nil }
    var id = EventHotKeyID()
    let ok = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                               nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
    return ok == noErr ? id : nil
}

/// One system-wide key combination (⌃ ⌥ T) that works in every app, without any special permission.
final class HotKey {
    static let words = "⌃ ⌥ T"
    static let signature = OSType(0x414D_5354)   // "AMST"
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, data in
            guard let data, let id = hotKeyID(event), id.signature == HotKey.signature, id.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            let hk = Unmanaged<HotKey>.fromOpaque(data).takeUnretainedValue()
            DispatchQueue.main.async { hk.action() }
            return noErr
        }, 1, &spec, me, &handler)
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        RegisterEventHotKey(UInt32(kVK_ANSI_T), UInt32(controlKey | optionKey), id,
                            GetApplicationEventTarget(), 0, &ref)
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        if let handler { RemoveEventHandler(handler) }
    }
}

/// The keys 1–9 (and Escape) while the list is showing: they pick a line (or close the list) and never reach
/// the app in front, so the marked text is not typed over. Taken only while the list is up.
final class NumberKeys {
    /// Key codes of 1…9 on the main keys and on the number pad.
    static let digitCodes: [UInt16] = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                                       kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9].map { UInt16($0) }
    static let padCodes: [UInt16] = [kVK_ANSI_Keypad1, kVK_ANSI_Keypad2, kVK_ANSI_Keypad3, kVK_ANSI_Keypad4, kVK_ANSI_Keypad5,
                                     kVK_ANSI_Keypad6, kVK_ANSI_Keypad7, kVK_ANSI_Keypad8, kVK_ANSI_Keypad9].map { UInt16($0) }
    static let escape = UInt16(kVK_Escape)
    /// Every key this takes while the list is up (the key watcher must not close the list for them).
    static let all = Set(digitCodes + padCodes + [escape])

    /// A number 1…9 was pressed.
    var onNumber: (Int) -> Void = { _ in }
    var onEscape: () -> Void = {}
    private var refs: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private(set) var active = false
    /// The key codes held right now.
    private(set) var taken: Set<UInt16> = []

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, data in
            guard let data, let id = hotKeyID(event), id.signature == HotKey.signature, id.id >= 100 else {
                return OSStatus(eventNotHandledErr)
            }
            let keys = Unmanaged<NumberKeys>.fromOpaque(data).takeUnretainedValue()
            let n = Int(id.id) - 100
            DispatchQueue.main.async {
                guard keys.active else { return }
                if n == 0 { keys.onEscape() } else { keys.onNumber(n) }
            }
            return noErr
        }, 1, &spec, me, &handler)
    }

    /// Takes the number keys the list shows (1–9) and Escape.
    func take(numbers: [Int]) {
        release()
        var pairs: [(UInt16, UInt32)] = [(Self.escape, 100)]
        for n in Set(numbers) where (1...9).contains(n) {
            pairs.append((Self.digitCodes[n - 1], UInt32(100 + n)))
            pairs.append((Self.padCodes[n - 1], UInt32(100 + n)))
        }
        for (code, number) in pairs {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: HotKey.signature, id: number)
            if RegisterEventHotKey(UInt32(code), 0, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref { refs.append(ref); taken.insert(code) }
        }
        active = true
    }

    func release() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        taken = []
        active = false
    }

    deinit {
        release()
        if let handler { RemoveEventHandler(handler) }
    }
}
