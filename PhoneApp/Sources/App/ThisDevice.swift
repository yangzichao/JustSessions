import UIKit

@MainActor
enum ThisDevice {
    static let model = UIDevice.current.model
    static let isPad = UIDevice.current.userInterfaceIdiom == .pad
    static var withMacSymbolName: String { isPad ? "laptopcomputer.and.ipad" : "laptopcomputer.and.iphone" }
    static var besideMacSymbolName: String { isPad ? "macbook.and.ipad" : "macbook.and.iphone" }
}
