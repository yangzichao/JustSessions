import SwiftUI

private struct FilesPanelShownFocusedValueKey: FocusedValueKey {
    typealias Value = Binding<Bool>
}

extension FocusedValues {
    var isFilesPanelShown: Binding<Bool>? {
        get { self[FilesPanelShownFocusedValueKey.self] }
        set { self[FilesPanelShownFocusedValueKey.self] = newValue }
    }
}
