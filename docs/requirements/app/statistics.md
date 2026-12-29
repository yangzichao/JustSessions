# Statistics

[Back to requirements](../README.md)

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| STA-01 | Statistics is a sheet like Settings (SET-01, SET-03): it opens from the sidebar footer or the app menu, closes with Done or a click outside, and never blocks Quit or an update. It has no keyboard shortcut. | this change | `AppWideSheetPresentersTests` |
| STA-02 | It shows the tokens, cost, credits, and number of sessions of today, the last 7, 30, or 90 days, or all time, for every CLI and host, with a chart by day (by week or month for long spans) and a table by CLI, model, project, session, or host. A subagent's usage counts for the session that started it. | this change | `UsageSummaryBuilderTests` |
| STA-03 | Cost is an estimate at the providers' API prices, and the help says so. Claude prices come from the list Claude Code keeps in `.claude.json` when it is newer than the app's own; the help gives the date the app's own were checked. No other CLI has a list to read: Codex keeps none, Pi's has no date, and OpenCode 2's is an internal cache whose price format changed between 2.4.4 and 2.7.0. OpenCode and Pi save their own cost, which is used instead. Tokens of a model without a known price are reported apart, never as $0. | this change | `ClaudeCodePriceFileTests`, `ModelPriceTests`, `UsageSummaryBuilderTests` |
| STA-04 | Codex credits are an estimate from its tokens and Kiro CLI credits are the ones Kiro saved, so the two are never added up. Kiro saves no tokens. | this change | `ModelPriceTests`, `KiroUsageReadingTests` |
| STA-05 | A response counts once, however often it is written: Claude Code writes one for each content block, and forks, reverted rollouts, and resumed files repeat earlier ones. It belongs to the session and day it was first written. | this change | `UsageLedgerTests`, `ClaudeUsageReadingTests`, `CodexUsageReadingTests` |
| STA-06 | Counts are kept in a database in Application Support, with project paths and session IDs but no titles or messages, and nothing is sent anywhere. A deleted session stays counted, as one **Sessions no longer listed** row. | this change | `UsageLedgerUpdaterTests`, `UsageLedgerTests` |
| STA-07 | Nothing is counted until Statistics is opened for the first time. From then on, a refresh of this Mac also counts when the last count is 20 hours old, so sessions a CLI cleans up, as Claude Code does after 30 days, were counted before. | this change | `UsageStatisticsServiceTests` |
| STA-08 | SSH hosts count from the app's local copies. What isn't copied isn't counted, and the help says so: Claude Code's and OpenCode's subagents, and archived Codex sessions. | this change | Manual |
| STA-09 | Each update reads only what was added since the last one (PERF-104). | this change | `UsageLedgerUpdaterTests` |
| STA-10 | VoiceOver and other accessibility clients can read the whole sheet. Its views use no `ViewThatFits`: one around the chart's legend made macOS 27.0 loop forever building the accessibility tree, which hung the app. | this change | Manual |
