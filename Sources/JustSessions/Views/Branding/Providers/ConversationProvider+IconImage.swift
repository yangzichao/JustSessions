import AppKit
import JustSessionsAppearance
import SwiftUI

extension ConversationProvider {
    func iconImage(size: CGFloat = 13) -> Image {
        switch brand.icon {
        case .systemSymbol(let symbolName): Image(systemName: symbolName)
        case .drawing(let drawing): Image(nsImage: drawing.templateImage(size: size))
        }
    }

    func menuItemImage(size: CGFloat = 13) -> NSImage? {
        switch brand.icon {
        case .systemSymbol(let symbolName): NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
        case .drawing(let drawing): drawing.templateImage(size: size)
        }
    }
}
