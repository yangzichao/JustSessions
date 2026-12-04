import SwiftUI

struct TabBarEdgeFadeMask: View {
    let fade: TabBarEdgeFade

    var body: some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                .frame(width: fade.widths.leading)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: fade.widths.trailing)
        }
    }
}
