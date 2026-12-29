import AppKit
import Carbon.HIToolbox
import TextMateCore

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

/// The keys while the list is showing: Option + a line's letter or Control + Option + its number picks that
/// line, Escape closes the list (`ListKeys`, Core). These never reach the app in front. A plain letter or
/// number is NOT taken (0.3.3): it is ordinary typing and replaces the marked text. Taken only while the list is up.
final class NumberKeys {
    /// Key codes of 1…9 on the main keys and on the number pad.
    static let digitCodes: [UInt16] = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                                       kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9].map { UInt16($0) }
    static let padCodes: [UInt16] = [kVK_ANSI_Keypad1, kVK_ANSI_Keypad2, kVK_ANSI_Keypad3, kVK_ANSI_Keypad4, kVK_ANSI_Keypad5,
                                     kVK_ANSI_Keypad6, kVK_ANSI_Keypad7, kVK_ANSI_Keypad8, kVK_ANSI_Keypad9].map { UInt16($0) }
    static let escape = UInt16(kVK_Escape)
    /// Letter keys A…Z (alphabetical order here; key codes are not alphabetical).
    static let letterCodes: [Character: UInt16] = [
        "A": kVK_ANSI_A, "B": kVK_ANSI_B, "C": kVK_ANSI_C, "D": kVK_ANSI_D, "E": kVK_ANSI_E, "F": kVK_ANSI_F,
        "G": kVK_ANSI_G, "H": kVK_ANSI_H, "I": kVK_ANSI_I, "J": kVK_ANSI_J, "K": kVK_ANSI_K, "L": kVK_ANSI_L,
        "M": kVK_ANSI_M, "N": kVK_ANSI_N, "O": kVK_ANSI_O, "P": kVK_ANSI_P, "Q": kVK_ANSI_Q, "R": kVK_ANSI_R,
        "S": kVK_ANSI_S, "T": kVK_ANSI_T, "U": kVK_ANSI_U, "V": kVK_ANSI_V, "W": kVK_ANSI_W, "X": kVK_ANSI_X,
        "Y": kVK_ANSI_Y, "Z": kVK_ANSI_Z,
    ].mapValues { UInt16($0) }
    static let letterOrder = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    /// Every key this takes while the list is up (the key watcher must not close the list for them).
    static let all = Set(digitCodes + padCodes + [escape])

    /// A number 1…9 was pressed.
    var onNumber: (Int) -> Void = { _ in }
    var onEscape: () -> Void = {}
    var onLetter: (String) -> Void = { _ in }
    private var refs: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private(set) var active = false
    /// The key codes held right now, and what each is.
    private(set) var taken: [UInt16: ListKeys.Kind] = [:]

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, data in
            guard let data, let id = hotKeyID(event), id.signature == HotKey.signature, id.id >= 100 else {
                return OSStatus(eventNotHandledErr)
            }
            let keys = Unmanaged<NumberKeys>.fromOpaque(data).takeUnretainedValue()
            let n = Int(id.id) - 100   // 0 Escape, 1…9 numbers, 100… letters (A = 100)
            DispatchQueue.main.async {
                guard keys.active else { return }
                if n == 0 { keys.onEscape() }
                else if n >= 100 { keys.onLetter(String(NumberKeys.letterOrder[n - 100])) }
                else { keys.onNumber(n) }
            }
            return noErr
        }, 1, &spec, me, &handler)
    }

    /// Takes Option + the letters and Control + Option + the numbers the list shows, and plain Escape.
    func take(numbers: [Int], letters: [String] = []) {
        release()
        hold(Self.escape, .escape, held: 0, number: 100)
        for n in Set(numbers) where (1...9).contains(n) {
            hold(Self.digitCodes[n - 1], .number, held: UInt32(controlKey | optionKey), number: UInt32(100 + n))
            hold(Self.padCodes[n - 1], .number, held: UInt32(controlKey | optionKey), number: UInt32(100 + n))
        }
        for l in Set(letters) {
            guard let ch = l.uppercased().first, let code = Self.letterCodes[ch], let at = Self.letterOrder.firstIndex(of: ch) else { continue }
            hold(code, .letter, held: UInt32(optionKey), number: UInt32(200 + at))
        }
        active = true
    }

    private func hold(_ code: UInt16, _ kind: ListKeys.Kind, held: UInt32, number: UInt32) {
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: HotKey.signature, id: number)
        if RegisterEventHotKey(UInt32(code), held, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref { refs.append(ref); taken[code] = kind }
    }

    func release() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        taken = [:]
        active = false
    }

    deinit {
        release()
        if let handler { RemoveEventHandler(handler) }
    }
}
