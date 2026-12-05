import SwiftUI

typealias HelpTagController = HoverCardController<UUID, HelpTagAnchor>

extension EnvironmentValues {
    @Entry var helpTags: HelpTagController? = nil
}
