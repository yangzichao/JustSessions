import Foundation

struct NewSessionSheetRequest: Identifiable {
    let id = UUID()
    let host: SessionHost
    var projectPath: String?
}
