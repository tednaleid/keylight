// ABOUTME: Registers shortcuts with the system so they work from any app,
// ABOUTME: and runs the bound command when one is pressed.

import Carbon.HIToolbox

@MainActor
final class GlobalShortcuts {
    private static let signature: OSType = 0x4B4C_4954 // "KLIT"

    private var handler: EventHandlerRef?
    private var registered: [EventHotKeyRef] = []
    private var commands: [UInt32: Command] = [:]
    private var perform: (Command) -> Void = { _ in }

    /// Replaces every registered shortcut with these. Returns the ones the system refused,
    /// which happens when another app already holds the same combination.
    func register(_ bindings: [ShortcutBinding], perform: @escaping (Command) -> Void) -> [Shortcut] {
        registered.forEach { UnregisterEventHotKey($0) }
        registered = []
        commands = [:]
        self.perform = perform
        guard !bindings.isEmpty else { return [] }
        installHandler()

        var refused: [Shortcut] = []
        for (index, binding) in bindings.enumerated() {
            let id = UInt32(index + 1)
            var ref: EventHotKeyRef?
            guard let keyCode = Self.keyCode(for: binding.shortcut.key),
                  RegisterEventHotKey(
                      keyCode, Self.modifierFlags(for: binding.shortcut),
                      EventHotKeyID(signature: Self.signature, id: id),
                      GetEventDispatcherTarget(), 0, &ref
                  ) == noErr,
                  let ref else {
                refused.append(binding.shortcut)
                continue
            }
            registered.append(ref)
            commands[id] = binding.command
        }
        return refused
    }

    private func installHandler() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, context in
                var pressed = EventHotKeyID()
                GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &pressed
                )
                let id = pressed.id
                let address = Int(bitPattern: context)
                // Hot key events are delivered on the main thread.
                MainActor.assumeIsolated {
                    guard let pointer = UnsafeRawPointer(bitPattern: address) else { return }
                    Unmanaged<GlobalShortcuts>.fromOpaque(pointer).takeUnretainedValue().pressed(id)
                }
                return noErr
            },
            1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler
        )
    }

    private func pressed(_ id: UInt32) {
        guard let command = commands[id] else { return }
        perform(command)
    }

    nonisolated static func modifierFlags(for shortcut: Shortcut) -> UInt32 {
        shortcut.modifiers.reduce(0) { flags, modifier in
            switch modifier {
            case .control: flags | UInt32(controlKey)
            case .option: flags | UInt32(optionKey)
            case .shift: flags | UInt32(shiftKey)
            case .command: flags | UInt32(cmdKey)
            }
        }
    }

    /// The key's position on a US keyboard, which is what the system registers.
    nonisolated static func keyCode(for key: String) -> UInt32? {
        keyCodes[key].map(UInt32.init)
    }

    private nonisolated static let keyCodes: [String: Int] = [
        "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D, "e": kVK_ANSI_E,
        "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H, "i": kVK_ANSI_I, "j": kVK_ANSI_J,
        "k": kVK_ANSI_K, "l": kVK_ANSI_L, "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O,
        "p": kVK_ANSI_P, "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
        "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X, "y": kVK_ANSI_Y,
        "z": kVK_ANSI_Z,
        "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3, "4": kVK_ANSI_4,
        "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8, "9": kVK_ANSI_9,
        "f1": kVK_F1, "f2": kVK_F2, "f3": kVK_F3, "f4": kVK_F4, "f5": kVK_F5, "f6": kVK_F6,
        "f7": kVK_F7, "f8": kVK_F8, "f9": kVK_F9, "f10": kVK_F10, "f11": kVK_F11, "f12": kVK_F12,
        "space": kVK_Space
    ]
}
