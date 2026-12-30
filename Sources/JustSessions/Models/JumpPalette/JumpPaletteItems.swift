import Foundation

/// What the palette offered when it opened. It doesn't change while the palette is open, so rows don't move under a key
/// or a click.
struct JumpPaletteItems: Equatable {
    var waitingForYou: [JumpPaletteItem] = []
    var openTabs: [JumpPaletteItem] = []
    var tabsOnScreen: [JumpPaletteItem] = []
    var sessions: [JumpPaletteItem] = []
    var projects: [JumpPaletteItem] = []

    var all: [JumpPaletteItem] { waitingForYou + openTabs + tabsOnScreen + sessions + projects }
}
