import Foundation
import Testing

@testable import JustSessions

@Suite(.oneTmuxSandboxAtATime)
struct OpenCode2LiveSessionPluginTests {
    @Test func reportsTheTopLevelSessionOnScreenAndWhatItsFamilyDoes() throws {
        guard let node = ExtensionHostStandIns.installedNodePath else { return }
        let host = try OpenCode2PluginHost(node: node)
        defer { host.tearDown() }

        let steps: [(String, String?, CLIActivity?)] = [
            (#"{"session":"ses_1","status":"running","permissions":0}"#, "ses_1", .working),
            (#"{"session":"ses_1_sub","status":"running","permissions":1}"#, "ses_1", .needsInput(reason: "permission")),
            (#"{"session":"ses_1","status":"running","permissions":0,"subagentQuestions":1}"#, "ses_1", .needsInput(reason: "question")),
            (#"{"session":"ses_1","status":"idle","permissions":0,"subagentStatus":"running"}"#, "ses_1", .working),
            (#"{"session":"ses_1","status":"idle","permissions":0}"#, "ses_1", .idle),
            (#"{"session":null,"status":"idle","permissions":0}"#, nil, nil),
        ]
        for (step, sessionID, activity) in steps {
            try host.setStep(step)
            #expect(
                host.waitUntil {
                    let report = host.report
                    return report != nil && report?.sessionID == sessionID && report?.activity == activity
                }, "\(step)")
        }

        host.process.terminate()
        #expect(host.waitUntil { !host.process.isRunning && host.report == nil })
    }

    @Test func aBranchForksTheSessionOnceAndOpensTheFork() throws {
        guard let node = ExtensionHostStandIns.installedNodePath else { return }
        let host = try OpenCode2PluginHost(node: node, branchingFrom: "ses_parent")
        defer { host.tearDown() }

        #expect(host.waitUntil { host.report?.sessionID == "ses_fork" })
        let calls = try #require(host.waitUntil { host.pluginCalls != nil } ? host.pluginCalls : nil)
        #expect(calls["forks"] as? [String] == ["ses_parent"])
        #expect(calls["branchVariableLeft"] as? Bool == false)
    }
}

/// `ExtensionHostStandIns.openCode2` started with the environment the app gives an OpenCode tab on this Mac.
private struct OpenCode2PluginHost {
    let home: URL
    let reporting: LiveSessionReporting
    let process = Process()

    init(node: String, branchingFrom branchSessionID: String? = nil) throws {
        home = try makeTemporaryDirectory()
        reporting = LiveSessionReporting(directory: home.appendingPathComponent("reporting"))
        let launch = try #require(reporting.launchAdditions(for: .opencode, environment: ["HOME": home.path]))
        let script = home.appendingPathComponent("opencode-2-stand-in.mjs")
        try ExtensionHostStandIns.openCode2.write(to: script, atomically: true, encoding: .utf8)
        process.executableURL = URL(fileURLWithPath: node)
        process.arguments = [script.path]
        process.environment = launch.environment.merging(["HOME": home.path]) { $1 }.merging(
            branchSessionID.map { [OpenCode2LiveSessionPlugin.branchFromSessionVariable: $0] } ?? [:]
        ) { $1 }
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    var report: LiveSessionReport? {
        reporting.report(forProcessID: process.processIdentifier)
    }

    var pluginCalls: [String: Any]? {
        guard let data = try? Data(contentsOf: home.appendingPathComponent(ExtensionHostStandIns.openCode2CallsFileName)) else {
            return nil
        }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    func setStep(_ step: String) throws {
        try (step + "\n").write(to: home.appendingPathComponent(ExtensionHostStandIns.stepsFileName), atomically: true, encoding: .utf8)
    }

    func waitUntil(_ condition: () -> Bool) -> Bool {
        let deadline = Date(timeIntervalSinceNow: 20)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.05)
        }
        return condition()
    }

    func tearDown() {
        if process.isRunning { process.terminate() }
        process.waitUntilExit()
        try? FileManager.default.removeItem(at: home)
    }
}
