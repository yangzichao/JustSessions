import Foundation

enum StartCommandCheckError: LocalizedError, Equatable {
    case unclosedQuote
    case shellOperator(String)
    case noProgram
    case missingProgram(String, host: SessionHost)
    case checkTimedOut(host: SessionHost)
    case sshFailed(host: String)

    var errorDescription: String? {
        switch self {
        case .unclosedQuote:
            AppLocalization.string("A quote or parenthesis in the start command isn't closed.")
        case .shellOperator(let shellOperator):
            AppLocalization.string(
                "The start command can't contain \(shellOperator). JustSessions adds its own arguments after it, so it has to be a single command; put anything more in a script and start that."
            )
        case .noProgram:
            AppLocalization.string("The start command doesn't name a program to run.")
        case .missingProgram(let program, .thisMac):
            AppLocalization.string("There is no program \(program) on this Mac.")
        case .missingProgram(let program, .ssh(let destination)):
            AppLocalization.string("There is no program \(program) on \(destination).")
        case .checkTimedOut(.thisMac):
            AppLocalization.string("Checking the start command did not finish within \(Int(StartCommandCheck.thisMacTimeout)) seconds.")
        case .checkTimedOut(.ssh(let destination)):
            AppLocalization.string(
                "Checking the start command on \(destination) did not finish within \(Int(StartCommandCheck.remoteTimeout)) seconds.")
        case .sshFailed(let host):
            AppLocalization.string(
                "Could not connect to \(host). Check that `ssh \(host)` works in Terminal. If it asks for a password or a code, click Connect… on the host's heading first."
            )
        }
    }
}
