import Foundation
import Testing

@testable import JustSessions

struct StatusLocalizationTests {
    private let chinese = Locale(identifier: "zh-Hans")

    @Test(arguments: [
        (SessionRunStatus.running(.working), "工作中"),
        (.running(.needsInput(reason: "Bash")), "需要你的输入（Bash）"),
        (.running(.needsInput(reason: nil)), "需要你的输入"),
        (.running(.idle), "空闲，等待你的下一条提示"),
        (.finishedUnseen, "已完成一轮，你还没看"),
        (.waitingToBeShown, "上次打开的标签；选中后开始运行"),
    ])
    func aSessionsStatusFollowsTheAppLanguage(status: SessionRunStatus, expectedText: String) {
        #expect(status.summary(in: chinese) == expectedText)
    }

    @Test func aProjectsStatusCountsFollowTheAppLanguage() {
        let summary = SessionActivitySummary(statuses: [.running(.needsInput(reason: nil)), .running(.working), .running(.working)])
        #expect(summary.summary(in: chinese) == "1 个需要你的输入，2 个工作中")
        #expect(summary.summary(in: Locale(identifier: "en")) == "1 needs your input, 2 working")
    }

    @Test func aDetachedCLINamesItsHostInTheAppLanguage() {
        #expect(
            SessionStatusIndicator.descriptionOfDetachedCLI(.running(.idle), on: .thisMac, in: chinese)
                == "空闲，等待你的下一条提示 · 在 此 Mac 的 tmux 中，没有打开的标签；点击即可重新接入")
    }
}
