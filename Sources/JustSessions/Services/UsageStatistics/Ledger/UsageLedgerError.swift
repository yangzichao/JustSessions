import Foundation

struct UsageLedgerError: LocalizedError {
    let resultCode: Int32
    let message: String

    var errorDescription: String? { AppLocalization.string("The usage counts couldn't be read or saved: \(message)") }
}
