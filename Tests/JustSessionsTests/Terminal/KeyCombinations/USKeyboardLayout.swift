import AppKit
import Carbon.HIToolbox

/// What macOS puts in a key's event on a US keyboard, whichever layout this Mac uses.
enum USKeyboardLayout {
    static func characters(typedBy keyCode: Int, modifiers: NSEvent.ModifierFlags) -> String {
        var carbonModifiers = 0
        if modifiers.contains(.shift) { carbonModifiers |= shiftKey }
        if modifiers.contains(.option) { carbonModifiers |= optionKey }
        if modifiers.contains(.control) { carbonModifiers |= controlKey }
        var deadKeyState: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        _ = layoutData.withUnsafeBytes { layout in
            UCKeyTranslate(
                layout.bindMemory(to: UCKeyboardLayout.self).baseAddress!, UInt16(keyCode), UInt16(kUCKeyActionDown),
                UInt32(carbonModifiers >> 8) & 0xFF, UInt32(LMGetKbdType()), 0, &deadKeyState, characters.count, &length, &characters)
        }
        return String(utf16CodeUnits: characters, count: length)
    }

    private static let layoutData: Data = {
        let filter = [kTISPropertyInputSourceID: "com.apple.keylayout.US"] as CFDictionary
        let layouts = TISCreateInputSourceList(filter, true).takeRetainedValue() as! [TISInputSource]
        let data = TISGetInputSourceProperty(layouts[0], kTISPropertyUnicodeKeyLayoutData)!
        return Unmanaged<CFData>.fromOpaque(data).takeUnretainedValue() as Data
    }()
}
