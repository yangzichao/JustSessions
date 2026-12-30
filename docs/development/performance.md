# Performance

[Back to JustSessions](../../README.md) · [Build and release](build-and-release.md) · [Source layout](source-layout.md)

This page tracks known responsiveness problems, the evidence for each, and what has been done about it. Update an item's status when its pull request merges, and add new findings with their measurements.

## Baseline: v1.0.8, 7 October 2026

A dev build of `083d92e` (v1.0.8) was profiled for 27 minutes of ordinary use: searching, scrolling the transcript of a session that wasn't running, switching tabs, and running CLIs in terminals. The recording was made in 13 two-minute chunks.

| Measure | Result |
| --- | --- |
| Main thread busy | 269 s in total; 7–37% of each chunk, 44 s of 120 s in the worst |
| Freezes (Hangs instrument) | 18, from 257 to 523 ms; 15 of them between 18:33 and 18:36, while reading and searching a transcript |
| Background CPU | 1–5 s per chunk; one 6 s burst of message-search indexing used 2.4 cores |

The main thread's 269 busy seconds went to two kinds of work. **Terminals** are the largest steady cost; **SwiftUI** causes the freezes.

| Work | Share | What it is |
| --- | --- | --- |
| Terminal drawing | 43% | SwiftTerm drawing rows on the CPU. In chunks spent mostly in terminals, it was 57–69% of the busy time, at up to 200 ms per second. Parsing the same output took about 12 ms per second. |
| Terminal output parsing | 13% | SwiftTerm reading the CLIs' output. |
| SwiftUI updates | 13% | Re-rendering the window's one view tree. |
| Other layout and drawing | 11% | The rest of each display cycle. |
| Hover, hit testing, and cursor updates | 8% | Run on mouse moves, through every view in the transcript: 28% of the busy time in the worst chunk. |
| Accessibility | 5% | Includes SwiftUI walking the whole responder tree to find the accessibility focus. |
| Transcript text bodies | 1% | 1.3 s in one chunk, copying text to search it with no search active. |

The accessibility walk was most of each freeze. SwiftUI only does it while an accessibility client is connected, such as Raycast, a window manager, a password manager, or VoiceOver. cmux measured Raycast querying a window about [32 times a second](https://github.com/manaflow-ai/cmux/issues/2985).

The tree is large because the transcript lays out every loaded entry, up to `TranscriptPagingModel.maximumRetainedPageCount` pages. It uses a plain `VStack` on purpose; see `TranscriptScrollView.transcriptEntries`.

## Terminal engines: Ghostty and SwiftTerm

`TerminalEngineMeasurements` runs the same output through a tab of each engine, on 9 October 2026. A script started with the tab's own `startProcess` writes the output to the tab's pseudo-terminal, so it reaches each terminal as a CLI's does. The test window is ordered front, so both engines draw.

**Method:**
- **Machine:** Apple M4 Pro, 12 cores (8 performance, 4 efficiency), 24 GB, macOS 26.6.1, the built-in Liquid Retina XDR display.
- **Build:** commit `9998098`, built by `swift test -c release` with Xcode 27.0 (Swift 6.4, macOS 27.0 SDK), not the release's SDK. SwiftTerm is the 1.15.0 fork, drawing on the CPU; Ghostty is libghostty-spm `2.2.2026100901`.
- **Runs:** three of each, alternating which engine goes first. Each result is the median, with the lowest and highest in brackets. Each memory run had a process of its own.
- **Load:** the machine was busy, so absolute CPU figures are noisy; compare the engines. Blender used 60–120% of a core and 13 GB throughout, a running copy of the app 30–80%, and WindowServer 35–48%, with bursts from Spotlight and media analysis. The load average was 5–9.
- **CPU:** process CPU from `getrusage`, as a percentage of one core. The scripts writing the output are child processes, so they don't count. Main-thread CPU comes from `thread_info`.
- **Gaps:** `MainThreadPerfHeartbeat` ticks every 20 ms. On this machine its longest gap was 25–30 ms even with the main thread almost idle, so a gap under about 30 ms is no hitch.
- **Frames:** for SwiftTerm, calls to its view's `draw(_:)`. For Ghostty, each frame its renderer hands to its layer, as the layer's new contents.

The workloads:
1. **Repaint:** 8 rows rewritten 30 times a second for 5 s, with a spinner, as in `TerminalVisibilityMeasurements`. One tab, shown.
2. **Bulk:** 20 MB in 175,920 log lines, colored, every fifth in truecolor and about every seventh with CJK text, written by `cat`. One tab, shown. Timed until the terminal has parsed all of it and its screen shows the last line.
3. **Hidden tabs:** the repaint in 5 or 10 tabs, one shown, the rest hidden through `setWorkspaceActive(false)`.
4. **Memory:** before any tab, with 10 idle tabs, and after the bulk stream in all 10 tabs. A tab's share is a tenth of the change.

**Repaint, one tab:**

| Measure | Ghostty | SwiftTerm |
| --- | --- | --- |
| Process CPU, % of one core | 4.4 (3.9–4.8) | 15.3 (13.4–15.8) |
| Main-thread CPU, % of one core | 1.2 (1.1–1.2) | 14.8 (12.9–15.3) |
| Longest main-thread gap | 28.7 ms (28.5–31.8) | 31.6 ms (28.5–41.0) |
| Frames drawn in 5 s | 151 | 149 (147–149) |

**Bulk stream, one tab:**

| Measure | Ghostty | SwiftTerm |
| --- | --- | --- |
| Time until parsed and on screen | 0.21 s (0.20–0.22) | 0.79 s (0.77–0.80) |
| Process CPU, % of one core | 352 (343–366) | 123 (122–123) |
| Process CPU time, from the medians | 0.74 s | 0.97 s |
| Main-thread CPU, % of one core | 65 (61–65) | 98 (98–99) |
| Longest main-thread gap | 26.5 ms (26.0–27.5) | 31.3 ms (30.0–32.4) |
| Frames drawn | 379 (291–381) | 35 (34–35) |

Ghostty parsed the stream about four times as fast, across several threads. It handed its layer more frames than a display can show in that time; how many reached the screen is unconfirmed.

**Repaint, one tab shown and the rest hidden:**

| Tabs | Process CPU, Ghostty | Process CPU, SwiftTerm | Main thread, Ghostty | Main thread, SwiftTerm | Longest gap, Ghostty | Longest gap, SwiftTerm |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 4.4% | 15.3% | 1.2% | 14.8% | 28.7 ms | 31.6 ms |
| 5 | 6.1% (5.4–6.8) | 18.9% (16.6–20.0) | 1.5% | 17.5% | 29.3 ms | 29.8 ms |
| 10 | 7.1% (6.7–7.3) | 17.2% (16.8–20.5) | 1.8% | 15.3% | 30.0 ms | 27.7 ms |

Each hidden Ghostty tab added about 0.3% of a core, mostly off the main thread. Hidden SwiftTerm tabs added 2–4% in all, more with 5 tabs than with 10, so the load's noise is as large as their cost. Both engines drew 149–151 frames for the shown tab.

**Memory, in MB:** the medians of three runs. The runs differed by at most 2.3 MB per tab, and for SwiftTerm by under 0.5 MB.

| Measure | Ghostty | SwiftTerm, 500 lines | SwiftTerm, 10,000 lines, shipped |
| --- | --- | --- | --- |
| Footprint before any tab | 59.8 | 59.9 | 60.0 |
| Footprint with 10 idle tabs | 212.5 | 82.6 | 83.4 |
| Footprint per idle tab | 15.3 | 2.3 | 2.3 |
| Footprint after the stream in all 10 tabs | 285.4 | 77.8 | 384.8 |
| Footprint added per full tab | 7.4 | −0.5 | 30.1 |
| Resident memory added per full tab | 55.1 | 8.4 | 39.2 |
| Scrollback kept, rows × columns | 46,341 × 125 | 540 × 115 | 10,040 × 115 |

The footprint is what Activity Monitor's Memory column shows. Read the table with these points in mind:
- **An idle Ghostty tab** costs about 15 MB, nearly all of it graphics memory: the surfaces it draws into, which hidden tabs keep too. With 10 idle tabs, `vmmap` showed 98 MB of "owned unmapped (graphics)", 30 MB of IOSurface, and 7 MB of IOAccelerator memory.
- **Ghostty's scrollback isn't in the footprint.** `vmmap` shows its terminal pages as "Memory Tag 240": with 10 full tabs, 477 MB resident but only 4 MB dirty, and the footprint is `vmmap`'s dirty total. Resident memory gives the real cost, about 55 MB per full tab. Whether macOS can reclaim those pages without losing scrollback is unconfirmed.
- **For SwiftTerm, the footprint is the cost.** Its resident figure also counts memory the allocator freed and kept.
- **One run per process.** In a process that had already run the same case, the footprint counted 0–22 MB per full SwiftTerm tab with 10,000 lines instead of 30: memory the process freed and then reused wasn't counted again.

**Scrollback differs by engine.** A Ghostty tab keeps far more scrollback than SwiftTerm does by default: 46,341 rows here, against SwiftTerm's 500 lines. Full, it holds about 55 MB, against well under 1 MB for SwiftTerm's 500 lines, or 30 MB for 10,000. A SwiftTerm tab keeps 10,000 lines (`SelectableTerminalView.scrollbackLineCount`), so terminal Find reaches that far back. Only the main screen keeps scrollback, so a CLI in tmux, which draws on the alternate screen, adds none. The app sets no limit for Ghostty, so Ghostty's default `scrollback-limit` applies. Upstream documents it as 10,000,000 bytes, so how Ghostty counts it against these 55 MB is unconfirmed.

**Profile:** one 5-second `sample` of the repaint for each engine.
- **SwiftTerm:** the main thread was busy in 721 of 3,675 samples, 20%. Parsing the output (`feed`) took 12 of them, and Core Animation's commit, drawing the view, 693. No other thread did measurable work. The drawing went to:
  - 251 samples in `NSView` drawing, where SwiftTerm's `drawTerminalContents` records each row's text;
  - 417 in updating the layer's backing store, which replays those commands. 316 of them rasterized glyphs into the 16-bit RGBA backing store this XDR display gets (`RGBAf16_mark_constmask`, `vCGCompositeConstMask_ARGB16F_vec`).
- **Ghostty:** the main thread was busy in 28 of 3,459 samples, under 1%: committing the layer's new contents, and handing output on. Ghostty's renderer thread took 29 samples, Metal's command queue 21, Ghostty's output parsing 6, and reading the pseudo-terminal 5. All threads together were busy in 94 samples, against SwiftTerm's 726.

**The libghostty-spm fork, 12 October 2026.** The pin moved to the fork's `2.2.2026100901-justsessions.2`; see [libghostty](build-and-release.md#libghostty). It makes the AppKit view's `paste(_:)` overridable, so a Ghostty tab can paste an image from the Edit menu, and it passes on Ghostty's search counts. The Paste runs only when the user pastes, and the search cases only during a search. The fork downloads the same `libghostty.a`. `TerminalEngineMeasurements` ran on the base (`db2d71d`, upstream `2.2.2026100901`) and on the fork (`90b0d60`), alternating base, fork, base, fork.

**Method:**
- **Machine:** Apple M4 Max, 14 cores (10 performance, 4 efficiency), 36 GB, macOS 27.0.1.
- **Build:** release build from `swift test -c release`.
- **Load:** other builds were running. The load average was 3–13.
- **Runs:** each figure below is the median of the test's three runs in that round. Memory is one run per round, each in a process of its own.

| Ghostty | Base, round 1 / 2 | Fork, round 1 / 2 |
| --- | --- | --- |
| Repaint, 1 tab: process CPU | 5.8% / 5.0% | 4.8% / 5.2% |
| Repaint, 1 tab: main thread | 1.5% / 1.6% | 1.4% / 1.5% |
| Repaint, 1 tab: longest main-thread gap | 24.0 / 29.6 ms | 29.7 / 28.3 ms |
| Repaint, 5 tabs, 1 shown: process CPU | 7.6% / 4.2% | 7.6% / 7.5% |
| Repaint, 10 tabs, 1 shown: process CPU | 5.8% / 2.9% | 8.9% / 6.0% |
| Bulk 20 MB: time | 0.19 / 0.20 s | 0.20 / 0.20 s |
| Bulk 20 MB: process CPU | 356% / 361% | 353% / 353% |
| Footprint per idle tab | 25.6 / 23.2 MB | 25.6 / 25.2 MB |
| Footprint added per full tab | 4.9 / 7.4 MB | 5.7 / 5.1 MB |
| Resident memory added per full tab | 52.1 / 54.5 MB | 52.9 / 52.2 MB |

No difference stands out from the load's noise:
- **CPU, one tab:** the fork used 4.8–5.2% of a core against the base's 5.0–5.8%, and main-thread CPU within 0.2 points of it.
- **CPU, hidden tabs:** the fork's medians were higher in three of four cases, but single runs overlap. With 10 tabs, the base's runs spanned 2.3–8.7% and the fork's 5.3–9.6%. The base's 5-tab median fell from 7.6% to 4.2% between its own two rounds.
- **Memory:** the base's two rounds differed by up to 2.5 MB per tab, and the fork stays within the base's range.
- **Frames:** every repaint drew 150–151 frames.

**The SwiftTerm fork's modified arrow keys, 13 October 2026.** The pin moved to the fork's `1.15.0-justsessions.3`; see [SwiftTerm fork](build-and-release.md#swiftterm-fork). It changes only how `keyDown` sends arrows, Home, and End with Shift, Option, or Control, which runs when such a key is pressed; these workloads press no key. `TerminalEngineMeasurements` (repaint, bulk, and hidden tabs) ran on the base (`ab2e037`, `1.15.0-justsessions.2`) and on the fork (`f4a5e68`, rebased since as `34d9523`), alternating base, fork, base, fork.

**Method:**
- **Machine:** Apple M4 Max, 14 cores, 36 GB, macOS 27.0.1.
- **Build:** release build from `swift test -c release`, Swift 6.4.
- **Load:** other sessions were running. The load average was 8–12.
- **Runs:** each figure below is the median of the test's three runs in that round.

| SwiftTerm | Base, round 1 / 2 | Fork, round 1 / 2 |
| --- | --- | --- |
| Repaint, 1 tab: process CPU | 5.3% / 5.7% | 7.4% / 6.3% |
| Repaint, 1 tab: main thread | 3.9% / 4.2% | 5.7% / 4.7% |
| Repaint, 1 tab: longest main-thread gap | 24.7 / 24.9 ms | 24.9 / 24.8 ms |
| Repaint, 5 tabs, 1 shown: process CPU | 6.2% / 6.7% | 21.1% / 7.8% |
| Repaint, 10 tabs, 1 shown: process CPU | 8.7% / 13.1% | 21.3% / 10.0% |
| Bulk 20 MB: time | 0.79 / 0.78 s | 0.78 / 0.80 s |
| Bulk 20 MB: process CPU | 123% / 123% | 118% / 119% |

No difference stands out from the load's noise:
- **Hidden tabs:** every engine ran high in the fork's round 1, Ghostty too, whose library didn't change: its 5-tab runs took 7.3–8.3% of a core against 2.5–5.0% in the other rounds. In round 2 the fork's medians were 7.8% and 10.0%, against base runs of 6.0–7.8% with 5 tabs and 7.6–18.7% with 10.
- **CPU, one tab:** the fork's medians were 1–2 points higher, but single runs overlap: the base's spanned 5.0–11.3% and the fork's 4.9–13.7%.
- **Bulk:** the fork took 0.78–0.80 s and 118–119% of a core, against the base's 0.78–0.79 s and 123%.
- **Frames:** the repaint runs drew 146–150 frames on the base and 144–150 on the fork.

**The SwiftTerm fork on 1.20.0, 15 October 2026.** The pin moved to the fork's `1.20.0-justsessions.1`; see [SwiftTerm fork](build-and-release.md#swiftterm-fork). It brings 81 upstream commits. Among them, cells in the default background are left to the layer's background color instead of being filled, and a cell's width is rounded to the nearest pixel, so the bench's tabs have 122 columns instead of 115. `TerminalEngineMeasurements` (repaint, bulk, hidden tabs, and SwiftTerm's two memory cases) ran on the base (`f507cf6`, `1.15.0-justsessions.3`) and on the branch (`084f8bf`), alternating base, branch, base, branch.

**Method:**
- **Machine:** Apple M4 Max, 14 cores (10 performance, 4 efficiency), 36 GB, macOS 27.0.1.
- **Build:** release build from `swift test -c release`, Xcode 27.0, Swift 6.4.
- **Load:** other sessions were running. The load average was 2.7–6.0. The display was kept awake with `caffeinate -d -i`.
- **Runs:** each figure below is the median of the test's three runs in that round. Memory is one run per round, each in a process of its own.

| SwiftTerm | Base, round 1 / 2 | 1.20, round 1 / 2 |
| --- | --- | --- |
| Repaint, 1 tab: process CPU | 15.0% / 14.9% | 13.2% / 13.1% |
| Repaint, 1 tab: main thread | 11.7% / 11.7% | 9.9% / 9.8% |
| Repaint, 1 tab: longest main-thread gap | 29.8 / 27.9 ms | 24.2 / 29.1 ms |
| Repaint, 5 tabs, 1 shown: process CPU | 17.1% / 16.6% | 15.8% / 15.6% |
| Repaint, 10 tabs, 1 shown: process CPU | 20.3% / 19.5% | 18.9% / 17.9% |
| Bulk 20 MB: time | 0.73 / 0.70 s | 0.69 / 0.70 s |
| Bulk 20 MB: process CPU | 124.6% / 123.4% | 124.5% / 124.8% |
| Footprint per idle tab | 3.2 / 3.2 MB | 3.0 / 3.1 MB |
| Footprint added per full tab | 30.2 / 30.8 MB | 30.7 / 31.4 MB |
| Resident memory added per full tab | 35.3 / 33.6 MB | 35.7 / 30.5 MB |

- **Repaint:** 1.20 used 1.0–1.8 points less of a core in every repaint case, on a grid with 6% more columns. With one tab, single runs overlap only at 14.3–14.4% of process CPU (base 14.3–17.0%, 1.20 12.7–14.4%), and main-thread CPU doesn't overlap (base 10.8–16.4%, 1.20 9.7–10.6%). Ghostty, which didn't change, used 5.1–5.4% with one tab in both, so the load stayed steady. Which upstream change saves the time wasn't profiled.
- **Bulk and memory:** no change beyond the noise. Bulk took 0.69–0.70 s against the base's 0.70–0.73 s. Footprint per tab moved by at most 1.2 MB, while resident memory per full tab differed by 5.2 MB between 1.20's own two rounds. With the 10,000-line scrollback case, a full tab added 30.7 MB of footprint in both 1.20 rounds against the base's 29.9–30.4 MB, and 35.7–37.2 MB resident against 34.7–35.4 MB.
- **Frames:** every SwiftTerm repaint drew 147–150 frames on both.
- **Metal, off:** it still draws hidden tabs, 470–484 frames with 10 tabs on both, so it stays off (PERF-84).

**The SwiftTerm fork's overridable `keyDown`, 20 November 2026.** The pin moved to the fork's `1.20.0-justsessions.3`; see [SwiftTerm fork](build-and-release.md#swiftterm-fork). It changes only `keyDown(with:)` from `public` to `open`, so `SelectableTerminalView` can send Shift with the keypad's Enter as CSI u (TRM-61). The override runs when a key is pressed; these workloads press no key. `TerminalEngineMeasurements` (repaint, bulk, and hidden tabs) ran on the base (`1cf8e11`, `1.20.0-justsessions.2`) and on the branch (`3630609`), alternating base, branch, base, branch.

**Method:**
- **Machine:** Apple M4 Max, 14 cores, 36 GB, macOS 27.0.1.
- **Build:** release build from `swift test -c release`, Xcode 27.0, Swift 6.4.
- **Load:** other sessions were running. The load average was 4.0–6.8 between rounds, and 20.9 as the first round started. The display was kept awake with `caffeinate -d -i`.
- **Runs:** each figure below is the median of the test's three runs in that round.

| SwiftTerm | Base, round 1 / 2 | Branch, round 1 / 2 |
| --- | --- | --- |
| Repaint, 1 tab: process CPU | 10.3% / 10.3% | 10.6% / 10.8% |
| Repaint, 1 tab: main thread | 7.6% / 7.4% | 7.4% / 7.4% |
| Repaint, 1 tab: longest main-thread gap | 36.4 / 29.2 ms | 29.1 / 30.3 ms |
| Repaint, 5 tabs, 1 shown: process CPU | 12.2% / 12.5% | 13.0% / 12.1% |
| Repaint, 10 tabs, 1 shown: process CPU | 15.2% / 14.1% | 14.7% / 14.8% |
| Bulk 20 MB: time | 0.73 / 0.70 s | 0.70 / 0.70 s |
| Bulk 20 MB: process CPU | 121.6% / 123.6% | 123.4% / 122.9% |

No difference stands out from the noise:
- **CPU and bulk:** the medians are within 0.9 points of a core, with no direction across cases. Bulk took 0.70–0.73 s on the base and 0.70 s on the branch.
- **Longest gap:** in these four rounds Ghostty's gap, whose library didn't change, was 24.2–24.9 ms on the base and 27.6–45.8 ms on the branch. Five more repaint and hidden-tab runs followed: base with only the pin moved, the base, the branch, the pin-only build, the base. Ghostty's gap was 23.5–25.0 ms in the first base run and 28.6–29.9 ms in the second, and 24.7–29.9 ms in the pin-only runs. The gap moves between about 24 and 29 ms from run to run, whichever pin is built.
- **Metal, 10 tabs:** 21.4% / 21.7% on the base against 24.2% / 24.3% on the branch; in the five later runs the base gave 15.3% and 22.0%, and the pin-only build 23.8% and 22.0%.
- **Frames:** every SwiftTerm repaint drew 149–150 frames on both.

## Work items

| # | Item | Status |
| --- | --- | --- |
| 1 | [Timestamp parsing](#1-timestamp-parsing) | Done: #46 |
| 2 | [Transcript text searches only during Find](#2-transcript-text-searches-only-during-find) | Done: #46 |
| 3 | [Fast `AttributedString` to `String` conversion](#3-fast-attributedstring-to-string-conversion) | Done: #46 |
| 4 | [One position marker view per transcript entry](#4-one-position-marker-view-per-transcript-entry) | Done: issue #53 |
| 5 | [Text selection on very long blocks](#5-text-selection-on-very-long-blocks) | Done: selection across blocks PR |
| 6 | [Terminal drawing](#6-terminal-drawing) | Done for Ghostty, the engine you can choose in Settings: libghostty PR. SwiftTerm's Metal drawing measured and not turned on: issue #52 |
| 7 | [The search context changes on every transcript update](#7-the-search-context-changes-on-every-transcript-update) | Done: scrolling PR |
| 8 | [Scrolling re-rendered every transcript entry](#8-scrolling-re-rendered-every-transcript-entry) | Done: scrolling PR |
| 9 | [SwiftUI's scroll position tracking](#9-swiftuis-scroll-position-tracking) | Done: issue #55 |
| 10 | [Message search decoded every image](#10-message-search-decoded-every-image) | Done: issue #59 |
| 11 | [Codex's compacted records are parsed in full](#11-codexs-compacted-records-are-parsed-in-full) | Done: this change |
| 12 | [Every reader decoded its own images](#12-every-reader-decoded-its-own-images) | Done: issue #62 |
| 13 | [Each OpenCode page read every message's data](#13-each-opencode-page-read-every-messages-data) | Done: issue #60 |
| 14 | [A CLI activity change updates only the rows in view](#14-a-cli-activity-change-updates-only-the-rows-in-view) | Measured, no change: issue #61 |
| 15 | [Terminals in minimized windows drew as if in sight](#15-terminals-in-minimized-windows-drew-as-if-in-sight) | Done: issue #63 |
| 16 | [Typing beside flooding terminals](#16-typing-beside-flooding-terminals) | Measured, no change: issue #58 |
| 17 | [SSH connections during a remote refresh](#17-ssh-connections-during-a-remote-refresh) | Changed, not measured live: issue #64 |
| 18 | [Workspace windows repeated discovery and message indexing](#18-workspace-windows-repeated-discovery-and-message-indexing) | Done: issue #57 |
| 19 | [The working spinner re-rendered the window 30 times a second](#19-the-working-spinner-re-rendered-the-window-30-times-a-second) | Done: #180 |
| 20 | [The notification bell's list on each sidebar redraw](#20-the-notification-bells-list-on-each-sidebar-redraw) | Measured, no change: issue #176 |
| 21 | [Every sidebar row hosted its hover menus](#21-every-sidebar-row-hosted-its-hover-menus) | Done: #199 |
| 22 | [The first right-click built the window's accessibility tree](#22-the-first-right-click-built-the-windows-accessibility-tree) | Measured, no change |
| 23 | [Show N more under each project](#23-show-n-more-under-each-project) | Measured, no change |
| 24 | [A growing Codex session's search text was read in full on every change](#24-a-growing-codex-sessions-search-text-was-read-in-full-on-every-change) | Done: issue #56 |
| 25 | [What a tab switch still costs](#25-what-a-tab-switch-still-costs) | Done: #218 and this change |
| 26 | [Refreshing hosts on their own](#26-refreshing-hosts-on-their-own) | Measured on the test VM; done |
| 27 | [Typing in a Rename dialog](#27-typing-in-a-rename-dialog) | Done: this change |
| 28 | [Dragging a tab or a group along the tab bar](#28-dragging-a-tab-or-a-group-along-the-tab-bar) | Done: this change |
| 29 | [Typing in an SSH tab](#29-typing-in-an-ssh-tab) | Done: #235 |
| 30 | [Starting a CLI in an SSH tab ran bash's command-not-found handler](#30-starting-a-cli-in-an-ssh-tab-ran-bashs-command-not-found-handler) | Done: this change |
| 31 | [A Pi session's name was looked for in its last 256 KB on every refresh](#31-a-pi-sessions-name-was-looked-for-in-its-last-256-kb-on-every-refresh) | Done: #277 |
| 32 | [The activity sync went through every listed session for every tmux session](#32-the-activity-sync-went-through-every-listed-session-for-every-tmux-session) | Done: #294 |
| 33 | [The sidebar looked up an SSH host's project paths on this Mac's disk](#33-the-sidebar-looked-up-an-ssh-hosts-project-paths-on-this-macs-disk) | Done: this change |
| 34 | [Bookmark letters beside messages](#34-bookmark-letters-beside-messages) | Done: this change |
| 35 | [The conversation map beside CLI tabs](#35-the-conversation-map-beside-cli-tabs) | Done: this change; every measured limit met after a second pass, 3 not measured |
| 36 | [November audit fixes for many tabs and sessions](#36-november-audit-fixes-for-many-tabs-and-sessions) | Implemented and verified, 8 November 2026 |

### 1. Timestamp parsing

**Evidence:** the 14 s indexing burst spent 2.9 s in `ISO8601DateFormatter`, which parses through ICU. Its two shared formatters sat behind one lock, so the indexer's parallel readers also waited for each other.

**Change:** `ISO8601TimestampParser` uses `Date.ISO8601FormatStyle`. In a benchmark of 200,000 timestamps it took 0.52 µs each, against 28 µs, and as a value it needs no lock. On 1,380 timestamps sampled from local Claude, Codex, Gemini, and pi sessions, it gave the same dates. On other inputs:

- **Finer fractions:** it keeps micro- and nanoseconds, which the formatter cut to milliseconds.
- **A leap second (`:60`):** it accepts it, which the formatter didn't.
- **A leading space:** it rejects it, which the formatter accepted. No CLI writes either form.

### 2. Transcript text searches only during Find

**Evidence:** `TranscriptSearchableText` copied its whole text into a `String` and searched it on every body evaluation, even with no query. It also read the whole environment with `@Environment(\.self)`, so any environment change re-ran it ([objc.io](https://talk.objc.io/episodes/S01E409-environment-preference-updates)).

**Change:** without a query, the body returns plain `Text` straight away. Only the view that draws highlighted matches reads the whole environment, which it needs to resolve theme colors.

Since [item 5](#5-text-selection-on-very-long-blocks), every block is an AppKit text view and none reads the whole environment: the reader resolves its text colors once from the theme and color scheme, and a block converts its text for AppKit only when its text, style, colors, or matches change.

### 3. Fast `AttributedString` to `String` conversion

**Evidence:** the indexing burst spent 1.9 s in the standard library's generic `String.init`, reading an `AttributedString` one character at a time. The cause is the SDK, not the code:

- Built with the macOS 26.5 SDK, as the release workflow's `macos-latest` runner builds, `String(text.characters)` compiles to the generic `String.init`.
- Built with Xcode 27's SDK, it calls Foundation's own conversion.
- `String(text.characters[...])` calls Foundation's conversion with either SDK.

On 10,163 text blocks from real Claude replies, the 26.5 SDK build took 348 ms the first way and 3.5 ms the second, with identical results. The v1.0.8 release binary calls the generic initializer in:
- `PreparedTranscriptMarkdown`, which prepares every transcript page;
- the search segments;
- `TranscriptSearchableText`;
- search highlighting;
- the Markdown parser's code blocks.

**Change:** these call sites now use `plainText`, which converts through the slice. Search highlighting also stops converting the text before each run again, which made it quadratic in the number of runs.

The Markdown parse itself stays. The search index stores the text as the reader displays it, block by block, so it needs the parsed blocks. Item 49 reads their text without the styles.

### 4. One position marker view per transcript entry

**Evidence:** each transcript entry has a `TranscriptEntryPositionMarker` background, an `NSViewRepresentable` that records the reading position. Each one adds two AppKit views, the marker and SwiftUI's host for it, and the profile shows them visited by:
- the accessibility focus walk;
- hit testing on every mouse move;
- AppKit's tracking-area updates.

In `TranscriptInteractionMeasurements`, after item 8, removing the markers takes the median scroll step from 9.7 to 4.8 ms with 240 entries, and from 34 to 17 ms with 640. It takes 200 hit tests from 494 to 417 ms. Those runs also skip the reader's own scroll handling, such as recording the reading position, so not all of the difference is the views.

**Change:** the entries' `Layout` records their ordered frames as it places them, and one AppKit observer converts those stack-local frames to scroll-view coordinates. A scroll update binary-searches the ordered frames instead of scanning every entry. Direct entry lookup remains constant-time for restoration, paging, and Find. The layout hands changed frames to a pending restoration immediately, preserving the same-pass correction when a page loads above.

`TranscriptInteractionMeasurements`, release build, median of three runs each. Every metric resets to an explicit viewport first: scrolling starts at the top; hit testing, Find, and lookup start at the midpoint. Position lookup measures 1,000 searches for the first visible entry through the same type-agnostic harness adapter on both implementations:

| Entries and accessibility | AppKit views | Scroll p50 / p95 / worst | 200 hit tests | Open Find | 1,000 position lookups |
| --- | --- | --- | --- | --- | --- |
| 240, off | 2,082 → 1,604 | 5.5 / 6.6 / 9.9 → 4.0 / 5.1 / 5.4 ms | 508 → 440 ms | 59.8 → 56.1 ms | 17.0 → 0.2 ms |
| 240, on | 2,082 → 1,604 | 5.4 / 6.8 / 7.3 → 4.1 / 5.2 / 5.6 ms | 511 → 438 ms | 116 → 103 ms | 17.0 → 0.2 ms |
| 640, off | 5,482 → 4,204 | 17.4 / 20.1 / 21.7 → 13.6 / 15.4 / 16.0 ms | 1,462 → 1,319 ms | 73.4 → 91.1 ms | 43.6 → 0.2 ms |
| 640, on | 5,482 → 4,204 | 18.2 / 20.0 / 20.4 → 14.9 / 17.2 / 18.0 ms | 1,467 → 1,283 ms | 317 → 310 ms | 44.3 → 0.2 ms |

Opening Find with 640 entries and accessibility off reproducibly regressed from 73.4 to 91.1 ms. A supplemental investigation with temporary instrumentation, which the committed harness does not include, put the extra time in synchronous SwiftUI layout during the opening turn rather than in the geometry layout: `TranscriptEntryGeometryLayout` did not place entries during that update, so rebuilding its registry is not the cause. The likely cost is the `GeometryReader` wrapper that supplies an exact transcript width to the custom layout; removing it made full-width and readable-width layout incorrect, and no small safe replacement was found. The other three Find configurations were unchanged or faster.

**Method:** Apple M4 Pro, 24 GB, macOS 26.6.1, Xcode 27.0 (Swift 6.4, macOS 27.0 SDK). The baseline was commit `895744b` with only the harness from `95ed3dd` copied over; after was `95ed3dd`. Reproduction commands:

```sh
git show 95ed3dd:Tests/JustSessionsTests/Performance/TranscriptInteractionMeasurements.swift > /tmp/issue-53-fair/TranscriptInteractionMeasurements.swift
git switch --detach 895744b
cp /tmp/issue-53-fair/TranscriptInteractionMeasurements.swift Tests/JustSessionsTests/Performance/TranscriptInteractionMeasurements.swift
for run in 1 2 3; do JUSTSESSIONS_PERF=1 swift test -c release --filter TranscriptInteractionMeasurements; done
git reset --hard 895744b
git switch issue-53-transcript-marker-geometry
for run in 1 2 3; do JUSTSESSIONS_PERF=1 swift test -c release --filter TranscriptInteractionMeasurements; done
```

Raw output is in `/tmp/issue-53-fair/baseline.txt` and `/tmp/issue-53-fair/after.txt`. The machine was not isolated; the first 240-entry baseline run was slower than the other two, so the table reports medians rather than best runs.

### 5. Text selection on very long blocks

**Evidence:** cmux found that `Text(...).textSelection(.enabled)` on macOS lays out the whole text, and drag-selecting a long block can freeze the app ([cmux #4625](https://github.com/manaflow-ai/cmux/issues/4625)). The transcript enables selection on every Markdown block.

Every selectable block is a `SelectionTextField` in a host view. Of the window's 2,082 AppKit views with 240 entries, 840 are these, against 480 for the position markers. In `TranscriptInteractionMeasurements`, after item 8, turning selection off takes the median scroll step from 9.7 to 6.0 ms with 240 entries, and from 34 to 25 ms with 640. It also takes opening Find from 27 to 21 ms.

**Measured (issue #54):** moving `.textSelection(.enabled)` from each Markdown block, code block, and table cell to the message root was tested with `JUSTSESSIONS_PERF=1 swift test -c release --filter TranscriptInteractionMeasurements`. The unchanged baseline was run three times; the prototype once before it was rejected. SwiftUI propagated selection to every `Text` leaf, including labels and list markers, instead of making one surface. The paired `SelectionTextField` and host count rose from 420 to 660 with 240 entries, and from 1,120 to 1,760 with 640. At 640 entries with accessibility off, the median scroll step regressed from 16.5–16.9 ms to 34.4 ms in the single prototype run.

**Conclusion at the time:** keep the per-block selection. One native selection surface for the mixed message hierarchy would require a custom `NSTextView`/TextKit renderer.

**Change:** a selection now runs across blocks and messages (RDR-47), so every text block is a `TranscriptTextView`, an `NSTextView` on a TextKit 1 stack it assembles itself, and `TranscriptTextSelectionCoordinator` follows a drag across them. Each block is now a `TranscriptTextView` in an `AppKitPlatformViewHost`, and the window holds one more AppKit view per block: 420 more with 240 entries. The text view caches its measured size per width and lays out again only when placed at a width its lines don't fit. Lines are padded to the height SwiftUI gave them, so document heights are unchanged.

`TranscriptInteractionMeasurements`, release build, base `b9f72d9` and the branch run alternately, three runs each, medians. Load average was 5–8 throughout, from other sessions on the machine, so the scroll steps are slower than in item 4 on both sides:

| Entries and accessibility | AppKit views | Scroll p50 / p95 / worst | 200 hit tests | Open Find | Close Find |
| --- | --- | --- | --- | --- | --- |
| 240, off | 1,300 → 1,720 | 11.0 / 11.6 / 11.9 → 10.8 / 11.8 / 12.0 ms | 487 → 397 ms | 53.2 → 33.8 ms | 24.8 → 22.3 ms |
| 240, on | 1,300 → 1,720 | 10.8 / 11.4 / 12.5 → 10.2 / 10.9 / 12.1 ms | 493 → 397 ms | 55.6 → 48.2 ms | 25.1 → 19.4 ms |
| 640, off | 3,400 → 4,520 | 30.4 / 34.2 / 39.2 → 31.3 / 34.9 / 35.3 ms | 1,295 → 1,092 ms | 96.6 → 96.1 ms | 63.3 → 60.7 ms |
| 640, on | 3,400 → 4,520 | 29.8 / 32.1 / 33.0 → 29.6 / 31.5 / 32.7 ms | 1,325 → 1,057 ms | 144 → 130 ms | 71.7 → 61.1 ms |

Scrolling is within run-to-run noise, hit testing is 15–20% faster, and Find is no slower. Document heights matched exactly: 29,576 and 78,876 points. Dragging across a single very long block, the case cmux reported, was not measured.

### 6. Terminal drawing

**Evidence:** this is the largest steady cost: 43% of the main thread's busy time over the whole recording, and up to a fifth of a core while new output took about 1%. When a change reaches the bottom row, SwiftTerm repaints from the changed rows down to the bottom of the view. TUI status lines and spinners do that constantly. The app uses SwiftTerm 1.15.0, through its [fork](build-and-release.md#swiftterm-fork), with CPU drawing.

**Change:** Ghostty, which you can choose under Settings › Appearance › Terminal › Engine, draws with Metal on its own renderer thread, and parses output off the main thread. In the repaint workload, the main thread spent 1.2% of a core on a Ghostty tab, against 14.8% on a SwiftTerm tab; see [Terminal engines](#terminal-engines-ghostty-and-swiftterm).

**SwiftTerm's Metal drawing, measured (issue #52):** the pinned SwiftTerm already has a Metal renderer, off by default, behind `setUseMetal(_:)`; no upgrade is needed to try it. It keeps each row in GPU buffers and redraws only the rows that changed, and falls back to Core Graphics if Metal can't start. The app doesn't turn it on; `TerminalEngineMeasurements` does, for its *SwiftTerm (Metal)* case, so Ghostty, SwiftTerm, and SwiftTerm with Metal run through the same output. Release build, three runs each, medians:

| Workload | SwiftTerm | SwiftTerm, Metal | Ghostty |
| --- | --- | --- | --- |
| Repaint, 1 tab: CPU | 8.8% | 8.8% | 3.4% |
| Repaint, 1 tab: main thread | 6.4% | 7.0% | 0.8% |
| Repaint, 1 tab: longest main-thread gap | 28 ms (25–35) | 182 ms (157–218) | 24 ms |
| Repaint, 1 tab: frames drawn of 150 | 150 | 136 (134–140) | 150 |
| Bulk 20 MB: time | 0.78 s | 0.79 s | 0.20 s |
| Repaint, 5 tabs, 1 shown: CPU | 10.8% | 14.3% | 4.8% |
| Repaint, 10 tabs, 1 shown: CPU | 11.9% | 19.2% | 5.6% |
| Repaint, 10 tabs, 1 shown: frames drawn | 149 | 481 | 150 |

At this SwiftTerm revision, Metal saves no CPU on these workloads, drops about a tenth of the frames, and stalls the main thread for 150–200 ms at a time where Core Graphics stays under 35 ms. With hidden tabs it costs more, not less: a hidden tab's Metal view keeps drawing, since `setNeedsDisplay` on an `MTKView` isn't stopped by a hidden ancestor the way `draw(_:)` is, so the app's hidden-tab batching (`TerminalOutputCoalescer`) would be partly undone. **Not turned on**, and no switch for it is shipped. The measurement case stays so the comparison can be run again after a SwiftTerm upgrade. Not checked: how Metal looks, selection highlights, the cursor, IME, transparency, and Retina scaling, which need a person at a real terminal.

**Plan for SwiftTerm, the default engine:**
1. Upgrade to SwiftTerm 1.20.0 by rebasing the fork onto it. Version 1.16.0 notes improved baseline performance, and 1.20.0 is the last release before breaking changes.
2. Run `TerminalEngineMeasurements` again. Metal is worth turning on only if the gaps, the dropped frames, and the hidden-tab drawing are gone and the CPU saving is real.
3. Then check visually: selection, insets, transparency, the cursor, and the app's own drawing.

The draft line-layout cache ([SwiftTerm #449](https://github.com/migueldeicaza/SwiftTerm/pull/449)) is not merged.

### 7. The search context changes on every transcript update

**Evidence:** `TranscriptScrollView` set `transcriptSearchContext` with a new `reveal` closure on every body evaluation. SwiftUI can't compare closures, so each transcript update re-ran every text block and tool-call list, and remeasured them. With the closure removed, the median scroll step halved: from 71 to 37 ms with 240 entries.

**Change:** the context holds the position controller instead of a closure, and is `Equatable`. It compares the query, the selected match, the navigation revision, and the controller by identity, which is everything text blocks read. See item 8 for the measurements together.

### 8. Scrolling re-rendered every transcript entry

**Evidence:** scrolling changes `visibleEntryIndex`, the `@State` behind the transcript's `.scrollPosition(id:)`, each time a new entry reaches the top. Each change re-ran `TranscriptScrollView.body`, which rebuilt every entry, and SwiftUI then remeasured the whole non-lazy stack. In `TranscriptInteractionMeasurements`, one scroll step took a median of 71 ms with 240 entries, and 187 ms with 640. The window can't draw during those steps, so scrolling a long transcript ran at about 14 frames a second or fewer.

**Change:** the entries are their own view, `TranscriptEntriesStack`, compared by its inputs: the transcript, the provider, and the position controller. These stay the same while you scroll, so SwiftUI skips the entries. Together with item 7:

| Measure | 240 entries, before → after | 640 entries, before → after |
| --- | --- | --- |
| Median scroll step | 71 → 9.7 ms | 187 → 34 ms |
| Worst scroll step, accessibility on | 172 → 15 ms | 459 → 62 ms |
| Opening Find | 82 → 27 ms | 222 → 70 ms |

### 9. SwiftUI's scroll position tracking

**Evidence:** after item 8, much of each scroll step is SwiftUI's own tracking for `.scrollPosition(id:)` and `.scrollTargetLayout()`. On every scroll it searches the entries for the one closest to the anchor (`ScrollStateRequestTransform.findClosestSubview`), then marks the state that changed as dirty. Both grow with the number of entries.

**Change:** the reader no longer uses `.scrollPosition(id:)`, `.scrollTargetLayout()`, or `visibleEntryIndex`. `TranscriptScrollPositionController` already recorded and restored the reading position on its own. Every entry is laid out, so it finds any loaded entry's marker without SwiftUI's help. Where the reader set `visibleEntryIndex`, it also either called `ScrollViewProxy.scrollTo` or asked the controller to restore a position:
- the initial position;
- Find's navigation;
- a page loading or going to the first message with paging;
- **First message** and **Latest message** without paging.

Scrolling no longer updates `TranscriptScrollView` at all. `TranscriptInteractionMeasurements`, release build, median of three runs each:

| Measure | 240 entries, before → after | 640 entries, before → after |
| --- | --- | --- |
| Median scroll step, accessibility off | 10.3 → 4.8 ms | 35.5 → 16.3 ms |
| Median scroll step, accessibility on | 10.8 → 4.9 ms | 37.8 → 17.6 ms |
| 60 scroll steps, accessibility off | 694 → 310 ms | 2,158 → 1,000 ms |
| Worst scroll step, accessibility off | 59 → 22 ms | 56 → 37 ms |

Hit testing and the view count are unchanged. With 240 entries and accessibility off, the first time Find opens after scrolling took 49 instead of 29 ms. Opening it again took 20 instead of 28 to 30 ms. With 640 entries, and with accessibility on, opening Find took about as long as before. The first update after scrolling seems to pay once for what each scroll step paid before.

### 10. Message search decoded every image

**Evidence:** `SessionMessageTextReader` reads a session through the reader's own page source, then drops image entries. By then each image's base64 had been decoded into `Data`, and its header read with ImageIO. A page held all of them until it was done.

**Change:** the reader takes `decodesImages`, and message search turns it off. Each image keeps its entry, holding `TranscriptImage.undecoded`, so the entries after it keep their IDs and turns. The readers hand images to `TranscriptBuilder` through an `@autoclosure`, which it only runs while decoding images.

`MessageSearchReadingMeasurements` reads 100 generated messages, each with one PNG, the way search does:

| Images in each message | CPU, decoding → undecoded | Decoded image bytes a page holds |
| --- | --- | --- |
| None | 3.2 → 3.1 ms | 0 |
| 160 KiB of base64 | 40 → 31 ms | 12 MiB → 0 |
| 744 KiB of base64 | 156 → 135 ms | 49 MiB → 0 |

The gain is smaller on real sessions. On one contributor's 46 Claude Code and 163 Codex sessions with images, 3.3 GB in all, CPU went from 2.46 to 2.37 s and from 7.29 to 7.15 s. The largest page held 10 and 11 MiB of decoded images, and now holds none; the indexer reads 3 sessions at once. JSON parsing, which still reads each base64 string, takes about half of the remaining time for Claude Code, and a third for Codex. In Codex rollouts, most image bytes are in tool outputs and events, which the reader already skips without parsing; only 9% are in messages.

### 11. Codex's compacted records are parsed in full

**Evidence:** a Codex `compacted` record carries the conversation it replaced, images included. The reader only shows a note for it, but the line check let the line through, so the whole record was JSON-parsed. In the 163 Codex sessions of item 10, these records held 306 MiB of image base64, 16% of all of it, and more than the messages themselves. In the 1,257 compressed files of item 50, 259 hold 1,365 of them, 744 MiB of 8.3 GiB. The median is 283 KiB, a tenth are over 1.4 MiB, and the largest is 11.3 MiB. One over the 16 MiB a reader takes showed "This record is too large to preview." instead of the note.

**Change:** `CodexTranscriptLineFilter` tells a compaction, with its time, from the start of its line, so nothing after it is parsed and its size no longer matters. A line in any other layout than Codex's own is still parsed.

**Measured:** a temporary probe read all 1,214 listed Codex sessions three times for search and once page by page, in release builds of `d960b866` and of this change, alternating, two rounds each, on an Apple M4 Max, macOS 27.0.1, Swift 6.4. It counted instructions, because other work kept the load average above 50. The whole run took 602–603 billion instructions before and 587–588 after, 2.5% less, and its peak footprint went from 203–212 to 184 MB. Both builds gave the same search text, entries, and timestamps for every session, among them 1,269 notes.

### 12. Every reader decoded its own images

**Evidence:** each `TranscriptImageView` decoded its image in a detached task of its own and kept the result. The reader lays out every loaded entry, so opening a session decodes all the images in its loaded pages at once. Opening the session again, after reading another one, decoded them all again. A second reader of the same session, such as a reading window beside the preview, decoded them a second time and kept a second copy.

**Change:** `TranscriptImageDecoder` decodes each image once for every view that shows it. It knows an image by a SHA-256 digest of its bytes, since each reader reads its own `Data` from the session file. Views asking for an image that is decoding wait for that decode. Decoded images stay in an `NSCache` of at most 128 MiB of pixels, which also empties when memory runs low. A view that goes away stops waiting, and a decode nobody waits for any more doesn't start. The digest names the bytes, so a cached image can't be an older version of the one asked for.

It adds no limit on how many images decode at once. Decoding runs off the main thread, and it lengthened the longest main-thread gap by only about 15 ms over the same transcript without images: 224 to 237 ms, against 208 to 219 ms. A limit would only make the images in sight wait for the others.

`TranscriptImageDecodingMeasurements`, release build, two runs each. The session has 24 screenshots of 2880×1800 in 240 entries:

| Measure | Before | After |
| --- | --- | --- |
| One reader: CPU until the process settles | 1.05–1.14 s | 1.04–1.08 s |
| One reader: memory footprint growth | 413 MB | 401–414 MB |
| Opened again after closing: CPU | 1.01–1.16 s | 0.36 s |
| Opened again after closing: memory footprint growth | 378–390 MB | 66–96 MB |
| Two readers at once: CPU | 2.0–2.2 s | 1.25–1.27 s |
| Two readers at once: memory footprint growth | 580–655 MB | 422–429 MB |
| Four readers at once: CPU | 4.3–4.5 s | 2.0 s |
| Four readers at once: memory footprint growth | 1.27 GB | 515–564 MB |

Laying out the same 240 entries without images takes about 0.23 s of CPU, which each extra reader still pays. Time until settled and the longest main-thread gap barely changed, since layout dominates both. The process kept 220 to 530 MB after its readers closed before the change, and 280 to 434 MB after it. Freed memory isn't returned right away, so that measure can't show the cache's share; the cache holds at most 128 MiB.
### 13. Each OpenCode page read every message's data

**Evidence:** to read one page of an OpenCode session, `OpenCodeTranscriptIndex` read every message of the session. SQLite checked and rewrote each message's JSON, and the app then parsed it, before the page read the parts of its own few messages. A user's message keeps the diffs of the files it changed, whole files, in that JSON. Each page of a long session cost as much as reading all of its messages, and paging back through it read them all again for every page.

**Change:** the index reads only the messages' ids, in order, from OpenCode's `(session_id, time_created, id)` index, without reading their data. A page then reads the data of only its own messages, one by one, by id. Nothing is cached between reads, so a message OpenCode rewrites, as when a reply fails, shows on the next read. Each message is a record, including one whose data is unreadable or isn't a user's or an assistant's message; such a record has no entries. OpenCode writes only those two kinds, so record numbers, and the entry ids made from them, stay the same.

`OpenCodeTranscriptPagingMeasurements`, release build, median of five each, two runs before and two after:

| Measure | 1,000 messages, before → after | 10,000 messages, before → after |
| --- | --- | --- |
| Latest page | 6.4–6.8 → 1.7 ms | 50 → 2.2 ms |
| Latest page, then five earlier ones | 37 → 10 ms | 298–300 → 13 ms |
| A page in the middle | 6.2–6.3 → 1.7 ms | 50 → 2.2 ms |
| Whole session read for message search | 29 → 29 ms | 382–384 → 305–307 ms |

Message search reads a session in pages of up to 5,000 entries, so it read the index only a few times before the change. Most of its time is reading every message's data and parts, which it still needs.

### 14. A CLI activity change updates only the rows in view

**Question (issue #61):** when a CLI's activity changes, `ConversationStore` publishes, and every view that observes the store is invalidated. Does that re-render rows whose session didn't change, and would a narrower publication help?

**Measured:** `SidebarInteractionMeasurements`' store-change scenario, release build, with `Self._printChanges()` added to the sidebar's and detail view's bodies for the run. One activity change at 300 and at 2,000 sessions re-ran these bodies, every project expanded by a search, and every project collapsed:

| View | Expanded | Collapsed |
| --- | --- | --- |
| `ConversationSidebarView` | 1 | 1 |
| `WorkspaceDetailView` | 1 | 1 |
| `SidebarProjectSection` | 24–25 | 50 |
| `SidebarProjectRow` | 24 | 24 |
| `SidebarSessionRow` | 21–24 | 0 |

The same at 300 and at 2,000 sessions: the sidebar's lazy list builds only the rows in its viewport, so the count is set by the window, not the library. The turn took 15–18 ms expanded and 8–10 ms collapsed. In a Time Profiler recording of the turn and the one that follows, the app's own bodies, which filter `terminalSessions` and sum up each project's activity, were the top frame in 13% of samples; about 60% were SwiftUI re-measuring the lazy stack's rows (`_LazyLayout_Subviews.apply`, `sizeThatFits`).

**Conclusion:** the store already suppresses unchanged activity, and SwiftUI already limits the work to the rows in view. Cutting the turn further would mean making each row skip its body and layout when its own values didn't change, which needs the rows to stop observing the store and take their values from the section instead. That is a wider change to the sidebar's rows and their menus for a saving of perhaps 5–10 ms on an event that happens at most once a second per CLI. Not done.

### 15. Terminals in minimized windows drew as if in sight

**Evidence:** a tab's terminal batches its output and stops drawing while the tab is hidden behind another, but nothing told it about its window. A selected tab in a minimized window, or one covered by another window, fed and drew every byte as one in sight does. `TerminalWindowVisibilityMeasurements` replays a full-screen TUI repainting 40 rows at 30 frames a second through one `SelectableTerminalView` for 3 seconds, release build, median of five, as a share of one core:

| Window | Before | After |
| --- | --- | --- |
| In sight | 13–22% | 22% |
| Covered by another window | 15–22% | 22% |
| Minimized | 22% | 3.4% |
| Bound: the tab hidden, window in sight | 3.8–4.0% | 3.8% |

The in-sight figure varies between runs with what else the machine is doing; the bound and the minimized figure after the change are steady.

**Change:** `TerminalInsetView` follows its window's `didMiniaturize` and `didDeminiaturize` notifications and treats a minimized window's terminal as a hidden tab: output is batched at 8 Hz and drawing waits, through the same `setWorkspaceActive` both engines implement. Restoring the window flushes and redraws, as selecting a hidden tab does. The CLI keeps running and its process is read as before, so notifications and attention are unaffected. A tab dragged into another window follows that window.

A covered window is left alone. macOS reports `NSWindow.occlusionState` only to a running app, never to a test process, even one with the regular activation policy, so a check on it couldn't be tested here, and the window server's own occlusion culling already applies to its drawing. The measurement keeps the covered state as a reference.

### 16. Typing beside flooding terminals

**Question (issue #58):** every terminal's output is parsed on the main thread. SwiftTerm's `LocalProcess` yields after about 4 ms of delivery per process, and the app batches a hidden tab's output (`TerminalOutputCoalescer`), but nothing shares a budget across terminals. Does a keystroke in one tab wait behind the others' output, and would a cross-terminal scheduler help?

**Measured:** `TerminalFairnessMeasurements`, release build. A quiet SwiftTerm tab runs `cat`; 60 markers are typed into it, one every 50 ms, and each is timed until its echo is in the terminal's buffer, read from the main queue every 2 ms, so a stall there delays the reading as it delays the display. Other tabs flood from scripts on their own pseudo-terminals, visible beside it as split panes or hidden as the workspace hides them.

| Other tabs | Keystroke to echo, p50 / p95 | Flood lines parsed in about 4 s |
| --- | --- | --- |
| None | 2.3 / 6.7 ms | — |
| 1 visible, as fast as it can (about 50 MB/s) | 4.1 / 10.0 ms | 1.6 M |
| 3 visible, as fast as they can | 17 / 24 ms | 1.4 M |
| 5 hidden, as fast as they can | 34 / 44 ms | 3.1 M |
| 1 visible and 5 hidden, as fast as they can | 31 / 49 ms | 2.3 M |
| 1 visible and 5 hidden at 25,000 lines/s each, about a 2 MB/s build log | **1.9 / 4.3 ms** | 0.56 M |
| 1 visible and 5 hidden at 5,000 lines/s each | 2.1 / 4.9 ms | 0.11 M |

Keystrokes wait only when the other terminals print as fast as a pseudo-terminal carries, about 50 MB/s each and 60 MB/s parsed in all, which no CLI does. Six terminals each printing a fast build log, 12 MB/s in all, leave typing where it is alone. Making the hidden tabs' batches smaller (16 or 4 KiB instead of 64) changed nothing, since at flood rates every read from the pseudo-terminal already exceeds the batch size and is parsed on arrival; the wait is the parsing itself.

**Conclusion:** SwiftTerm's per-process budget and the app's hidden-tab batching are enough at any rate a CLI reaches. A shared budget across terminals would only matter under a synthetic flood, and would have to keep SwiftTerm's own backpressure working. Not done. The suite stays to check this again after a SwiftTerm upgrade or with Ghostty, which parses off the main thread.

### 17. SSH connections during a remote refresh

**Evidence:** a refresh runs its folder lookup and six provider copies sequentially; OpenCode and Antigravity also run snapshot and cleanup commands. Without multiplexing, each is a separate SSH login. Cached mirrors and rsync deltas already reduce the bytes copied. This change could not be timed against a live host: Multipass was unavailable and macOS Remote Login was off (`ssh localhost` was refused), so there is no handshake, snapshot, transfer, or cleanup timing and no latency claim.

**Change:** one remote-session refresh gives its folder lookup, snapshot commands, rsync copies, and cleanup commands the same app-owned OpenSSH control socket. Each refresh has a unique directory owned only by the current user, including concurrent refreshes, and explicitly asks its own master to exit before removing the directory on success, failure, or task cancellation; a 60-second persistence limit is the fallback if the app exits first. A stale socket from an earlier process has a different path. Host aliases and their users, ports, jump hosts, host-key policy, and other SSH settings still resolve normally. A host with `ControlMaster no`, `ControlPath none`, `ControlPersist no`, or a control path of its own receives no app-owned sharing.

The unit coverage checks option construction, config precedence, private and distinct socket directories, idempotent teardown, cancellation, and the same options in remote commands and rsync. A disposable Linux target and a separate macOS account remain required to verify actual reuse and teardown over SSH.
### 18. Workspace windows repeated discovery and message indexing

**Evidence:** every workspace window owned a `ConversationStore`, and every store owned its own message index and ran its own full local refresh. `SharedWorkspaceReadMeasurements` compares those isolated objects with the app-scoped service, using eight generated Codex sessions (209,256 source bytes), simultaneous cold indexing, and three release-build runs per configuration. Counts were identical in all three runs; times below are medians.

| Windows | Source reads, isolated → shared | Bytes read | Index entries / folded copies | CPU time | Wall time |
| --- | --- | --- | --- | --- | --- |
| 1 | 8 → 8 | 209,256 → 209,256 | 8 / 8 → 8 / 8 | 18.4 → 18.3 ms | 13.1 → 13.0 ms |
| 2 | 16 → 8 | 418,512 → 209,256 | 16 / 16 → 8 / 8 | 36.1 → 17.7 ms | 13.6 → 12.3 ms |
| 4 | 32 → 8 | 837,024 → 209,256 | 32 / 32 → 8 / 8 | 82.1 → 16.4 ms | 15.0 → 11.8 ms |

Repeating the identical generation caused zero additional reads in every case. A blocked-reader test starts two users while the one read is still in flight and observes one reader call, rather than merely serial calls. Another service-level case blocks full discovery until all windows have joined it. Its adapter scans were 1/2/4 with isolated stores and 1/1/1 when shared; a fake compatible tmux recorded 3/6/12 subprocess probes before and 3/3/3 after. Each configuration ran three times with the same counts.

**Change:** `WorkspaceReadService` is owned by the app and passed to each workspace. It owns one `SessionMessageIndexer`, one set of adapters and command resolver, and one in-flight full-discovery task. The indexer keeps each active search user's session set and indexes their union, so one window changing hosts, filters, or closing cannot prune or cancel another's text. Generations reject a read that finishes after an append, rename, deletion, or host removal changed the desired set. Text leaves memory only after the final search user and the existing grace delay; restarting within it reuses the in-memory index. A closed window leaves the shared discovery running for other waiters, but the final waiter synchronously marks and evicts it so an immediately opened window starts fresh. Adapter scans check cancellation between reads, tmux probes are bounded, and only the current discovery generation commits the selected tmux server. Selection, sidebar filters, expanded projects, terminal tabs, alerts, and all other presentation state remain in each window's store.

**Limits:** this is a service-level proxy, not four real SwiftUI windows. Its cold caches read zero cache bytes; it does not quantify warm cache decoding. Peak RSS was recorded for the process (about 54–56 MB) but was cumulative across cases, so it cannot isolate per-configuration memory; index-entry and folded-copy counts are the useful memory bound. The fake tmux proves subprocess coalescing but is not a live shell or SSH measurement. Periodic lightweight probes remain per window; this change shares only full refreshes and search indexing.

### 19. The working spinner re-rendered the window 30 times a second

**Evidence:** `WorkingSpinner`, the turning arc beside a session whose CLI is working, animated with a `TimelineView(.animation(minimumInterval: 1 / 30))`. Each tick invalidated the window's whole SwiftUI hosting view: in a Time Profiler trace of v1.2.4 at idle with one CLI working and five tabs open, 2,567 of 10,000 ms were inside `NSHostingView.layout` → `ViewGraphRootValueUpdater.render`, every one a full `ViewGraph.updateOutputs` pass, and `TimelineView<>.UpdateFilter.updateValue` the only per-frame trigger in them. The main thread was busy 35% of the time with nothing happening, and every click, tab switch, and keystroke queued behind those renders. A shared clock publishing one angle would have cost the same: the price is the hosting view's re-render, not the number of timelines.

Traces recorded with `xcrun xctrace record --template 'Time Profiler' --instrument Hangs --attach <pid> --time-limit 10s`, attached to the running app, this session's CLI working the whole time, no interaction. Apple M4 Pro, macOS 26.6.1, Xcode 27.0, release builds.

| Build | Main thread busy | Inside `NSHostingView.layout` | Hangs |
| --- | ---: | ---: | --- |
| v1.2.4, before | 35.0% | 25.7% | none |
| After, run 1 | 3.3% | 0.0% | none |
| After, run 2 | 3.0% | 0.0% | none |
| After, run 3 | 3.7% | 0.0% | none |
| After, run 4 | 3.5% | 0.1% | none |

**Change:** the arc is a `CAShapeLayer` in a small `NSViewRepresentable`, turned by a repeating `CABasicAnimation` on `transform.rotation.z` that the render server runs; SwiftUI draws the view once. The animation runs only while the arc can be seen — the view is in a window that is not minimized, neither it nor an ancestor is hidden, and the SwiftUI view hosting it is not at zero opacity, which is how the app keeps hidden content mounted — and is removed otherwise, so a spinner in a hidden tab, a hidden sidebar panel, or a minimized window costs the render server nothing; one in a window covered by another, or clipped out of a scroll view, still turns. Reduce Motion still shows the arc standing still. The stroke color is resolved from the view's effective appearance, as the SwiftUI arc's `ThemePalette.live` was. `WorkingSpinnerRenderingTests` checks the arc draws in the live color of each appearance, that held still it covers the pixels the SwiftUI arc did, and that no view under `Views/` animates with a per-frame `TimelineView` again; `WorkingSpinnerLifecycleTests` checks it stops and restarts with opacity and hiding, and stops on leaving the window.

**Limits:** the remaining 3–4% is Ghostty frame delivery and periodic syncs, not SwiftUI. The hosting view still re-renders whole on every state change it observes, and a tab switch and a right-click still stall in accessibility walks of it; those are separate items.

### 20. The notification bell's list on each sidebar redraw

**Question (issue #176):** the bell in the sidebar header observes the store, so it works out its list on every store change, and the activity sync now also times each wait. Does that slow the sidebar?

**Measured:** `SidebarInteractionMeasurements`, release build, Apple M4 Max, macOS 27.0.1. The bell's branch and its base, `f156493`, ran the populate, filter, store-change, and preview scenarios alternately, twice each; every figure is a median of three. Another session's builds kept the load average between 4 and 6.

| Turn, 2,000 sessions | Base, two runs | Bell, two runs |
| --- | --- | --- |
| A store change, projects collapsed | 6.8, 7.8 ms | 6.7, 7.1 ms |
| A store change, every project expanded | 28.1, 30.3 ms | 33.0, 30.9 ms |
| Listing the sessions (replace and first render) | 38.0, 39.6 ms | 39.2, 35.5 ms |
| Click to preview | 37.5, 40.5 ms | 40.7, 41.2 ms |

A first pass ran the whole suite on the base, then on the bell, minutes apart: populate and preview at 2,000 sessions took 26 and 22 ms on the base and 46 and 40 ms on the bell. Run alternately, both sides took 42–46 ms and 37–41 ms, so that gap was the machine's load changing between the passes.

The list costs one look at each window's tabs and at this window's CLIs in tmux with no tab, never at the sessions, and the store publishes the wait times only when a wait starts or ends (`WaitingForYouStartTimesSyncTests`).

**Conclusion:** no measurable change.
### 21. Every sidebar row hosted its hover menus

**Evidence:** every tab switch stalled the main thread for about 270 ms, a microhang on every click in the Hangs instrument. In a Time Profiler trace of main at f156493 (after item 19), 5 tabs open, 20 tab clicks a second apart delivered as real mouse events: 20 hangs of 252–287 ms, 7,000 ms of the 26 s inside `NSHostingView.layout`, about 350 ms per click. Inside those, `AppKitPopUpAdaptor` accounted for 2,400 ms and `ViewGraphFeatureBuffer` 1,350, with `_CFBundleCopyLocalizedString` and `CUICatalog` under them: the ⋯ and + menus of every project row, and the ⋯ of every session row. Each row kept them in the view tree at zero opacity, for the pointer to find, and each `Menu` is an `NSPopUpButton` underneath; the hosted browser with 50 projects held 49 pop-up buttons among 283 AppKit views. A tab switch changes `selectedTerminalID`, every row observing the store re-evaluates, and every pop-up button's localized title and image are resolved and its view re-registered with accessibility, whether or not anything in the row changed. The focus-responder walk the baseline named (`AccessibilityNode.updateFocusResponder`) is real but small: ~100 samples in 26 s, 5 ms per switch, visiting every SwiftUI responder node once with a protocol-conformance lookup each; the hidden tabs' terminals are 4 of those samples.

Traces recorded with `xcrun xctrace record --template 'Time Profiler' --instrument Hangs --attach <pid> --time-limit 26s`, the clicks posted by a small accessibility driver (`/tmp/axdrive click 20 1`, tab buttons in rotation, CGEvents at their centers). Apple M4 Pro, macOS 26.6.1, Xcode 27.0, release builds, this session's CLI working throughout.

A stall is a stretch of main-thread samples no more than 2 ms apart: Time Profiler records the main thread only while it runs, so the stretch is time it could not take input. The Hangs instrument reports only stalls of about 250 ms or more, which is why an earlier version of this table counted no hangs after the change; the column below is the longest stall per click, from `/tmp/perf-perclick.py <timeprofile.xml>`.

| Build | Main thread busy | Inside `NSHostingView.layout` | Longest stall per click: median (range), clicks ≥ 100 ms | Focus walk samples |
| --- | ---: | ---: | --- | ---: |
| f156493, run 1 | 34.4% | 26.9% | 270 ms (259–287), 20 of 20 | 103 |
| f156493, run 2 | 34.7% | 27.9% | 277 ms (267–286), 20 of 20 | 112 |
| f156493, run 3 | 34.9% | 28.1% | 278 ms (128–287), 20 of 20 | 111 |
| df24945 (this change), run 1 | 13.1% | 7.8% | 87 ms (79–97), 0 of 19 | 156 |
| df24945, run 2 | 12.4% | 8.0% | 85 ms (74–106), 1 of 20 | 48 |
| df24945, run 3 | 12.7% | 8.1% | 88 ms (66–107), 1 of 20 | 56 |

The driver above reads the app's accessibility tree to find the tabs, as VoiceOver or another accessibility client would, and SwiftUI then keeps that tree up to date on every change. On main a5eb0d9, with this change merged, the same 20 clicks posted at fixed points with no accessibility calls (`/tmp/axdrive clickat`, app relaunched first) stall far less:

| Main a5eb0d9 | Longest stall per click: median (range), clicks ≥ 100 ms |
| --- | --- |
| No accessibility client, run 1 | 51 ms (43–58), 0 of 19 |
| No accessibility client, run 2 | 49 ms (42–53), 0 of 18 |
| Driver reading the tree, run 1 | 90 ms (84–116), 4 of 19 |
| Driver reading the tree, run 2 | 91 ms (84–111), 5 of 20 |

**Change:** a row puts its menus in the view tree only while the pointer is over it: `SidebarProjectRow` (⋯ and +), `SidebarSessionRow` and `SidebarSubagentRow` (⋯, in an overlay that never took room), and `SidebarOpenTabGroupHeading` (⋯ and +). The count each trades with stays in the layout, faded out, beside a placeholder of the menus' size, so hovering moves nothing; `SidebarHoverMenusTests` checks each row type's size with and without the pointer and the placeholder's, hosts every row type and checks it carries no pop-up button at rest, and hosts the 300-session browser harness and checks it holds only its header's filter (one pop-up). The host heading is left as it was: one heading per SSH host, not one per row, with its menus mounted and faded. The right-click menus are unchanged; `.contextMenu` adds no view until it opens.

**Limits:** a click still costs 42–58 ms with no accessibility tree and 66–116 ms once there is one, built by an accessibility client or by the first right-click (item 22): most of it `ViewGraph.updateOutputs` and `ScrollViewCommitMutation` re-evaluating the sidebar's rows because they observe the whole store, with the tree updated alongside; that is a later item's question. The focus walk's cost is SwiftUI's per node, not the app's, and was left as measured; the 156 samples in the first after run include the driving script's own accessibility reads when it starts, against 48 and 56 in the other two and 103–112 before. A row's menus appear on hover as before. At rest they are no longer in the view tree, so VoiceOver and Full Keyboard Access no longer reach the ⋯ and + as separate controls there; the same actions remain in the row's right-click menu. This was not checked with VoiceOver or Full Keyboard Access running.

### 22. The first right-click built the window's accessibility tree

**Evidence:** in v1.2.4 a right-click on a tab or sidebar row hung the main thread for 1.09 s. Presenting the context menu, AppKit asks the window-wide `NSHostingView` for its `accessibilityChildren`, which builds SwiftUI's accessibility tree for the whole window: every sidebar row with its pop-up buttons, and the tab bar, while item 19's loop kept the graph busy. After items 19 and 21 the same path costs one stall, on the first right-click after launch; in its 157 samples, 106 are inside `NSHostingView.accessibilityChildren` and `AccessibilityNode` under `NSContextMenuImpl.presentPopup`. In these recordings the tree it built was still there afterwards, kept up to date with every change, and the tab switches that followed cost what they cost under an accessibility client.

Measured on main a5eb0d9, the app relaunched before each recording, right-clicks and clicks posted as mouse events at fixed points (`/tmp/axdrive rightclick` and `clickat`), each menu dismissed by a click beside it. `/tmp/perf-rightclick.sh` right-clicks a tab and a sidebar row in turn; `/tmp/perf-mixed.sh` switches tabs and right-clicks a row after each switch. Stalls from `/tmp/perf-perclick.py` and `/tmp/perf-stalls.py <timeprofile.xml> 2 presentPopup`; traces under `/tmp/perf-3/`. Apple M4 Pro, macOS 26.6.1, Xcode 27.0, release build.

| Recording | First right-click after launch | Later right-clicks | Tab switches after the first right-click |
| --- | --- | --- | --- |
| Right-clicks only; driver reads the window's frame (`before-cold-1`) | 145 ms, then 45 ms as the menu opens | first on a row 51–54 ms; then 33 ms or less | — |
| Right-clicks and tab switches; driver reads the window's frame (`before-mixed-1`) | 137 ms, then 61 ms | 38 ms or less | 75–95 ms |
| Right-clicks and tab switches; no accessibility calls (`noax-mixed-1`) | 138 ms, then 64 ms | 20 ms or less | 69–89 ms |

**Change:** none. Presenting the nine SwiftUI context menus as `NSMenu`s built in AppKit and popped from the view under the pointer, as the terminal's menu is, would keep AppKit from asking the window for its tree. It means writing about a dozen SwiftUI menu-content views again as AppKit builders, and the ⋯ hover menus with them so that no menu exists twice; for one stall of about 140 ms per launch, the risk of the two drifting apart was judged not worth it.

**Limits:** `NSHostingView.accessibilityChildren` still runs in the first right-click's stack. After it, tab switches cost 69–89 ms for the remainder of these recordings, about 25 s each, instead of 42–58 ms (item 21); how long the tree stays in a longer session was not measured. An accessibility client is expected to build the tree as well, as the driver did here; VoiceOver and other clients were not tested. How much updating the tree costs depends on how many views re-evaluate on a change, which is the store-wide observation question.

### 23. Show N more under each project

**Question:** an expanded project now lists 10 sessions before **Show N more** (SBL-49), and the sidebar looks up the session the window shows on every redraw to keep its row listed. Does that slow the sidebar?

**Measured:** `SidebarInteractionMeasurements`, release build, Apple M4 Max, macOS 27.0.1. The branch and its base, `b9f72d9`, ran the populate, filter, selection, and store-change scenarios alternately, twice each, after one warm-up run each; every figure is a median of three. Other sessions' builds kept the load average between 9 and 15.

| Turn, 2,000 sessions | Base, two runs | Show N more, two runs |
| --- | --- | --- |
| Listing the sessions (replace and first render) | 20.6, 15.5 ms | 15.4, 15.8 ms |
| Recency filter, All to Recent | 14.0, 13.2 ms | 15.2, 12.5 ms |
| Shift-click the last row | 38.2, 37.7 ms | 37.5, 37.0 ms |
| A store change, projects collapsed | 7.3, 6.8 ms | 6.2, 6.0 ms |
| A store change, every project expanded by a search | 7.5, 9.4 ms | 7.2, 6.9 ms |

These scenarios expand projects with a search, which lists every match, so they measure the lookup on each redraw rather than a shorter list. The lookup is one dictionary read for the shown session, one pass over the listed projects, and one over its project's sessions.

**Conclusion:** no measurable change.

### 24. A growing Codex session's search text was read in full on every change

**Evidence (issue #56):** a changed session misses the search-text cache, and `SessionMessageTextReader` read it from its first page to its last, then rewrote its cache file. A live Codex session changes with every record the CLI writes. A first attempt (`3e2cace`, branch `issue-56-incremental-search-text`) wasn't merged: it hashed every byte twice, replaced the page reader with a slower one, and resumed at the start of a final page that, at 5,000 entries and 64 MiB, was usually the whole session.

**Change:** a Codex session read again after a change saves its text with a resume state: the file's device and inode, how many bytes the text came from, a SHA-256 of those bytes (a CRC-32 since November 2026; see item 36), and the final page's first record, its byte offset, and how many entries came before it. When the file has only grown, `CodexSessionTextResumer` reads from the final page's start to the end into memory once, hashes the bytes before it in 1 MiB chunks, checks the saved digest, and parses only the final page onwards with the same `TranscriptPageReader` and `TranscriptRecordDecoder.pageEntries` as a full read. Every byte is read once, so the digest and the parsed records describe the same bytes while the CLI writes. Any other change, such as an amended earlier record, a same-size rewrite, truncation, or a replaced file, or more than 64 MiB from the final page's start, reads the session in full.

- **Pages:** Codex search pages are now 256 entries, 4,096 records, and 8 MiB, so the final page is small. Full and resumed reads use the same limits, so tool calls merge into the same entries either way. Other providers keep 5,000 entries, 50,000 records, and 64 MiB: the smaller pages made reading a 10,000-message OpenCode session 312–317 → 340–355 ms (`OpenCodeTranscriptPagingMeasurements`).
- **When state is kept (historical; superseded by item 36):** a session's first read kept none, so indexing many sessions cost no hashing. The state is kept only if the file is unchanged, modification time included, from before the read to after the hash. Sessions on an SSH host keep none and are read in full as before: rsync replaces a mirrored session's file with a new one at every copy, so it could never resume and the hash would be wasted.
- **Cache:** the cache file starts with a small header, so a stale, other-version, or other-session file is turned down without decoding its text. The format went to version 2, so every session is read once more after the update. The resume state also records the page limits its text was read with, and text read with other limits is read again in full, since where pages end decides which tool calls merge.

`IncrementalMessageSearchMeasurements` (`JUSTSESSIONS_PERF=1 swift test -c release --filter IncrementalMessageSearchMeasurements`) runs the baseline and the new path in the same build, alternating, on two copies of each log. The baseline is `main` before the change: a full read on every change, in 5,000-entry pages, saved in the first cache format. Each operation runs three times per process. The table shows the median of three processes' medians, wall time in ms, baseline → resumable. CPU time was within 2% of wall time.

| Operation | 10 MiB | 100 MiB | 500 MiB | Realistic, 27 MiB |
| --- | --- | --- | --- | --- |
| Cold extraction | 14.2 → 14.4 | 138 → 139 | 699 → 718 | 300 → 297 |
| Unchanged hit | 0.1 → 0.1 | 0.4 → 0.4 | 1.9 → 1.9 | 5.3 → 5.3 |
| First change: full read, then the hash | 14.2 → 18.8 | 137 → 179 | 702 → 905 | 301 → 307 |
| One-record append | 14.4 → 7.1 | 137 → 44 | 688 → 199 | 298 → 36 |
| 10 consecutive appends, total | 144 → 70 | 1,373 → 444 | 6,818 → 1,988 | 2,983 → 365 |
| Earlier amendment plus growth, rebuilt | 14.7 → 22.9 | 137 → 217 | 671 → 1,050 | 301 → 321 |

For a one-record append, source bytes read went from 21.0 to 10.5, 210 to 105, 1,049 to 525, and 56.7 to 28.4 MB. The baseline reads every byte twice, once to index the lines and once to decode them; a resumed read hashes or parses each byte once. Records decoded went from 2,715 to 550, 27,096 to 1,129, 135,327 to 1,172, and 10,727 to 629. Memory during a resumed append rose by up to 4.4 MiB, the tail held in memory, against at most 1.6 MiB. The cache file is still rewritten in full each time; the header adds 130–340 bytes. An unchanged hit reads no source bytes and writes nothing in either path.

The synthetic logs are the first attempt's: one message, then groups of one message and 128 hidden 3.9 KB events. The realistic log is generated in the shape of a real 27 MiB rollout: 28.3 MB, 10,722 records, mostly tool calls, their outputs, and events, about 2.6 KiB a record. Its search has 1,587 entries, against 1,583 in the larger pages, which merged more tool calls. Each run of the new path was checked against a clean full read: entry IDs, segments, and the first match of seven queries, with Chinese, accents, emoji, and Markdown bold.

**Limits of the result:**
- **Measurement:** generated logs, Codex only, one Mac with a warm page cache: Apple M4 Pro (12 cores), 24 GB, macOS 26.6.1, Swift 6.4. The machine wasn't isolated; the load average was 3–8 from other work. One 500 MiB cold run took 851 → 1,064 ms with I/O waits; the medians leave it out.
- **The hash limits the gain:** at 100 and 500 MiB, a resumed append is mostly hashing the saved bytes at about 3.4 GB/s. It is 3.1x and 3.5x faster, not in proportion to the appended record. At 10 MiB it is 2.0–2.2x.
- **Costs:** the first change after a session's first read pays a full hash on top of the full read: about 2% on the realistic log, and about 30% on the synthetic logs, which have little to parse. An amendment pays for the failed resume and the rebuild's hash: about 7% and 57%. Codex appends; it doesn't amend.
- **Smaller pages:** pages of 128 entries, 2,048 records, and 4 MiB made realistic appends 36 → 24 ms, but cold extraction at 100 MiB 5% slower, so they weren't taken.

### 25. What a tab switch still costs

**Evidence:** after items 19–21, a tab switch with no accessibility client still stalls the main thread for about 60 ms. Main 5949e7bc, 3 tabs open, measured as in item 21 with no accessibility calls: the app relaunched before each run, 20 clicks a second apart posted at the tabs' centers (`/tmp/axdrive clickat`), each click's main-thread time counted from 50 ms before its first stall to 700 ms after (`/tmp/perf-6/clickcost.py`). Each click took 96–98 ms of main-thread time, and its longest stall was 63–65 ms (medians of two runs). Nearly all of it is SwiftUI's graph update, spread thin: about 15 ms of view bodies, 5 ms of preferences, 5 ms comparing environment values, 3 ms looking up localized strings again for the text that re-renders, and the rest AttributeGraph's bookkeeping for each view it invalidates. No one view stands out; what costs is how many views a switch invalidates.

Apple M4 Pro, macOS 26.6.1, release builds, the session's own CLI working throughout; medians of two runs of 18–19 detected clicks each.

| Build | Longest stall per click: median (range), runs 1 and 2 | Main-thread time per click: median |
| --- | --- | --- |
| Main 5949e7bc | 63 ms (44–68), 65 ms (58–69) | 96, 98 ms |
| Without the tab bar's scroll to the selected tab (experiment) | 65 ms (50–69), 66 ms (58–71) | 98, 102 ms |
| Tab project keys found once (#218) | 60 ms (56–65), 62 ms (48–66) | 92, 94 ms |
| Without the sidebar at all (experiment, the most there is to gain) | 32 ms (31–34), 33 ms (31–35) | 60, 58 ms |
| `@Observable` store alone | no change: the sidebar redrew as before (body counts below) | — |
| `@Observable`, and the selection read only where it shows (this change) | 38 ms (31–44), 37 ms (32–45) | 68, 70 ms |

- **The tab bar's scroll:** `ScrollViewCommitMutation` held about 18 ms of each click, under the tab bar's `scrollTo` of the selected tab. Without the scroll that time moved into the ordinary update and the click cost the same, so the scroll was only where an update already due ran; it was left as is.
- **Project keys:** each project row's activity summary read every tab's `projectDirectoryKey`, which resolved symlinks on disk each time, 2–3 ms per click. A tab's folder and host never change, so the key is now found once when the tab opens, as a session's is; the activity summary and the key no longer show in the trace.

- **The sidebar:** with the sidebar replaced by an empty view, a click cost about half as much, so about half of each switch was the sidebar redrawing. Counting body runs per click (a log line at the start of 19 views' bodies, 20 clicks; `/tmp/perf-6/bodycount.py` and `bodies.sh`), every switch ran `ConversationBrowserView`'s body twice and with it the whole sidebar: about 140 project-section and 70 project-row bodies for some 35 projects, as each section takes closures, which SwiftUI cannot compare. `ConversationStore` was an `ObservableObject`, so any change redrew every view observing it, but making it `@Observable` alone changed none of these counts: the browser's body itself read the selected tab, for Back and Forward, text zoom, the tab commands, and the onboarding tips, and recording the switch in the Back and Forward history changed its state a second time. The sidebar's body read it to keep the shown session's row listed.

**Change:** `ConversationStore` is `@Observable`, so a view redraws only when a property it read changes, and each read of the selection moved into a small modifier or view of its own: `WorkspaceNavigationControls` (Back and Forward, which now keeps the history), `SelectedTabTextZoomTarget`, `WorkspaceTabActionsValue` (the tab commands and ⌃Tab), `OnboardingTipsPresenter`, and `HiddenShownSessionReveal`. A switch now redraws only those, the tab bar's groups and tabs, the open tabs list, the rows of the sessions with tabs, and the detail view:

| Body runs per click | Before | After |
| --- | ---: | ---: |
| `ConversationBrowserView`, `ConversationSidebarView` | 2 each | 0 |
| `SidebarProjectSection` | 140 | 0 |
| `SidebarProjectRow` | 70 | 0 |
| `SidebarSessionRow`, the rows of sessions with tabs | 6 | 3 |
| `TerminalTabGroupSection`, `TerminalTab` | 8 each | 5 each |
| `WorkspaceDetailView` | 2 | 1 |

A tab's own state, such as its CLI's activity or whether its CLI ended, lives on the tab, which is still an `ObservableObject`; views reading tabs through the store follow it through `tabStateRevision`, which every open tab's own change bumps. Selecting a tab sets no tab property to a value it already had, so this adds nothing to a switch. Other windows' notification bells read this window's terminals on screen directly, so a switch no longer bumps the other windows' revision, which redrew their browser and sidebar whenever one of this window's tabs waited for you. The store's two sidebar caches are not observed, as views write them while reading them.

With an accessibility client (`/tmp/perf-switch.sh`, which presses the tabs through accessibility), main took a median of 99 and 96 ms per click's longest stall and 144 and 138 ms of main-thread time; this change, 66 and 67 ms and 112 ms. At rest with the CLIs working, the main thread was busy 2.9% of 20 s on main and 1.9% with this change. The same 13 clicks and shortcuts (tabs, ⌘1–⌘3, ⌘[ and ⌘], ⌘⇧[ and ⌘⇧], ⌃Tab) left the same tab selected after each in both builds.

**Limits:** these runs had 3 tabs, against 5 in item 21; the sidebar's share grows with the projects it lists. What is left of a switch is mostly SwiftUI updating the tab bar, the open tabs list, and the terminal area. A symlink changed while a tab is open no longer changes its project until the tab reopens, as for sessions, which keep the key found when they were listed. A view that read a tab's state through something other than the store's tabs, and was redrawn before only because some other property of the store changed at the same time, would now miss the change; the tests and the checks above found none. Showing a session's conversation and going Back from it was not checked by hand: every listed session had a running tab.

**The sidebar follows the shown tab, 13 December 2026:** both sidebar lists now scroll to the shown tab's row (SBL-53). `SidebarListFollowingShownTab`, a modifier on each list, alone reads the selection for it. Since this item, `OtherProjectsShownSessionReveal` had brought back one run of the sidebar's body per switch by taking the shown session as a value; it now takes a closure, and the count is 0 again (PERF-95).

Measured with a temporary test that wasn't committed: the sidebar alone in a window, 2,000 sessions in 50 projects, 6 tabs, 30 switches, two rounds alternating between the builds. Apple M4 Max, macOS 27, **debug** builds, so compare the rows with each other, not with the release numbers above. Median of the longest main-thread gap per switch, rounds 1 and 2:

| Build | Rows far apart, so each switch scrolls | Row already in sight | Sidebar body runs per switch |
| --- | --- | --- | ---: |
| `main` at fd5e6e30, which never scrolls | 34.5, 36.1 ms | 34.3, 34.3 ms | 1 |
| Following, the shown session still a value | 55.9, 57.9 ms | 35.9, 35.8 ms | 1 |
| Following (this change) | 47.8, 46.7 ms | 28.0, 29.6 ms | 0 |
| Only the sidebar view on screen follows (experiment) | 48.3, 50.6 ms | 26.6, 28.3 ms | 0 |

A switch whose row is in sight got about 6 ms cheaper; one that scrolls costs about 12 ms more, for laying out the rows it arrives at. Leaving the hidden view behind saved nothing, so both follow. Not measured: this version in a release build, or in the whole app. The row frames that now report again as a row comes back (SBF-41) were added after these runs.

### 26. Refreshing hosts on their own

**Evidence:** a host refreshed only when a window opened, from its heading, or after events such as a tab's CLI exiting, so a session started outside the app showed only after a manual refresh. This Mac's refresh reads only the files a CLI wrote to (PERF-20), about 50 ms with 1,400 sessions (PERF-01). An SSH host's refresh had not been timed (item 17). On 13 October 2026 it was timed against the Multipass test VM (`justsessions-test`, Ubuntu 24.04 on the same Mac, about 1 MB of Claude Code history) with `RemoteSessionDiscovery.discoverToolByTool` and `RemoteHostStatusProbe`, four runs into a new mirror: copying all six tools took 1.45 s the first time, then 0.79 to 1.19 s; the status probe took 0.12 to 0.65 s.

**Change:** `HostAutoRefresher` checks every 15 seconds while a workspace window shows on screen (not hidden, minimized, covered, or behind a locked screen), and when the app comes forward. This Mac refreshes a minute after its last refresh started, in every window, through the one shared scan (item 18). An SSH host refreshes 5 minutes after its last copy; after a failure it waits 5 minutes, then twice as long after each failure in a row, up to an hour, and a host that needs **Connect…** is left alone. The oldest window copies the host. After any successful copy, the other windows read it from disk instead of copying the host again.

**Limits:** the VM runs on the same Mac, so the timing has no real network latency and little data. A distant host or one with a large history takes longer per copy; none was timed.

**Several windows refreshing at once (10 November 2026):** Connect, and Connect… logging in or closing, refresh a host in every window at once. Each window's refresh waited for the one before it and then copied the host again, so with two windows the second listed the host a whole copy later. Now a refresh asked for before another window's copy started waits for that copy and lists it, or shows its failure (`LatestRemoteHostCopies`). A refresh asked for after a copy started copies again once it ends, as the host may have changed since.

Measured with two windows' stores sharing one window registry, in a temporary test against real `ssh` that wasn't committed: one warm copy, then Disconnect and Connect five times, counting the status probes to count copies. `main` at `7725423a` and this change ran alternately, twice each, on an Apple M4 Max with macOS 27.0.1:

| Host | Build | Copies per Connect | First window listed | Second window listed |
| --- | --- | --- | --- | --- |
| macOS test VM (`justsessions-test-macos`: macOS 26.6.2 in Tart, almost no history) | `main` | 2 | 516–541 ms | 1,026–1,082 ms |
| | This change | 1 | 514–522 ms | 517–526 ms |
| Linux test VM (`justsessions-test`: about 10 MB of history) | `main` | 2 | 1,631–2,737 ms | 3,082–4,959 ms |
| | This change | 1 | 1,936–2,286 ms | 2,333–2,614 ms |

On the Linux VM the second window lists 0.3 to 0.4 s after the first, reading the copy from disk. One refresh alone of that VM took 1.8 to 2.6 s, against 0.8 to 1.2 s on 13 October with about 1 MB of history; most of its history is now Pi's (7.3 MB) and OpenCode's (2.0 MB). Both VMs run on the same Mac, so there is no real network latency.

### 27. Typing in a Rename dialog

**Evidence:** typing in a session's Rename dialog lagged. The name being typed was `ContentView`'s own state, so every keystroke ran `ContentView`'s body. That builds `ConversationBrowserView` with closures SwiftUI can't compare, so the whole browser and sidebar redrew, as tab switches did before item 25.

An earlier measurement found no redraw: a debug build with **no tabs open and its projects collapsed** ran none of five views' bodies while 20 characters were typed. Under the conditions below the browser and sidebar redrew on every keystroke.

**Measured:** main `a2f75614` against this change, release builds, 4 tabs open, Apple M4 Pro, macOS 26.6.1.
- **Opening the dialog:** each run relaunched the app, then opened Rename from tab 1's right-click menu, using real mouse events and an accessibility press of the menu item. The right-click builds the window's accessibility tree, as it does when you rename (item 22).
- **Typing:** 20 characters, 0.4 s apart, inside a Time Profiler trace (`/tmp/perf-7/rename-typing.sh`, `keycost.py`).
- **Busy time per keystroke:** main-thread time in the typing window, minus the quiet rate after it, divided by 20 keystrokes.

| Build | Longest stall per keystroke: median (max), runs 1 and 2 | Main-thread time per keystroke |
| --- | --- | --- |
| Main a2f75614 | 60 ms (64), 62 ms (67) | 46, 54 ms |
| This change | 14 ms (18), 12 ms (17) | 13, 16 ms |

On main, nearly all of each keystroke was SwiftUI's graph update (41–47 ms), with `ContentView`'s body running on every keystroke. Installed v1.2.9 measured the same as main: 61 and 62 ms.

Counting body runs with a log line at the start of 19 views' bodies, release builds of main `f7b4b410` and this change, 20 characters typed 0.3 s apart (`/tmp/perf-7/rename-bodies.sh`): on main every keystroke ran `ContentView`, `ConversationBrowserView`, and `ConversationSidebarView` once, 67 `SidebarProjectSection` and 42 `SidebarProjectRow` bodies, and 4 each of the tab bar's and open tabs' rows. With this change none of the 19 ran, and the field held all 20 characters.

**Change:** the Rename dialogs of a session and of a project, and what is typed in them, moved into `RenameDialogs`, a modifier of their own, so a keystroke redraws only the dialog.

Moving them showed an older bug: reopening a dialog on the same session or project showed an empty field. SwiftUI fills an alert's field only when its text differs from what the field last showed, which a second open of the same name never does. The field now gets a new identity each time a dialog opens (`openCount`), and shows the name shown now until you type. Checked on the release build, reading the field through accessibility:
- tabs 1, 1, 2, 1, 2 and 2 each opened on their name;
- a rename followed by a reopen opened on the new name;
- projects opened on their name, the same project twice included;
- typing replaced the selected name, as before.

**Limits:** one Mac, 4 tabs and about 35 projects listed; the stall on main grows with the sidebar.

### 28. Dragging a tab or a group along the tab bar

**Evidence:** each move of the pointer during a drag along the bar re-ran far more than moved. The drag was `@State` of the tab's group section, or of the tab bar for a group, so every move re-ran that view and every tab in it. A drag held in another window's bar was `TabDragBetweenWindows.shownDrag`, `@Published` on an object that every window's tab bar, group sections and split sections observed, so every move re-ran every window's bar.

**Change:**
- `TabBarDragDisplay` holds a drag in two observed properties. `placement`, which the tabs, groups and bar read, changes only as the drag starts or ends or the dragged item passes another. `drag` changes with every move, and only each item's `tabBarDragShift` reads it, so a move re-runs only the shifts.
- Each window has its own `TabBarDragDisplays` for tabs dragged in from another window, one display per group, so a move there re-runs only that bar.
- `TabBarDrag` works out the items' leading edges once, not on every read.

**Measured:** Apple M4 Max (10 performance and 4 efficiency cores, 36 GB), macOS 27.0.1, Xcode 27.0 (Swift 6.4). Release builds of main `07e575d9` and this change, three runs each, alternating.

Body runs and time per pointer move, from a temporary probe:
- **Probe:** a log line at the start of the bodies of `WorkspaceTabBar`, `TerminalTabGroupSection`, `TerminalTabGroupLabel`, `TerminalTab`, `TerminalSplitAcrossProjectsSection` and the shift.
- **Windows:** 1,400 × 300 points, each bar holding 3 groups of 6 tabs.
- **Moves:** 59 moves of 3 points, sent through `NSApp.sendEvent`, each followed by every window's layout and drawing.
- **The cross-window drag:** starts in a window of 4 tabs, goes down off its bar, then along the bar of a second window. A third window sits aside, and a fourth opens to carry the tab.
- **Locked screen:** the Mac was locked, so on both builds the probe found the window under the pointer from the app's window order instead of the window server's hit test.

| Drag | Main: bodies per move | Main: median move | This change: bodies per move | This change: median move |
| --- | --- | --- | --- | --- |
| A tab among its group's 6 | 6 tabs, the group's section and label | 0.7, 0.7, 0.7 ms | 6 shifts, 0.2–0.3 tabs | 0.3, 0.3, 0.3 ms |
| A group by its label | 18 tabs, 3 sections and labels, the bar | 2.1, 2.7, 2.9 ms | 3 shifts, 0.3 tabs | 0.9, 0.9, 0.9 ms |
| A tab into another window's bar | 40 tabs, 8 sections and labels, all 4 windows' bars, the window aside's 3 sections included | 3.8, 3.6, 3.6 ms | 7 shifts, 0.2 tabs, nothing in another window | 0.4, 0.4, 0.4 ms |

With this change a tab's body runs only as the dragged item passes another, which is the 0.2–0.3 per move.

`TabBarDragMeasurements`, with the probe taken out: the bar alone in a window out of sight, 1,400 points wide with its 18 tabs narrowed to fit, 3 drags of 120 moves of 3 points per run, each move followed by the window's layout and drawing. Each drag passes other tabs or groups, and the suite fails if one moved nothing.

| Drag | Main: median (p90) per run | This change: median (p90) per run |
| --- | --- | --- |
| A tab among its group's 6 | 0.67 (1.22), 0.67 (1.47), 0.66 (1.49) ms | 0.29 (0.90), 0.29 (0.97), 0.29 (0.78) ms |
| A group by its label | 3.18 (3.98), 2.91 (3.77), 3.48 (4.30) ms | 1.32 (2.73), 1.46 (2.62), 1.66 (2.73) ms |

What is left of a group's move is the layout and drawing of the shifted groups.

**Smoothness:** on main, tabs dragged off the bar slid back into their places just before they left. The window opened to carry them showed with the system's opening animation wherever SwiftUI put it, before it moved under the pointer and before its bar had laid the tabs out. Now the tabs hide where they were drawn, and the window opens out of sight with no animation and shows once its bar has laid them out under the pointer (TAB-65). `TabDraggingBetweenWindowsTests` checks that the new window arrives out of sight with no animation, and gets its animation back. The look on screen was not checked: the Mac was locked.

**Limits:** one Mac. The times include SwiftUI's layout and AppKit's drawing into the window, not the compositor's frame. The cross-window figures used the app's window order, not the window server's hit test, on both builds.

### 29. Typing in an SSH tab

**Question:** typing in an SSH tab lags. How much of the lag is the app's, and how much the network's?

**Evidence:** each keystroke goes from the tab through `ssh` to the host, through its tmux to the CLI, and back. The tab's own share is small (PERF-82: about 1.9 ms p50 keystroke-to-echo on this Mac). Two more waits came from settings, not from the network:

- OpenSSH 9.5 and later send a terminal's keystrokes in batches every 20 ms, with fake keystrokes for a while after typing stops (`ObscureKeystrokeTiming`), so that someone watching the network can't time each key. macOS 27's OpenSSH 10.3 has it on by default.
- tmux before 3.5 waits 500 ms after Esc to see whether a longer key sequence follows (`escape-time`). Ubuntu 24.04 ships tmux 3.4. This Mac's tmux already sets 10 ms; a tab's tmux on a host didn't.

When a tab goes through a Connect… login, its keystrokes are sent by the login's master, so the master's setting decides. With the master at the default, a tab passing `ObscureKeystrokeTiming=no` itself still took 3–10 ms at p50, against about 1 ms with the master's off.

**Change:** tabs and the Connect… master pass `ObscureKeystrokeTiming=no` (SSH-28) where this Mac's `ssh` takes it; an `ssh` older than 9.5 would refuse to connect with it. A tab's tmux sets `escape-time 10` on every attach (SSH-86).

**Measured:** the command a tab runs, written by the app's `RemoteCLICommandBuilder` with `cat` in place of the CLI, run in a pseudo-terminal against the Multipass VM (Ubuntu 24.04, tmux 3.4), from a Mac with OpenSSH 10.3. Each of 30 keystrokes was timed until its echo came back, and each of 8 Esc presses until the pane's `^[` came back. "Main" is the same command with the option and `escape-time` taken out; each run started a fresh tmux server on the VM. Runs alternated main, change, main, change; the load average was 7 to 11.

| Build | Keystroke to echo, p50 / p90 | Esc to echo, p50 | Server's `escape-time` |
| --- | --- | --- | --- |
| Main | 15.0 / 24.7 ms, 20.0 / 77.2 ms | 516, 530 ms | 500 |
| This change | 1.3 / 1.9 ms, 1.7 / 53.9 ms | 46, 48 ms | 10 |

**Limits:** the VM runs on this Mac, so its round trip is under a millisecond; over a real network the round trip comes on top of what remains, and nothing here hides it. Only showing typed keys before the host answers, as mosh does, could; that would need both engines to draw guesses and take them back. The app's GUI tab and a live Connect… login were not timed; the Connect… numbers above are from `ssh` run by hand with the same options. No macOS host was tested.

### 30. Starting a CLI in an SSH tab ran bash's command-not-found handler

**Evidence:** a tab on an SSH host whose login shell finds the CLI asks that shell for a fish function of the CLI's name before starting it (SSH-87, #236). bash has no `functions`, so it looked for a program by that name. Ubuntu's `/etc/bash.bashrc` sets a command-not-found handler for interactive shells, so the handler ran before the CLI did, in every tab's start and reconnect.

**Change:** the tab's command asks `builtin functions`, which asks only the shell. fish and zsh answer as before; bash and dash look for no program. `RemoteCLIInvocationTests` puts a `functions` program on the PATH and checks that it doesn't run.

**Measured:** the test VM (Multipass, Ubuntu 24.04, bash 5.2.21), in one interactive login shell of a user with the CLI on the PATH, as a tab's command starts. The check ran 20 times each way, alternating: with `functions` it took a median of 39.5 ms (38.2–47.1), with `builtin functions` 0.6 ms (0.6–0.8). Both ended with status 0, so the CLI would take the shell's place. The tab's whole command, as the app writes it, then ran in tmux on the VM: with bash and with fish the CLI's parent was the tmux server, and with a fish function of the CLI's name the function ran.

**Limits:** one host, on the same Mac. A host whose bash has no command-not-found handler saved only the PATH lookup. No macOS host was tested; zsh ran on this Mac only, in `RemoteCLIInvocationTests`.

### 31. A Pi session's name was looked for in its last 256 KB on every refresh

**Evidence:** Pi writes a `/name` once, as a `session_info` line. On every refresh the adapter read the last 256 KB of each session file and parsed its lines from the end until it found one. On the reporting Mac, with 338 Pi sessions totalling 1.05 GB, the largest 523 MB, that took 212 ms a refresh and found none of the 4 names, which were 0.5–5.4 MB before the end of their files.

**Change:** `PiSessionNameScan` (DSC-55) looks for the last name anywhere in the file. It byte-searches 1 MiB chunks for `"session_info"`, parses only the lines that hold it, and skips lines longer than 64 KiB without keeping them. Its result is kept per file in a `SessionFileSummaryCache` saved across launches. A file whose size and modification date haven't changed isn't read. A changed one is read on from where the last scan stopped, once the 256 bytes it ended on are still there.

**Measured:** `PiSessionNameScan` compiled with `swiftc -O` beside a stand-in for its parse of name lines, over the reporting Mac's own Pi sessions with a warm page cache, in two processes:

| Operation | Time |
| --- | --- |
| First scan of all 338 files, once per file | 627–783 ms |
| First scan of the largest file, 523 MB | 236–246 ms |
| Every file again with nothing new, reading on from each kept scan | 5 ms |
| Before: the last 256 KB of every file, parsed for a name | 212 ms |

The scan found all 4 names. Apple M4 Pro (12 cores), 24 GB, macOS 26.6.1, Swift 6.4; the machine wasn't isolated, at a load average of 5–6.

**Limits:**
- **The first launch after the update** reads each Pi session in full once, on the discovery worker: 0.6–0.8 s here.
- **The check before reading on** compares the last 256 bytes read, not a hash of every byte as #24 does. A file rewritten in place with the same bytes at that point would keep a stale name. In exchange, sessions mirrored from SSH hosts read on too, although rsync replaces their files at every copy.
- **Not measured in the app:** the numbers come from the standalone scan, not from a refresh.
- **Still read on every refresh:** an unnamed session's first prompt, up to 1 MB from the start of its file.

### 32. The activity sync went through every listed session for every tmux session

**Evidence:** on v1.2.14 with an SSH host of many sessions listed, the window stalled every few seconds; removing the host made it smooth again. A static review found no SSH command on the main actor: every `ssh` and `rsync` runs detached. What does run there, once a second, is `synchronizeCLIActivity`, and its `detachedThisMacTmuxSessions` and `detachedRemoteTmuxSessions` found the listed session of each of the app's tmux sessions, on this Mac and on every host, with `conversations.first(where:)`: a pass over every listed session, copying each `Conversation`, for every tmux session, every second. A release build with Sparkle's updater off, a thread timing a main-queue round trip every 50 ms, and timing logs in those functions ran against the test VM with 3,000 generated Claude Code sessions in 50 projects (3,365 listed with this Mac's 365), 42 of them left running in `justsessions-claude-*` tmux sessions with no tab, 14 more on this Mac, while a script on the VM appended a line to 30 random session files a second. Each sync's work before its await took 3.3–3.8 ms with this Mac's 14 tmux sessions alone, and 29–32 ms, every second, once the host's refresh had listed its 40; `sample` put nearly all of the main thread's non-idle time in those two functions, copying and comparing `Conversation` values. The same run showed each refresh listing the host 7 times, from the mirror and then from each of the 6 tools' copies, and a tool whose copy found nothing new still cost 5–24 ms on the main actor: a sort of all 3,365 (2–12 ms), a deep comparison, a dictionary of every session to sync the tabs' titles, and a save of the open tabs. Each refresh also published unchanged tmux names and login state.

**Change:** `listedSession(inTmuxSessionNamed:on:)` looks the session up in `ConversationIndex` by `Conversation.id(provider:sessionID:host:)`, so a sync costs the tmux sessions, not their product with the list. `applyRemoteHostConversations(_:of:host:)` compares a tool's copy with the tool's listed sessions in one pass and, when they are the same, leaves the list alone; the last tool's step still gives up a tab waiting for a session that is gone (SSH-61). `synchronizeTerminalTitles` goes through the index instead of building a dictionary of every session. `setTmuxSessionNames` and `noteLoginState` publish only a change (PERF-05).

**Measured:** the same probe build and VM scenario before and after, and the two measurement suites in release builds of the base commit `4f72ede2` and of `ec3f820d`. Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4; the VM is Ubuntu 24.04.5 with tmux 3.4 in Multipass on the same Mac. The machine wasn't isolated.

| Operation | Before | After |
| --- | --- | --- |
| A sync's main-actor work in the app, 3,365 listed, 56 in tmux with no tab, once a second | 29–32 ms | 0.5 ms |
| `CLIActivitySyncMeasurements`, median main-thread CPU a sync, 3,365 listed, 58 in tmux | 4.5 ms | 0.1 ms |
| `CLIActivitySyncMeasurements`, median main-thread CPU a sync, 10,365 listed, 100 in tmux | 20.3 ms | 0.1 ms |
| An unchanged tool's step in the app, 3,365 listed | 5.0–23.7 ms | 0.8–4.9 ms |
| `RemoteToolStepMeasurements`, median unchanged step, 3,000 sessions | 6.4 ms | 0.9 ms |
| `RemoteToolStepMeasurements`, median unchanged step, 10,000 sessions | 21.6 ms | 3.1 ms |
| `replaceConversations` per refresh of the host | 7 | 2: the mirror, and the one tool whose copy changed |
| Main-queue gaps over 30 ms in 4 minutes | 2 | 2 |

The two gaps, 36–44 ms, came with the launch and with the opening of the new session's tab in both runs.

**Limits:**
- **No gap over 30 ms came from either pattern at this size:** 30 ms a second is a steady 3% of the main thread in pieces just under the watchdog's threshold. The cost grows with the tmux sessions times the listed sessions, and the report came from a host with more of both; it wasn't reproduced there.
- **A changed tool's step still sorts and compares the whole list:** 18–19 ms with 3,365 listed, once per refresh while the VM kept writing.
- **Not changed, off the main thread:** the refresh read the 3,000 mirrored session files for about 170 s on one core (`ClaudeAdapter.discover`, 28 ms a file) because rsync replaces each file the VM wrote to, and a replaced file's summary is read again. The host stays "refreshing" meanwhile, and the copy every 10 seconds for a new tab waiting to link ([budgets, Method](../requirements/performance/budgets.md#method)) is skipped until it ends.
- **The live run showed the host's tmux sessions only in its last minute:** a host's tmux session names arrive with its status call at the end of its refresh.
- **The suites run one case at a time:** Swift Testing ran the sync suite's two cases together on the main actor, and each case's syncs ran while the other's awaited its reader's task, so both cases first reported the same 25 ms a sync whatever their size. They are `.serialized` now, and the sync suite reports the main thread's CPU time per sync beside the wall clock.

### 33. The sidebar looked up an SSH host's project paths on this Mac's disk

**Evidence:** a profile on another Mac, with 221 projects listed on an SSH host under `/home`, timed tab switches with an Accessibility ping and no profiler attached: 4 of 8 switches blocked the main thread for 2,360–3,175 ms in each of 3 runs, the others 55–90 ms. In a 10 ms sample taken during the freezes, 926 of 1,227 busy main-thread samples were in `ProjectParentLabels.init` → `URL(fileURLWithPath:)` → `lstat`, and the main thread's CPU covered about 20% of the freeze: it waited on the kernel. Without `isDirectory:`, `URL(fileURLWithPath:)` asks the disk whether the path is a folder, and on a Mac `/home` is an automount (`auto_home` in `/etc/auto_master`): an `lstat` there took 88–146 ms on that Mac and 15–30 ms on this one, against microseconds for a folder on this Mac, and nothing caches the answer. `ProjectParentLabels(projectsOnOneHost:)` runs in the sidebar's body on every render and looked up each project whose name another project on its host shares. `ProjectDisplayNames.folderName(forProjectPath:)`, which views call for project, group, and tab names, handed project keys to `URL(fileURLWithPath:)` too; an SSH key such as `ssh://host/home/me/app` is a relative path there, so each call also read the current folder. Each host heading sorted every archived project by display name to show their count.

**Change:** `parentLabel(forFolderPath:)` and `folderName(forProjectPath:)` use `NSString`'s path methods, which work on the text alone. Their answers match the old ones for paths and keys a CLI records, a trailing `/`, `/`, and non-ASCII folders; a path ending in `..` is the only difference found. A host heading counts its archived projects with `archivedProjectCount(on:)`, without sorting, and the archived projects sheet sorts once a render, looking each display name up once.

**Measured:** `SidebarInteractionMeasurements`' `oneSmallStoreChangeOnAnSSHHost`, the store-change scenario with its sessions on an SSH host, in 50 `/home` folders whose names come in pairs, so every project row shows its parent folders. Release builds (`swift test -c release`) of `8489bd84` and of the same tree with the two path functions and the heading's count as on `993db1b8`. Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4. The machine wasn't isolated.

| Operation, 300 / 2,000 sessions | Before | After |
| --- | --- | --- |
| A store change's turn, projects collapsed | 487 / 410 ms | 4.7 / 6.0 ms |
| The same, every project expanded by a search | 502 / 498 ms | 7.3 / 23.0 ms |
| The scenario's total, median of 3 | 2,419 / 2,329 ms | 53 / 78 ms |
| Longest main-thread gap (20 ms heartbeat) | 1,424 / 1,413 ms | 40 / 38 ms |
| This Mac's store change, projects collapsed | 5.7 / 6.1 ms | 5.9 / 6.3 ms |

**Limits:**
- **Not run on the Mac that was profiled, or against a live host:** the suite lists the host's sessions through the store. That Mac's automount answered 3–5 times slower than this one's.
- **The labels are still worked out in the sidebar's body:** each render groups a host's projects by name, which the numbers above include.
- **Not changed:** the same profile found `TerminalSurfaceCoordinator.tick` → `ghostty_surface_draw` waiting for the GPU (`waitUntilCompleted`) on the main thread, about 1.4 s of small stutters after switching to a Ghostty tab with streaming output.

### 34. Bookmark letters beside messages

**Evidence:** a bookmark's letter is drawn beside its message in the reader, which is the hot path items 4 and 8 took apart. A per-entry AppKit view, a new input to `TranscriptEntriesStack`, or a new read in `TranscriptSearchContext` would bring back the costs those items removed (PERF-60 to PERF-63).

**Change:** the letters are one Equatable `@Entry`, `transcriptBookmarkLetters`, set beside `transcriptSearchContext`. `TranscriptBookmarkMarker` is a SwiftUI overlay, attached only to your messages and the CLI's replies, that reads only that value and draws nothing for a message with no letter. There is no representable, and bookmarks are not an input of `TranscriptEntriesStack`, `TranscriptEntryView`, or `TranscriptSearchContext`, so the stack's `==` is unchanged. The overlay doesn't change the entry's size, so the layout measures as before. A bookmark change re-runs `TranscriptScrollView.body` once and redraws the markers. Scrolling reads no bookmarks: after a jump, each scroll update looks up the jumped-to row's frame until it leaves the viewport (`forgetSeekTargetOutOfView()`), and checks one optional otherwise. The commands measure the viewport only when run (`visibleEntryIDs(minimumVisibleHeight:)`).

**Measured:** `TranscriptInteractionMeasurements`, release build, `main` and the branch run alternately, three runs each, medians, with 0 and 26 bookmarks on the branch (`readingWithTwentySixBookmarks`):

```sh
for run in 1 2 3; do JUSTSESSIONS_PERF=1 swift test -c release --filter TranscriptInteractionMeasurements; done
```

Compared: `86869dc4` (`main`) and this change on it, built from separate checkouts. Apple M4 Pro (12 cores), 24 GB, macOS 26.6.1, Swift 6.4. The machine wasn't isolated.

| Entries and accessibility | Scroll p50, `main` / 0 / 26 bookmarks | 200 hit tests, `main` / 0 / 26 bookmarks |
| --- | --- | --- |
| 240, off | 7.8 / 8.2 / 8.7 ms | 329 / 327 / 334 ms |
| 240, on | 8.3 / 7.9 / 8.7 ms | 333 / 323 / 333 ms |
| 640, off | 26.9 / 25.8 / 27.0 ms | 979 / 879 / 881 ms |
| 640, on | 27.3 / 26.2 / 26.9 ms | 939 / 854 / 903 ms |

Load average: 9.8 at the first run, just after the builds, falling to 3.0 by the last.

**Result:** without bookmarks the reader scrolls and hit-tests as `main` does, within run-to-run noise (`main` alone ranged 7.5–8.1 ms at 240 entries). 26 letters at 240 entries add about 0.5–0.9 ms to the median step in every run, and about 1.1–1.4 ms at p95 (10.5 against 9.1 ms with accessibility off, 9.9 against 8.8 on), well inside a frame; at 640 entries the difference is within noise. The window's AppKit view count is the same with and without bookmarks (1,726 at 240 entries, 4,526 at 640). The 26 bookmarks are the first 26 messages, on screen as scrolling starts, about one message in five: a denser case than a session's few bookmarks.

**Rerun with the conversation map, 21 October 2026 ([item 35](#35-the-conversation-map-beside-cli-tabs)):** the same suite on the same Mac, one test at a time (`--no-parallel`), three runs a tree. Every number was lower on both trees (`main`'s scroll p50 at 240 entries 4.5–4.8 ms against 7.5–8.1 ms above), and the comparison held: without bookmarks the median step and hit tests overlap `main`, and 26 letters at 240 entries add 0.4–0.5 ms to the median step (5.2 against 4.7 ms off, 5.4 against 5.0 on). Two differences fall outside the runs' overlap. `main`'s window holds 1,724 AppKit views at 240 entries and 4,524 at 640, 2 fewer than this change's at both sizes, so not one per entry; the run above, before the map existed, already counted 1,726 and 4,526 but didn't count `main`'s, and which 2 views they are wasn't traced. At 240 entries with accessibility on, the p95 step without bookmarks was 6.2, 10.0, and 6.1 ms against `main`'s 5.5, 5.3, and 5.7.

**Rerun after the snippet change, 21 October 2026 ([item 35](#35-the-conversation-map-beside-cli-tabs)):** `MessageBookmarkNavigation.snippet(of:)`, which makes the text a bookmark is saved with and matched on, now takes its words in one pass that stops at 80 characters. It returns the same text as before (`MessageBookmarkSnippetPropertyTests`), and scrolling doesn't call it. The suite ran once on `main` and twice on the branch after the change, one test at a time. Median step at 240 entries off and on, then 640 off and on: `main` 3.6, 3.8, 14.4, 13.9 ms; the branch 3.8, 3.4, 14.8, 14.8 and 3.6, 3.2, 14.5, 14.6 ms. 200 hit tests: `main` 320, 320, 855, 828 ms; the branch 326, 326, 886, 853 and 309, 308, 810, 839 ms. The hit tests fall on both sides of `main`'s in three of the four cases. At 640 entries the median step was 0.1 to 0.9 ms above `main`'s single run, as in the rerun above, where three runs a tree overlapped. Scrolling doesn't run the changed code, but one `main` run can't rule out a small difference. View counts are as in the rerun above.

**Rerun with labels and tags, 23 October 2026 (RDR-51):** a letter whose bookmark has a label or tags takes the pointer, for the reader's one hover card, which reads the pointer in its own body; every other letter stays inert, as before. `readingWithTwentySixBookmarks` gained a labelled case: the same 26 bookmarks, each with a label and two tags. The suite ran on `main` (`c0e5069b`, from a separate checkout with a test-only change, `f9db690f`) and the branch, alternately, three runs each, one test at a time (`--no-parallel`), load average 2.8–3.7.

- **This Mac switched between a fast and a slow state between and within runs**: at 240 entries the median step was about 5 ms in one and about 8 ms in the other, on both trees. Steps are compared within a state.
- **Median step at 240 entries**, slow state, accessibility off then on: `main` 7.6–7.8 and 8.0 ms without bookmarks, 8.4–8.8 and 8.7–8.9 ms with 26 letters; the branch 7.6–7.7 and 8.1 ms without, 8.9 and 8.9 ms with 26 letters, 8.4 and 9.0 ms with 26 labelled. Fast state: `main` 4.8 and 4.7 ms without, 5.3 and 5.2 ms with letters; the branch 4.7 and 4.7–5.2 ms without, 5.1–5.3 and 5.1–5.4 ms with letters, 5.1 and 5.3 ms labelled. Labelled letters step as plain ones do, within 0.5 ms either way; against no bookmarks they add 0.1–1.0 ms, where plain letters add 0.5–1.2 ms on `main`.
- **200 hit tests at 240 entries**, off then on: 26 letters 326–338 and 323–349 ms, 26 labelled letters 347–356 and 343–369 ms, against `main`'s 326–330 and 330–336 ms with letters: about 10 to 40 ms more, from the letters taking the pointer. At 640 entries the difference is within the runs' spread (887–906 and 894–938 ms labelled, against 857–886 and 871–916 ms on `main`).
- **AppKit views** are `main`'s, 1,726 at 240 entries and 4,526 at 640, with or without bookmarks. A first build counted 2 more: the bookmark editor's click-outside watcher, an `NSViewRepresentable` with an event monitor, was on every reader and tab. It is now added only while a sheet shows.
- **Which part costs the hit tests**, two runs per variant at 240 entries with 26 labelled letters: letters inert to the pointer 331–340 ms per 200 hit tests; hit-testable with no hover 345–360 ms; with `onHover` 344–348 ms; with `onContinuousHover`, as shipped, 352–368 ms. The median step differed by at most 0.4 ms between the variants. The card needs the pointer's place, which `onHover` doesn't give.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --no-parallel --filter TranscriptInteractionMeasurements
```

**Rerun with the mark of the message being read, 23 October 2026 (RDR-48):** each scroll update now finds the message ⌘D would bookmark, the first of your messages or the CLI's replies with 16 points below the reading toolbar, and marks it in the gutter. `readingWithTheBookmarkCommandsOn` measures the reader as the app runs it, with a store and a paging model, which turn the bookmark commands and the mark on; the other cases have no paging model. `main` (`7835b6c0`, with this suite file copied in) and the branch ran alternately, three runs each, one test at a time, load average 2.6–3.7.

- **A SwiftUI overlay was too slow.** Drawn by a SwiftUI view on the entries that read an observable target, the mark put the median step's median 1.8–2.1 ms above `main`'s at 240 entries and 4.6–5.3 ms at 640, growing with the entries. Two runs per variant on the branch found why: finding the target without showing it measured as doing nothing (240 entries: 9.2–10.3 against 8.8–11.0 ms; 640: 31.2–32.0 against 28.9–32.3 ms), and showing it cost it all (11.1–11.5 and 33.8–37.6 ms).
- **So the mark is AppKit's.** `TranscriptBookmarkTarget` isn't observable; the reader hands it the target, and it moves one `NSView` the size of the message in a gutter view of its own, whose `updateNSView` runs only when the theme or the bookmarks change.
- **Median step with the commands on**, accessibility off then on: at 240 entries `main` 5.0–5.2 and 5.2–5.4 ms, the branch 5.0–5.2 and 5.0–5.4 ms; at 640, `main` 17.1–17.9 and 16.9–18.7 ms, the branch 16.9–17.8 and 17.1–17.6 ms. p95 overlaps everywhere; at 640 entries with accessibility off the branch's three runs sat at the top of `main`'s range (19.3–19.5 against 18.3–19.3 ms). 200 hit tests overlap in every case. Without the commands both trees match.
- **AppKit views:** 3 more with the commands on (1,734 against 1,731 at 240 entries, 4,534 against 4,531 at 640): SwiftUI's host for the gutter view, the gutter view, and the mark.
- **Letters moved into the gutter.** A rendering of the reader showed each letter over its message's first characters: the leading alignment guide `TranscriptBookmarkMarker` set from its trailing edge didn't move it. It now takes an offset. Nothing about its cost changed.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --no-parallel --filter 'TranscriptInteractionMeasurements/(reading\(entryCount:\)|readingWithTheBookmarkCommandsOn)'
```

**Limits:**
- **Absolute numbers are this Mac's:** they sit above PERF-60's, which an M4 Max measured; the comparison is between the columns.
- **Not measured:** a bookmark jump's scroll updates, which look up one row's frame until it leaves the viewport; the harness doesn't jump.

**Labels above their messages, 24 October 2026:** a labelled bookmark's label now shows above its message (RDR-51): on the speaker's line where the message starts a turn, else on a line of its own. `TranscriptBookmarkLabel`, inside each of your messages and the CLI's replies, alone reads the bookmarks there, so `TranscriptEntryView`'s body still never does, and it takes no hit tests (PERF-73). The whole `TranscriptInteractionMeasurements` suite ran three times on `main` (`91b63fe3`) and the branch, alternating, in release builds, one test at a time, on an Apple M4 Pro, macOS 26.6.1, load average 2.5 to 3.0, not isolated. Ranges of the three runs' medians:

| Reader | Accessibility | Scroll step, `main` | Scroll step, branch | 200 hit tests, `main` | 200 hit tests, branch |
| --- | --- | --- | --- | --- | --- |
| 240 entries, no bookmarks | off | 7.9–8.2 ms | 8.2–8.3 ms | 333–336 ms | 331–334 ms |
| 240 entries, no bookmarks | on | 8.2–8.3 ms | 8.0–8.4 ms | 322–324 ms | 332–333 ms |
| 640 entries, no bookmarks | off | 26.0–26.5 ms | 26.1–26.8 ms | 866–876 ms | 860–902 ms |
| 640 entries, no bookmarks | on | 26.1–26.8 ms | 26.3–27.0 ms | 854–883 ms | 869–882 ms |
| 240 entries, 26 letters | off | 8.3–8.6 ms | 8.5–8.9 ms | 327–336 ms | 330–332 ms |
| 240 entries, 26 letters | on | 8.9–9.2 ms | 9.1–9.2 ms | 326–334 ms | 326–334 ms |
| 240 entries, 26 labelled | off | 8.6–8.8 ms | 9.1–9.2 ms | 343–352 ms | 359–363 ms |
| 240 entries, 26 labelled | on | 9.1–9.2 ms | 9.2–9.4 ms | 345–353 ms | 351–361 ms |
| 640 entries, 26 labelled | off | 26.9–27.3 ms | 27.1–27.8 ms | 880–922 ms | 888–919 ms |
| 640 entries, 26 labelled | on | 26.6–27.7 ms | 27.4–27.7 ms | 874–904 ms | 913–923 ms |

Without labels the branch overlaps `main`, except 200 hit tests at 240 entries with accessibility on: 8 to 11 ms above it this round, and overlapping it in the round before, whose code for a reader without labels was the same. With 26 labels on screen, the median step is up to 0.6 ms longer and 200 hit tests up to about 50 ms longer, the cost of drawing and passing over their text. The window holds as many AppKit views as `main`'s. Two earlier rounds on the branch led to this one. The first wrapped each entry's content in another stack and added 0.3 to 0.9 ms to the median step even with no bookmarks; the label line now sits in the entry's own stack. The second let the labels take hit tests, which then cost 10 to 45 ms more than in `main`'s labelled runs.

**The pointer chooses the message being read, 25 October 2026:** with the pointer over a reader, the message at its height is the one ⌘D bookmarks and the mark sits beside (RDR-48). One `NSTrackingArea` on the reader's scroll view hands each move to `TranscriptScrollPositionController.pointerMoved(to:)`, which sends `readingUpdates`, the path a scroll update takes; `entryIDAtPointer()` finds the row by binary search, and the mark still moves only when its message changes. The mark now answers hit tests for clicks in its slot, never for the pointer's moves. `TranscriptInteractionMeasurements/readingWithTheBookmarkCommandsOn` ran three times on `main` (`b68e534f`) and the branch, alternating, in release builds, with a new `measurePointerMoves`: 200 moves down the middle of the transcript, each handed over as the tracking area hands it, then laid out and drawn. Apple M4 Pro, macOS 26.6.1, load average 3.5 to 7.2, not isolated.

| Reader, bookmark commands on | Accessibility | Scroll step, `main` | Scroll step, branch | 200 hit tests, `main` | 200 hit tests, branch | 200 pointer moves, branch |
| --- | --- | --- | --- | --- | --- | --- |
| 240 entries | off | 7.7–8.3 ms | 8.0–8.1 ms | 329–336 ms | 329–332 ms | 18.1–19.4 ms |
| 240 entries | on | 7.9–8.3 ms | 8.0–8.4 ms | 326–332 ms | 326–335 ms | 16.4–17.8 ms |
| 640 entries | off | 26.1–27.0 ms | 25.8–27.5 ms | 871–953 ms | 855–949 ms | 49.5–55.4 ms |
| 640 entries | on | 26.0–27.9 ms | 25.3–27.7 ms | 858–946 ms | 879–943 ms | 45.1–49.4 ms |

Scroll steps and hit tests fall within `main`'s spread, and the window holds the same 1,734 and 4,534 AppKit views. A pointer move costs about 0.1 ms at 240 entries and 0.25 ms at 640, with the layout and drawing of its turn; `main` has no such path to compare.

### 35. The conversation map beside CLI tabs

**Evidence:** View → Show Conversation Map (TAB-09, TAB-10) puts a column beside every CLI tab, reads an outline of each tab's session from its file, and draws it next to the terminal: the hot paths of PERF-80 to PERF-84 and item 25. A read on the main thread, a terminal view that takes the map as an input, or a map that keeps working while its tab or window is out of sight would bring back the costs those items removed.

**Change:** as PERF-89 states. The map is never an input of `EmbeddedTerminalView` or `TerminalInsetView`, and its column's width depends only on the menu item and the interface size, so drawing it doesn't redraw or resize a terminal. `ConversationOutlineReader`, an actor, reads the outline at utility priority with the reader's decoder, without preparing Markdown or decoding images. The tab's `ConversationOutlineModel` keeps it in memory only and never publishes it through `ConversationStore`. As the file grows, the reader extends the outline from its last block's record (PERF-69); a Pi branch left, a truncated file, or a rewritten one is read in full. Only a map on screen works: on this Mac it `stat`s its file, and a SQLite database's `-wal`, once a second, and an SSH copy every 5 seconds. After a change it reads at most every 2 seconds, or four times as long as its last finished read of the session shown took, up to 30 seconds; a read cancelled by hiding the map, or left behind by a relink, doesn't delay the next. A read that finds nothing new publishes nothing. A hidden tab's column draws only its background, and a map in a minimized, hidden, or covered window checks and reads nothing. One Canvas draws the map, one bar per row or per pixel row, and it reads no tab selection.

**Second pass, after the first round missed three limits:** a stage profile, a temporary test in a release build on the same Mac, timed each part of a read. It split the 95 MiB Pi file's 1.98 s cold read into 580 ms of shared reading (the line index, the branch scan, and decoding every page with the outline's limits and no Markdown) and 1.39 s of building the outline. Snippets took 1.31 s of that: 860 ms parsing each reply's first 400 characters as Markdown, and about 380 ms splitting words. The OpenCode session's 417 ms was 228 ms of reading and 190 ms of building, 180 ms of it snippets. Three changes followed, each held to the old output by a randomized test against the old code:
- **Snippet words in one pass:** `MessageBookmarkNavigation.collapsedHead(of:)`, which the reader's bookmarks share, takes each segment's words until they reach 80 characters, byte by byte while the text is ASCII and by `Character` otherwise, instead of splitting the first 320 characters, joining them, and cutting. Saved bookmarks are matched on this text, so it must not change. `MessageBookmarkSnippetPropertyTests` compares 5,000 random inputs and edge cases, such as CR LF, a combining mark just past the cut, Unicode spaces, and emoji sequences, with the old split. On the Pi file's replies it went from about 420 to 75 ms.
- **No parse for a plain head:** `ConversationOutlineBuilder.isMarkdownInert(_:)` scans the head's bytes. A head with no character Markdown acts on, no line that starts like a block (including the `:` of a table delimiter row, which needs no pipes), no control byte but LF, no U+FEFF, and no space Markdown would strip beside a non-ASCII byte gives the same words unparsed, so it skips the parse; when the 320-character cut ended its words, it's parsed anyway. `ConversationOutlineSnippetTests` compares 3,000 random heads with the parsed snippet. An adversarial review fuzzed about 1.2 million heads against Foundation's parse and found only the delimiter row, now rejected. The parse was skipped for every reply of the Pi file (22,682) and the OpenCode session (5,000), and for none of the 27 MiB Codex log's 704.
- **Pi's branch scan in chunks:** `TranscriptPiPageIndex.records` reads lines in chunks of up to 1 MiB, a longer line on its own, instead of a seek and read for each. It still throws for a line over the record limit and for a file cut short since it was indexed; a chunk stops before a line over the limit, so the two errors come in the same order as a line at a time. The reader's preview, message search, and ⌘D share it (PERF-67). `TranscriptPiPageIndexTests` compares chunk sizes from 1 byte to 1 MiB with a line-at-a-time scan on random Pi trees.

**Measured:** `ConversationOutlineMeasurements` (new), `TerminalFairnessMeasurements` with a new scenario that shows two maps beside PERF-82's tabs, each following a Codex file of 200 messages that grows by a 1 KB record every 100 ms, and the terminal and reader suites rerun against `main`. Release builds, `main` and the branch run alternately, three runs each, one test at a time, after a build without `JUSTSESSIONS_PERF` and with the bundled tmux exported as `JUSTSESSIONS_TEST_TMUX_RUNTIME`:

```sh
for run in 1 2 3; do JUSTSESSIONS_PERF=1 swift test -c release --skip-build --no-parallel --filter 'ConversationOutlineMeasurements|TerminalFairnessMeasurements|TerminalVisibilityMeasurements|TerminalWindowVisibilityMeasurements|TerminalEngineMeasurements|TranscriptInteractionMeasurements'; done
swift test -c release --skip-build --filter 'aHiddenTabDoesNoOutlineWork|followingPublishesNothingThroughTheStore'
```

`main` ran the same suites without `ConversationOutlineMeasurements`. The same three runs a tree without `--no-parallel` aren't used: Swift Testing then runs the suites at the same time in one process (`.serialized` orders only a suite's own tests), and those runs showed main-thread gaps of 0.6 to 5.2 s, 589 to 606 ms in the map-off typing scenario alone, so they can't support any limit under about 1 s.

Compared: `86869dc4` (`main`) and this change on it, built from separate checkouts. Apple M4 Pro (12 cores), 24 GB, macOS 26.6.1, Swift 6.4, tmux 3.7c, under `caffeinate -d -i -u`. The machine wasn't isolated: the load average was 2.1 to 3.0 before each run. One branch run was slower throughout the reader suite (scroll p50 7.8 against 4.7 ms in the other two); the medians keep it.

The second round ran after the second pass, on the same Mac, the same day, the same way: `ConversationOutlineMeasurements` and `TerminalFairnessMeasurements` three times on the branch, and `TerminalEngineMeasurements` five times a tree, alternating with `main`. The load average was 2.5 to 3.6 before each run. Steam used about one core throughout both rounds.

Outline reads, first round → second round, each the median of three runs of 5 reads; `hasChanged()` is the mean of 10,000 calls:

| Operation | 27 MiB Codex | 100 MiB Codex | 95 MiB Pi | OpenCode, 10,000 messages | Plan's limit |
| --- | --- | --- | --- | --- | --- |
| Cold `update()` | 295 → 286 ms | 135 → 133 ms | 1,908 → 627 ms | 399 → 243 ms | 300 ms / 170 ms / 1.6 s / 350 ms |
| One-record append | 0.2 → 0.2 ms | 0.2 → 0.2 ms | 119 → 71 ms | 1.4 → 1.3 ms | 40 ms / none / 1.5 s / 15 ms |
| Replaced by a copy with one more record | 10.9 → 10.1 ms | 38.4 → 35.3 ms | 153.4 → 106.1 ms | not measured | 150 ms |
| `hasChanged()` | 2.0 → 1.9 µs | 2.0 → 1.9 µs | 2.0 → 1.9 µs | 3.2 → 3.1 µs | 50 µs |
| `latestMessage()` (⌘D), warm | 4.5 → 4.6 ms | 1.0 → 0.9 ms | 0.7 → 0.7 ms | 1.7 → 1.6 ms | 20 ms |
| `latestMessage()` (⌘D), cold | 13.4 → 13.1 ms | 34.4 → 33.0 ms | 147.9 → 102.1 ms | 1.7 → 1.7 ms | 150 ms |
| Blocks / messages, both rounds | 1,583 / 880 | 211 / 211 | 45,364 / 34,023 | 15,000 / 10,000 | |
| Outline bytes a block / a message, both rounds | 206 / 370 | 189 / 189 | 202 / 270 | 210 / 315 | 3 MB per 10,000 blocks |

The second round's three runs: cold 286.3, 291.1, 280.2 ms (27 MiB Codex), 627.0, 628.4, 620.5 ms (Pi), and 246.3, 241.4, 242.5 ms (OpenCode); the Pi file replaced by a copy 105.1, 109.5, 106.1 ms; Pi's cold ⌘D 102.7, 102.1, 101.8 ms.

Drawing `ConversationMapCanvas` with `ImageRenderer`, 10,000 blocks and 26 bookmarks in 70 × 800 pt at 2×, p50 of 20 renders: 0.8 ms in both rounds (0.9, 0.8, 0.8 in the second; limit 4 ms).

**Labels and scrolling, 24 October 2026:** the column grew to 110 points, a labelled bookmark's chip shows its label, and a conversation too long for a point a line scrolls, the Canvas drawing only the rows in view (TAB-10, PERF-89). `ConversationOutlineMeasurements` ran the drawing above at 110 × 800 on `main` (`91b63fe3`) and on the branch, plus a new scroll scenario on the branch alone: 40 steps of 120 points from the top at the minimum pitch, each timing the layout at the new offset, the chips with their kept labels, and the render, with 26 labelled bookmarks. Release builds, three runs a tree alternating, one test at a time; the same Mac as above, macOS 26.6.1, not isolated, load average 5.3 to 6.8.

| Measurement | `main` | Branch |
| --- | --- | --- |
| Drawing, 10,000 blocks squeezed, letters, render p50 | 0.9, 0.9, 0.9 ms | 0.6, 0.6, 0.7 ms |
| Scroll step with 26 labels, p50 / p95 | not on `main` | 0.7 / 0.8, 0.6 / 0.8, 0.6 / 0.7 ms |
| Its render alone, p50 | not on `main` | 0.6, 0.6, 0.6 ms |

Both stay under the drawing's 4 ms limit. These time the Canvas, not SwiftUI's update of the map's view around it on each step, which no measurement covers.

Typing beside one visible and five hidden tabs each printing 25,000 lines a second (PERF-82), the same run without and with the two maps, second round:

| Run | Keystroke-to-echo p50, off / on | p95, off / on | Longest main-thread gap, off / on | Reads, each map | Process CPU, off / on |
| --- | --- | --- | --- | --- | --- |
| 1 | 1.9 / 1.9 ms | 6.6 / 5.7 ms | 33.4 / 25.2 ms | 3, 3 | 104 / 107% |
| 2 | 2.0 / 1.8 ms | 4.2 / 4.4 ms | 26.4 / 24.4 ms | 3, 3 | 107 / 108% |
| 3 | 1.8 / 1.9 ms | 4.7 / 4.2 ms | 25.0 / 25.4 ms | 3, 3 | 105 / 107% |

The first round's three runs gave p50 1.9 / 1.9, 1.8 / 2.0, and 1.9 / 2.0 ms, and longest gaps 26.1 / 28.6, 25.9 / 26.9, and 29.0 / 26.8 ms. Every keystroke echoed, 60 of 60, in every scenario of both rounds.

Against `main`, medians; the engine rows are the second round's, five runs a tree, and the rest the first round's, three runs a tree:

| Measurement | `main` | Branch | Runs |
| --- | --- | --- | --- |
| PERF-82's scenario without maps: echo p50 / p95, longest gap | 2.0 / 5.6 ms, 25.8 ms | 1.9 / 6.3 ms, 26.1 ms | overlap |
| Hidden streaming, coalesced, N=5 / N=10, CPU of one core | 16.1 / 19.1% | 17.2 / 18.1% | overlap |
| Window in sight / covered / minimized, CPU of one core | 41.4 / 40.8 / 5.6% | 40.9 / 40.4 / 5.5% | overlap |
| Ghostty bulk 20 MB: CPU / main-thread CPU | 345.2 / 61.3% | 345.8 / 61.3% | overlap |
| Ghostty bulk 20 MB: frames drawn, seconds | 50, 0.26 s | 52, 0.25 s | overlap |
| Every repaint row (1, 5, and 10 tabs, three engines), SwiftTerm and Metal bulk | | | overlap |
| Reader scroll p50, 240 / 640 entries, accessibility off | 4.6 / 16.9 ms | 4.7 / 17.4 ms | overlap |
| Reader scroll p50, 240 / 640 entries, accessibility on | 4.7 / 16.8 ms | 5.0 / 17.8 ms | overlap |
| Reader scroll p95, 240 entries, accessibility on | 5.5 ms | 6.2 ms | branch higher |
| Reader, 200 hit tests, 240 / 640 entries, accessibility off | 322 / 871 ms | 316 / 845 ms | overlap |
| AppKit views in the reader's window, 240 / 640 entries | 1,724 / 4,524 | 1,726 / 4,526 | branch higher |

Without maps, some typing rows also fall outside the runs' overlap. Higher on the branch: in the quiet tab alone, echo p95 11.4 against `main`'s 10.6 ms and draw p50 54.3 against 53.9 ms; beside five hidden flooders, echo p50 38.0 against 33.7 ms and draw p50 112.7 against 108.7 ms; beside one visible and five hidden flooding as fast as they can, the longest gap 49.0 against 47.9 ms; at 5,000 lines a second, the longest gap 42.1 against 39.4 ms. Lower on the branch: the worst draw beside one visible and five hidden, 145.4 against 151.5 ms, and draw p95 at 5,000 lines a second, 70.0 against 72.3 ms. The flooders parsed more lines on the branch in two scenarios.

Ghostty bulk output, 20 MB, CPU of one core: in the first round the branch took 351.8% against `main`'s 341.1% (355.5, 348.4, 351.8 against 341.1, 338.9, 342.9), outside the runs' overlap. Five runs a tree in the second round didn't reproduce it: 339.1, 347.7, 341.9, 353.3, 345.8% on the branch against 338.8, 346.7, 342.3, 347.9, 345.2% on `main`. Over all 15 repetitions a tree, the medians were 343.6 and 345.8% (Mann-Whitney p = 0.85), and each tree's repetitions ranged over 24 to 26 points, more than the first round's gap of 10.7. Main-thread CPU, the longest gap (24.6 against 23.9 ms), frames, and seconds overlap too. `TerminalEngineMeasurements` drives `GhosttyTabTerminalView` directly and never creates a `TerminalSession`, a `TerminalWorkspaceView`, or any part of the map, and the change touches no Ghostty or engine source file. What moved the first round wasn't found.

Shared code, after the second pass: item 34's reader suite reran (see its note), and `OpenCodeTranscriptPagingMeasurements` ran twice a tree at 10,000 messages. `main` and the branch: the latest page 2.2, 2.3 and 2.1, 2.3 ms; 5 earlier pages 13.4, 14.0 and 13.2, 13.6 ms; a page in the middle 2.2, 2.5 and 2.2, 2.3 ms; the whole session for message search 306.7, 313.3 and 310.2, 321.8 ms. The change touches no OpenCode code.

**Result:** after the second pass, every limit of the plan that was measured is met in all three runs. Cold reads took 286 ms (27 MiB Codex), 133 ms (100 MiB), 627 ms (Pi), and 243 ms (OpenCode), against 300 ms, 170 ms, 1.6 s, and 350 ms. The Pi file replaced by a copy took 106 ms against 150 ms, and Pi's cold ⌘D 102 ms against 150 ms. Block and message counts and bytes a block didn't change on any of the four files. The map leaves typing where PERF-82 put it: with two maps following growing sessions, echo p50 was within 0.2 ms of the same run without them in all six runs (+0.0, -0.2, +0.1 ms in the second round; +0.0, +0.2, +0.1 in the first, where run 2 sits on the limit at the log's 0.1 ms resolution). p95 stayed inside the map-off range, and the longest gap moved by -8.2, -2.0, and +0.4 ms (+2.5, +1.0, and -2.2 in the first round). Each map read 3 times in every run. `aHiddenTabDoesNoOutlineWork` (0 reads, 0 checks) and `followingPublishesNothingThroughTheStore` pass. Hidden tabs and minimized windows cost what they cost on `main` (first round). Ghostty bulk output matches `main` in five runs a tree: the first round's 3% was noise.

After the review fixes (a line-start `:` now forces the parse; a Pi chunk stops before an over-limit line), three more runs at load 2.4–4.0 gave cold reads of 294 ms (304.1, 294.3, 293.7) for the 27 MiB Codex log, 134 ms (100 MiB), 636 ms (Pi), and 251 ms (OpenCode); the Pi file replaced by a copy took 110 ms. Each is within 3–4% of the second round. The Codex log's first run, over its 300 ms limit, came at the highest load; the fixes don't touch its path, since every one of its replies was already parsed.

The first round, before the second pass, missed three limits in all three runs: the Pi cold read, 1.91 s (1.88, 1.93, 1.91) against 1.6 s; the OpenCode cold read, 399 ms (390, 399, 403) against 350 ms; and the Pi file replaced by a copy, 153.4 ms (152.2, 153.4, 154.4) against 150 ms. The 27 MiB Codex cold read took 301.5 ms in one run, and Pi's cold `latestMessage()` 150.0 ms in one. The reader's window holds 2 more AppKit views than `main`'s, the same 2 at both sizes; item 34's run, before the map, counted the same 1,726 and 4,526. Not measured: item 25's tab switch with 3 CLI tabs holding 10,000-block outlines, the toggle burst with 10 CLI tabs, and a covered window or one on another Space.

**Limits:**
- **The Pi and OpenCode limits are met for plain-prose replies:** both generated files' replies are prose with no Markdown, so no reply head is parsed. Any head with Markdown is. Foundation's parse took about 38 µs a head on the Pi file's prose and 100 to 150 µs on the Codex log's Markdown. A 95 MiB Pi session whose 22,682 replies all needed it would take an estimated 1.5 s with prose heads and 2.9 to 4.0 s with heads like Codex's, against 1.6 s; not measured. Getting under the limit then would need snippets made only when shown, or a Markdown stripper of the outline's own. The first needs each reply's text again: kept in memory, past the plan's 3 MB per 10,000 blocks, or read again on hover. The second makes the map's snippet differ from the bookmark's.
- **The 27 MiB Codex cold read has the thinnest margin:** 286 ms against 300 ms (280 to 291 in three runs), 9 ms faster than the first round. All 704 of its replies are parsed, about 104 ms of the read in the stage profile.
- **The shared reader was within every limit:** in the stage profile, before the second pass, reading every page with the outline's limits and no Markdown took 580 ms of the Pi file's 1.6 s and 228 ms of the OpenCode session's 350 ms. No limit was out of reach because of the reader; the misses were the outline's own snippets. The 27 MiB Codex log's read wasn't split into stages.
- **Pi scans its branch again on every change:** a one-record append took 71 ms against Codex's 0.2 ms. A growing Pi session's map then reads every 2 seconds, about 4% of a utility thread's time, and waits 2.5 s after its 0.63 s first read (four times as long); derived from the numbers above, not measured in the app.
- **OpenCode's database is shared:** a write to any session changes the database's `-wal`, so every OpenCode map on screen reads again. With 10,000 messages, a read after one new record took 1.3 ms and a change check 3.1 µs, and a read that finds nothing new publishes nothing. Several maps while other sessions write weren't measured.
- **Clicks on a huge session are approximate:** squeezed to the column's height, a map of 10,000 messages draws one bar a pixel row, so a click opens a message within a few of the one aimed at; the hover card names what a click opens. Not measured.
- **The typing scenario's maps follow small files:** each read a 200-message Codex file 3 times. Typing beside a map's 0.63 s Pi read wasn't measured; reads run off the main thread at utility priority.
- **Not measured:** item 25's tab switch, which needs the app-level click method; the toggle burst, a manual Time Profiler check; a covered window or another Space, since macOS reports no occlusion to tests; OpenCode replaced by a copy, which the suite reads only for files; and `TerminalEngineMeasurements.memory()`. `aHiddenTabDoesNoOutlineWork` and `followingPublishesNothingThroughTheStore` assert their zeros and print no number. The chunked branch scan speeds the Pi preview and Pi message search too, but neither has a suite; ⌘D's cold read, which reads the last page as the preview does without Markdown, is the only number, and no real large Pi session was read. The second round ran the typing suite on the branch only and didn't rerun the hidden-tab or window suites; outside the map scenario, the second pass touches none of their code.
- **Run several suites with `--no-parallel`:** without it they disturb each other, as above. In those runs the map-on echo p50 was about 8 ms above map-off in all three (10.6, 9.4, 10.0 against 2.0 ms); whether the map or the suite running beside it caused that wasn't isolated.
- **Absolute numbers are this Mac's:** the reader's sit below item 34's on the same Mac (see its rerun note); the comparison is between the columns.

### 36. November audit fixes for many tabs and sessions

The [November audit](performance-and-bug-audit-2026-11-07.md) found three repeatable main-thread costs and correctness defects in cache identity, transcript reuse, and work that outlived a window or host connection. Fixes were developed from `cd63e90b` (v1.3.1); the fix pull request's Local verification section records the final tested commit SHA and logs. Measurements below are from 8 November 2026 on an Apple M4 Pro with 24 GiB RAM, macOS 26.7.2, Swift 6.4.2, Xcode 27.2 build 27B52, release configuration. They are local synthetic measurements, not a profile of the user's reported interaction stall.

Appended session names now read and parse on a utility-priority actor, then apply results only if the tab still has the same live session and source. Recovery order is a linear projection of tabs and splits; it preserves the previous ordering without repeatedly rebuilding the split model. Equal per-window search inputs skip constructing and sorting the shared corpus, while failed reads have a separate bounded retry schedule.

The shared search, tab recovery, and file-backed reader fixes also apply to Claude and Codex; background name reading supports Claude, Codex, and Pi, while the name-read timings below use Pi fixtures only.

`TerminalScalingMeasurements` compares the old and new production paths on identical generated fixtures, seven rounds per size, alternating which name-reading path runs first. Name measurements isolate reading/extraction: they exclude store snapshots and applying actual title changes to the sidebar. Recovery measurements compare each projected result with the legacy mutation result.

| Operation | Previous path, median | New path, median |
| --- | --- | --- |
| Recovery, 50 tabs / 25 cross-project splits | 1.0 ms | Below 0.05 ms |
| Recovery, 100 tabs / 50 splits | 5.8 ms | Below 0.05 ms |
| Recovery, 250 tabs / 125 splits | 70.1 ms | 0.1 ms |
| Appended names, 20 Pi files / 264,080 new bytes each, main-thread CPU | 15.11 ms | 0.018 ms |
| Appended names, 50 Pi files, main-thread CPU | 37.84 ms | 0.047 ms |
| Appended names, 100 Pi files, main-thread CPU | 78.16 ms | 0.097 ms |
| Appended names, 100 Pi files, longest main-thread gap | 78.2 ms | 22.3 ms |

`SharedWorkspaceReadMeasurements.unchangedSearchInputs` uses distinct equal arrays of full `Conversation` values, after initial indexing completes. One hundred repetitions compare the old union/sort bookkeeping with the new update path on the same fixtures. At 1,000 sessions CPU p50/p95 was 2.3/2.4 ms before and below 0.05/below 0.05 ms after; at 10,000 it was 21.2/22.9 ms before and 0.1/0.1 ms after. The old-path seam omits the empty removed-host filter and measures bookkeeping only. The audit's earlier reduced-model timing is not a comparable before measurement for these full fixtures.

**Correctness costs.** Changed JSONL files validate every byte of the retained prefix with a checksum (SHA-256 at first, a CRC-32 since 10 November; see below) before extending record offsets or an outline. Initial indexing hashes its existing read chunks; unchanged metadata still avoids source reads. Replacements with an equal prefix can retain offsets. This replaces sampled-edge validation, which missed edits in the middle. A changed full search read reuses the index's digest instead of hashing a second time. Hashing does add CPU and source reads to append checks; the historical 0.2 ms Codex map append figure in item 35 is superseded.

**CRC-32 instead of SHA-256 (10 November 2026).** Checking an append hashed the whole retained prefix, so it cost about 0.35 ms per MiB of log, where v1.3.1's sampled edges cost about 0.02 ms at any size. SHA-256 ran at about 3.45 GB/s and zlib's CRC-32 at about 47.5 GB/s on 512 MiB in memory. The prefix guards against a CLI, editor, or mirror copy rewriting earlier bytes, not against bytes chosen to fool it, so `CRC32Checksum` now validates it for `TranscriptFileIndex` and `CodexSessionTextResumer`. A CRC-32 catches every change confined to 32 consecutive bits and misses about one in four billion others. A search resume state saved with a SHA-256 digest has another length, so that session's text is read in full once after the update. On this Mac, 4 of 651 Claude logs and 5 of 25 Codex logs were over 100 MiB; the largest Codex log was 469 MiB.

Measured on an Apple M4 Max with 36 GiB RAM, macOS 27.0.1, Swift 6.4 (`swiftlang-6.4.0.34.1`), Xcode 27.0 (27A266a), release builds of `main` (`1c595e84`) and the branch, two passes alternating, warm page cache. Medians from the two passes, `main` → branch:

| Operation | 27 MiB Codex | 100 MiB Codex | 95 MiB Pi | 500 MiB Codex |
| --- | --- | --- | --- | --- |
| Index append check (temporary probe, nine appends) | 8.3 ms (25 MiB) → 1.3 ms | 34.5–34.8 → 6.2 ms | Not measured | 173.1–173.5 → 32.3–32.5 ms |
| Map one-record append | 9.2–10.3 → 1.6 ms | 34.7–39.3 → 6.3–6.4 ms | 98.4–100.5 → 70.8–72.4 ms | Not in the suite |
| Map cold outline | 281.3–287.1 → 277.2–277.6 ms | 153.4–163.7 → 127.5–129.1 ms | 597.3–621.8 → 575.4–580.6 ms | Not in the suite |
| ⌘D's newest message, cold | 19.0–20.0 → 11.5–11.6 ms | 59.2–61.5 → 30.8 ms | 118.6–121.5 → 92.4 ms | Not in the suite |
| Search, steady one-record append, resumed | 30.6–33.3 → 22.3–22.8 ms | 39.4–39.8 → 10.2 ms | Not in the suite | 180.1–180.2 → 38.0–40.2 ms |
| Search, ten appends, resumed | 312.0–315.0 → 223.1–229.9 ms | 398.6–404.8 → 104.6–107.5 ms | Not in the suite | 1,807.0–1,812.5 → 384.8–385.7 ms |

The 27 MiB search column is `IncrementalMessageSearchMeasurements`' realistic log. Where the suites record CPU time, it matched wall time within 1%. The append check still reads the whole prefix, at about 0.065 ms per MiB, so it stays linear in the log's size. Full search reads fell with it, such as 151.3–157.2 → 122.6–124.9 ms for a steady append read in full at 100 MiB, since they hash the same bytes. Not measured: a file evicted from the page cache, where each check also reads the prefix from the SSD, and the app's CPU while a map follows a live session. OpenCode's outline still hashes its visible SQL columns with SHA-256; its append took 40.8–45.3 ms on `main` and 41.5–41.7 ms on the branch.

OpenCode validates the visible columns of its retained outline prefix with one ordered SQL cursor. Prefix validation, tail decoding, and the next proof share one SQLite read transaction, so an earlier edit cannot leave old blocks attached to a new tail. This skips repeated JSON/Markdown decoding for unchanged prefix records but still visits their projected columns. Antigravity changes rebuild the map. The final OpenCode append is 44.5 ms at 10,000 messages, versus 232.2 ms for the initial correctness-only full rebuild. This intentionally supersedes item 35's 15 ms append target: checking earlier mutable rows costs more than trusting the final anchor, but prevents stale outlines. The check remains off the main thread and subject to the existing map polling limits. Ordinary page reads remain 2.3 ms for the latest page and 13.2 ms for that page plus five earlier pages at 10,000 messages (`OpenCodeTranscriptPagingMeasurements`).

Final `ConversationOutlineMeasurements` medians (five reads per operation; change checks average 10,000 calls):

| Operation | 27 MiB Codex | 100 MiB Codex | 95 MiB Pi | OpenCode, 10,000 messages |
| --- | --- | --- | --- | --- |
| Cold outline | 297.7 ms | 169.3 ms | 666.0 ms | 280.8 ms |
| One-record append | 10.8 ms | 39.8 ms | 107.2 ms | 44.5 ms |
| Atomic replacement with unchanged prefix plus append | 12.1 ms | 42.2 ms | 109.2 ms | Not exercised |
| Change check | 2.2 µs | 2.1 µs | 2.0 µs | 3.1 µs |
| Latest message, cold / warm | 22.0 / 3.9 ms | 67.0 / 1.0 ms | 125.8 / 0.7 ms | 1.7 / 1.6 ms |

The replacement scenario models rsync copying an unchanged prefix plus a new record. It does not time an earlier-content rewrite, which incurs a failed proof followed by a rebuild. Those rewrites have deterministic correctness regressions, but no map timing in this suite.

`IncrementalMessageSearchMeasurements` passed for 10, 100, and 500 MiB synthetic Codex logs and the realistic 27 MiB log. In that fixture the resumable path took 34.1 ms for a steady append versus 290.6 ms for full extraction, and 343.9 versus 2,929.7 ms for ten appends. These compare the existing issue-56 algorithms in the changed build, not pre-audit against post-audit app versions. Amendment rebuilds were 309.0 versus 296.5 ms; prefer wall/CPU evidence here because the source-byte counter does not include a failed resume proof before the fallback read. Unchanged cache hits read no source bytes.

Kiro metadata's prefix shortcut now requires every used metadata key to be present (an explicit null counts). Otherwise full parsing preserves fields that follow `session_state`. A standalone release-optimized comparison of the actual old/new readers, eleven cached-file reads per case, measured 0.018 / 0.018 ms for a 10 MiB file with complete prefix metadata, but 0.053 / 14.683 ms when optional metadata was absent. At 1 MiB the latter was 0.029 / 1.902 ms. This is an explicit correctness tradeoff, not a metadata-speed improvement.

**Interaction checks.** `TerminalFairnessMeasurements` passed. With one visible and five hidden tabs each producing 25,000 lines/s, quiet-tab echo p50 was 1.9 ms both without maps and with two growing-session maps; longest main-thread gaps were 27.0 and 25.2 ms. At unbounded output the same six flooders still caused 43.1 ms echo p50 and 141.9 ms draw p95. This work does not resolve every saturation workload. `CLIActivitySyncMeasurements` remained 0.1 ms CPU p50/p90 at 10,365 listed sessions and 100 tmux sessions; `RemoteToolStepMeasurements` recorded 2.9 ms median / 3.2 ms longest unchanged step at 10,000 sessions. Four shared discovery consumers still used one adapter scan and three subprocess probes instead of four scans and twelve probes.

**Reproduction and coverage.** The first release run passed 12 tests in seven suites with:

```sh
env JUSTSESSIONS_PERF=1 swift test -c release --no-parallel --filter 'TerminalScalingMeasurements|TerminalFairnessMeasurements|ConversationOutlineMeasurements|IncrementalMessageSearchMeasurements|SharedWorkspaceReadMeasurements|CLIActivitySyncMeasurements|RemoteToolStepMeasurements'
```

A source manifest identified that run's snapshot before the OpenCode refinement. The Kiro comparison used a separate disposable harness, with the method and results described above; it is not a repository measurement suite. The final rerun passed seven tests in three suites with:

```sh
env JUSTSESSIONS_PERF=1 swift test -c release --no-parallel --filter 'ConversationOutlineMeasurements|SharedWorkspaceReadMeasurements|OpenCodeTranscriptPagingMeasurements'
```

Production source stayed unchanged after the final performance run; three test fixture files were corrected for the full parallel suite. Source manifests recorded both performance snapshots and the final integration-check state. Final `make verify` passed: 2,932 Swift tests in 620 suites, 151 Gherkin/XCTest cases, website/Worker tests and build, localization, release packaging, bundled tmux, and the eight-second launch check. The launch-check process uses an empty SSH host list to avoid migrating developer caches. Run `make verify` from the repository root to repeat those checks. The fix pull request's Local verification section records the final tested commit SHA, source snapshots, and logs. See the audit for live Linux SSH fixture evidence, migration behavior, and untested macOS SSH/manual interaction scenarios.

### 37. Coloring code in the Files panel

**Evidence:** the Files panel showed every text file in one color, as an `NSTextView` string: 0.4 ms on the main thread for 1 MB, the most it reads (FIL-22). Coloring code (FIL-21) adds finding its tokens and an attribute for each, up to 158,598 for 1 MB of HTML.

**Change:** as PERF-91 states. `ProjectFilePreviewLoader` finds the file's language and its tokens with swift-syntax-tint inside `ProjectFileBackgroundWork`, where it already decodes the text, and returns them with it as `ProjectFilePreviewContent.code`. On the main thread `ProjectFileTextPreview` builds the colored text with `ProjectFileCodeAttributedText`, one attribute a token, and sets it into its text storage only when the text, tokens, font, or colors changed. A file in no known language takes the same path without tokens, in the same 0.4 ms as before.

**Measured:** `ProjectFileCodeMeasurements` (new), a release build, three runs of medians of five, on 1 MB of each of three repeated snippets: Swift with comments, strings, and attributes; JSON; and HTML with a script and a style. Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4, with swift-syntax-tint 0.2.0. The machine wasn't isolated: the load average was 20.7 for the first run and 3.1 for the other two. With 0.1.1, measured in another session at a load average of 4.5 to 4.7, the loader took 10.4, 12.3, and 18.0 ms and the colored text 17.0, 34.6, and 40.2 ms, so the two versions weren't compared side by side.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --filter ProjectFileCodeMeasurements
```

Medians of the three runs:

| 1 MB of | Tokens | Loader, background | Main thread, colored | Of which setting it | Main thread, uncolored |
| --- | --- | --- | --- | --- | --- |
| Swift | 66,906 | 11.4 ms | 17.4 ms | 6.5 ms | 0.4–0.5 ms |
| JSON | 143,481 | 13.2 ms | 35.5 ms | 13.5 ms | 0.4 ms |
| HTML | 158,598 | 19.4 ms | 40.6 ms | 14.8 ms | 0.4–0.5 ms |

The loader takes 0.1 ms for the same text in no known language. A token takes 24 bytes, so 1 MB of HTML keeps 3.6 MiB of tokens while it shows. Building the colored text is 62 to 64 percent of the main thread's part; building it off the main thread would leave the 7–15 ms of setting it, at the cost of building it again there whenever the theme or text size changes. Not done: most source files are far below 1 MB, and the cost scales with the tokens.

### 38. Coloring code in the diff

**Evidence:** the Changes tab's diff (FIL-42) showed code in one color. Coloring it adds finding the tokens of both sides of every hunk and an attribute for each token: 61,057 for 1 MB of a Swift diff.

**Change:** as PERF-92 states. `ProjectChangesReader` calls `ProjectFileDiff.withSyntaxTokens(forFileAt:)` inside `ProjectFileBackgroundWork`, where it already parses `git diff`. On the main thread `ProjectFileDiffAttributedText` adds one attribute a token, and `ProjectFileDiffTextView` builds the text again only when the diff, font, or colors changed.

**Measured:** `ProjectFileDiffMeasurements` (new), a release build, three runs of medians of five, on 1 MB of a diff of a Swift snippet repeated: 25,706 lines, a third each removed, added, and unchanged, with a hunk header every 30 lines. Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4, swift-syntax-tint 0.2.0. The machine wasn't isolated: the load average was 11 to 12.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --filter ProjectFileDiffMeasurements
```

| 1 MB Swift diff | Tokens | Tokens, background | Main thread, colored | Of which setting it | Main thread, uncolored |
| --- | --- | --- | --- | --- | --- |
| 25,706 lines | 61,057 | 20.8–21.3 ms | 43.9–45.6 ms | 7.4–7.7 ms | 26.8–26.9 ms |

The uncolored column is the path a diff in no known language takes now; the path before this change wasn't measured. Building the colored text is about 83 percent of the main thread's part. As for item 37, building it off the main thread isn't done: the cost scales with the tokens, and 1 MB is the most of a diff the panel shows.

### 39. Line numbers beside the text and the diff

**Evidence:** the Files panel's text (FIL-21) and the Changes tab's diff (FIL-42) showed no line numbers. Numbering them adds finding where each line starts, and for the diff each line's numbers in the old and new file, read from its hunk's header, whenever the text, font, or colors change.

**Change:** as PERF-91 and PERF-92 state. `LineNumberRulerView`, a ruler on each text view's scroll view, draws only the rows on screen and finds each row's line by binary search over the line starts that `TextLineStarts` finds in one pass. `ProjectFileDiffHunkStart` reads a hunk header's first lines by hand: with a Swift `Regex`, the 857 headers of the measured diff took 30.9 ms on the main thread, and by hand 0.1 ms.

**Measured:** `ProjectFileCodeMeasurements` and `ProjectFileDiffMeasurements`, a release build, three runs of medians of five, on their 1 MB fixtures. Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4. The machine wasn't isolated: the load average was 5.0 to 6.6.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --filter 'ProjectFileCodeMeasurements|ProjectFileDiffMeasurements'
```

| 1 MB of | Line numbers, main thread | Colored text, main thread, same runs |
| --- | --- | --- |
| Swift | 0.3 ms | 17.9–18.7 ms |
| JSON | 0.3–0.4 ms | 42.0–45.2 ms |
| HTML | 0.3 ms | 42.8–45.2 ms |
| Swift diff, 25,706 lines | 1.0 ms | 44.2–45.0 ms |

Drawing the gutter as it scrolls wasn't measured: it draws only the rows on screen.

### 40. Other projects

**Question:** a host listing more than 30 projects now splits them into the ones used in JustSessions and **Other projects** (SBL-51). The sidebar decides each project's use on every redraw that builds its host sections: a set of the projects of pinned and bookmarked sessions, found by id, a set of the projects of this window's tabs, and for each project a few set lookups. A search or a status filter skips it, and so does a sidebar with 30 projects or fewer. Does that slow the sidebar?

**Measured:** `SidebarInteractionMeasurements`, release build, Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4. Its fixture has 50 projects, so every redraw without a search runs the split; the branch's fixture marks all 50 used so both trees list the same rows. The branch and its base, `b913ae8f`, ran the populate, filter, selection, and store-change scenarios alternately, twice each, after one warm-up run each; every figure is a median of three. The load average was 5 to 6 during the measured runs.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --filter 'SidebarInteractionMeasurements/(populate|filterToggles|selection|oneSmallStoreChange\()'
```

| Turn, 2,000 sessions | Base, two runs | Other projects, two runs |
| --- | --- | --- |
| Listing the sessions (replace and first render) | 43.8, 33.8 ms | 34.1, 36.6 ms |
| Recency filter, All to Recent | 39.4, 32.5 ms | 32.6, 32.4 ms |
| Shift-click the last row | 49.5, 58.2 ms | 52.1, 48.2 ms |
| A store change, projects collapsed | 9.6, 6.9 ms | 7.2, 6.9 ms |
| A store change, every project expanded by a search | 14.1, 18.9 ms | 9.7, 16.2 ms |

**Conclusion:** no measurable change; each tree's two runs differ by more than the trees do. A sidebar with thousands of projects, which the split is for, wasn't measured: the rows under a collapsed **Other projects** aren't built, and the split itself is two passes over a host's projects.

### 41. OpenCode 2 pages

**Question (issue #407):** OpenCode 2 keeps sessions in `session_message` and `session_part` (DSC-61). Its pages are read as item 13's are: the index reads the shown messages' ids in `seq` order, and a page reads the data of its own messages and their parts by id. OpenCode 2's indexes on `session_message` hold `(session_id, seq)` and `(session_id, type, seq)` but not the id, and without statistics SQLite picks `(session_id, seq)`, so the index reads each message's table row for its type and id. Does that keep pages near PERF-68?

**Measured:** `OpenCodeTranscriptPagingMeasurements`, release build, Apple M4 Max, macOS 27.0.1, Swift 6.4, median of five each, two runs. `pagingALongOpenCode2Session` builds the same session as the 1.x case in OpenCode 2's tables, plus the `idle` message OpenCode 2 writes after each turn.

```sh
JUSTSESSIONS_PERF=1 swift test -c release --filter OpenCodeTranscriptPagingMeasurements
```

| Measure, 10,000 messages | OpenCode 1.x, two runs | OpenCode 2, two runs |
| --- | --- | --- |
| Latest page | 2.9, 2.4 ms | 5.1, 5.1 ms |
| Latest page, then five earlier ones | 17.6, 14.5 ms | 28.7, 30.9 ms |
| A page in the middle | 6.1, 3.1 ms | 4.9, 10.8 ms |
| Whole session read for message search | 336.6, 333.7 ms | 264.4, 269.6 ms |

At 1,000 messages both read the latest page in 1.7–1.9 ms and five more in 11–12 ms.

**Conclusion:** at 10,000 messages an OpenCode 2 page costs about 2.5 ms more than a 1.x page, and message search reads the session faster. The index's query plan is the known difference: it reads a table row for each message, where 1.x's `(session_id, time_created, id)` index covers the query; the extra time wasn't profiled further. No change: the app opens OpenCode's database read-only, so it can't add an index that holds the id.

### 42. The Files panel's folder watching

**Evidence:** showing and hiding the Files panel felt slower than the sidebar (user report, 4 December 2026). A release probe build, its own bundle ID, a session's conversation in view, toggled each 10 times through accessibility, 1.5 s apart, with a thread timing how long the main queue took to answer a ping every millisecond. The first run, before any change:

| Toggle | Longest block, median | Blocked in all, median | Longest block |
| --- | --- | --- | --- |
| Show Files | 423 ms | 762 ms | 1,503 ms |
| Hide Files | 591 ms | 724 ms | 2,621 ms |
| Show the sidebar | 108 ms | 189 ms | 116 ms |
| Hide the sidebar | 87 ms | 152 ms | 90 ms |

`sample` while toggling the panel six times: of 5,632 main-thread samples, 1,626 waited on fseventsd to tear down a stopped stream (`f2d_unregister_rpc`), on the main queue because the streams delivered there, and 194 waited in `FSEventStreamStart`. Each shown panel starts a stream for its folders and one for its changes, and one more for an open file on this Mac, and hiding it stops them. fseventsd was at 97% CPU; outside the app, starting a stream took 11–165 ms and tearing one down 200–360 ms, while `FSEventsGetCurrentEventId` took 0.1 ms.

**Change:** as PERF-94 states. `FolderEventStream` creates the stream on the main thread from the current event ID, then starts, stops, and receives it on its own serial queue, and hands each batch of events to the main queue. Starting from that ID rather than from when the queue gets to it delivers a change made in between: `FolderChangeWatcherTests` writes a file right after creating the watcher and gets its folder. The replay ends with an event that names the watched folder and carries `kFSEventStreamEventFlagHistoryDone`, which `FolderEventStream.batch` drops, so showing the panel doesn't list the project's top folder and read its changes a second time.

**Measured:** the same probe, before and after, alternating, on an Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4. The machine wasn't isolated: the load average was 7 to 18, and fseventsd stayed near 97% CPU, so how long it takes varied between runs.

| Toggle | Before, second run: longest block, median, and in all | After: longest block, median, and in all |
| --- | --- | --- |
| Show Files | 97 ms, 191 ms | 96 ms, 183 ms |
| Hide Files | 172 ms, 269 ms; once 551 ms | 60 ms, 98 ms; at most 148 ms |
| Show the sidebar | 92 ms, 189 ms | 90 ms, 163 ms |
| Hide the sidebar | 64 ms, 121 ms | 95 ms, 179 ms |

Both runs blocked about 460 ms on their ninth toggle, the same moment after launch, in both builds. `sample` of the change while toggling six times: no main-thread samples in starting or stopping a stream, 581 on the stream queue, and 32 in reading the current event ID.

**Conclusion:** hiding the panel no longer waits on fseventsd, and neither does showing it, apart from reading the event ID; both now block about as long as the sidebar's toggle. Showing the panel still builds its views, which the sidebar keeps while hidden; that wasn't changed.

### 43. Dragging the Files panel's edge beside an open file

**Evidence:** dragging the Files panel's edge was less smooth than the sidebar's (user report, 14 December 2026). Both edges use the same handle and layout. The difference was in what the panel showed. Each move wrapped every block of an open Markdown file again, in sight or not, and each block's text view was measured again. Code, text, and diffs are one `NSTextView`, whose layout runs from the first character to the last one in sight, so a move cost more the further down the file was scrolled. Opening a Markdown file, or returning to its tab, built every block too: 4.8 s for 400 sections.

**Change:** as PERF-96 states.

- Markdown: `MarkdownNearbyBlocks` follows the enclosing `NSScrollView` and gives each block an estimated height until it comes within a viewport of the view; only then is it built. While the edge moves, only the blocks in sight take the new width, and the others near them follow 120 ms after the last move. Blocks sit in groups, so one that isn't near costs no view. After each pass the block at the top goes back to where it was, so a block above it that takes its real height doesn't move the text. Selecting all and copying read the parsed blocks, not the views, so they still take the whole file.
- Text, code, and diffs: `TextScrollPlaceKeeper` lets the layout manager skip the text above the view (`allowsNonContiguousLayout`) and sets the text's width itself, so it can go back to the line being read right after. 120 ms after the last change it lays out the rest from the start, 16,000 characters at a time, 4 to 8 ms each, so at rest every height is real. Leaving the rest unlaid didn't work: `NSTextView` laid out the insertion point's line later, and the text in sight moved by a line or two.

The place being read changes only when the reader scrolls, and both go back to it at each new width. `NSTextView` alone kept the point offset, so dragging moved wrapped text away from the line being read.

**Measured:** Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4, release builds, load average 5 to 12. Main-thread time for one pointer move on the Files panel's edge, 120 moves, in one run of `main` at b8d6557f between two of this change:

| Open in the panel | Before, median / p90 | After, median / p90 | Returning to the file's tab, before → after |
| --- | ---: | ---: | ---: |
| File list, 300 files | 4.0 / 5.3 ms | 3.5 / 5.2, 4.2 / 5.3 ms | – |
| Markdown, 20 sections, 9 KB | 16.2 / 22.2 ms | 4.9 / 6.8, 4.7 / 8.0 ms | 125 → 46, 47 ms |
| Markdown, 100 sections, 46 KB | 79.1 / 92.1 ms | 4.5 / 6.4, 4.6 / 7.8 ms | 594 → 44, 40 ms |
| Markdown, 400 sections, 183 KB | 346 / 392 ms | 5.4 / 9.5, 5.2 / 9.1 ms | 4,810 → 47, 48 ms |
| Swift, 4,000 lines, 382 KB, at the top | 2.6 / 4.0 ms | 3.5 / 4.2, 3.2 / 5.4 ms | 26 → 32, 35 ms |
| The same, scrolled through 75% | 131 / 150 ms | 11.2 / 14.5, 7.8 / 11.7 ms | 34 → 41, 42 ms |

Returning to the Swift file went to its top before, and goes to the line being read now.

On 15 December 2026 the text view stopped growing past its last line (FIL-09). Three runs each of `main` at 49934d3d and of that change, alternating, load average 5 to 12, showed no difference: the Swift file scrolled through 75% took 9.5 to 11.4 ms a move before and 10.0 to 10.6 ms after, medians of 120 moves.

The same drag in the app, with real pointer events in a copy with its own bundle ID, 240 moves 8 ms apart, two runs each. Frames are ScreenCaptureKit frames of the window whose pixels changed; its frame count alone doesn't say, as it kept counting about 111 a second while 1.6.2 was frozen:

| Open in the panel | Build | Files panel's edge | Sidebar's edge |
| --- | --- | ---: | ---: |
| Markdown, 60 sections | 1.6.2 | 7.3, 7.3 a second | 24.3, 24.0 a second |
| | This change | 47.0, 48.5 a second | 48.5, 47.9 a second |
| Swift, 4,000 lines, near line 3,000 | 1.6.2 | 10.3, 10.3 a second | 58.3, 58.5 a second |
| | This change | 57.5, 56.4 a second | 58.3, 58.7 a second |

With the 400-section file open, 1.6.2 was still busy 40 seconds after a drag.

Each tab now has its own Files panel (FIL-09), so the browser must not read which one shows. Body runs per click between three tabs whose panels differ, in a debug build: `ConversationBrowserView`, `ConversationSidebarView`, `SidebarProjectSection`, and `SidebarProjectRow` 0; `FilesPanel`, `FilesPanelOfShownTab`, and `WorkspaceDetailView` 1; `TerminalTab` 5 to 7.

**Limits:** Markdown's scroller length is an estimate until the blocks near the view have been built, so its thumb can move a little on a first pass through a long file; text's and code's is one until the rest is laid out, some 60 steps for 1 MB. A single table or code block longer than the view is laid out whole. The conversation reader still lays out its transcript whole (DNR-32).

### 44. Compressed Codex sessions

**Evidence:** Codex 0.178 compresses a session it hasn't used for a week, and its bytes can't be read from the middle. The reader, the map, and search all go back and forth in a session's file, and the list looks for its model from the end.

**Change:** as PERF-97 states.

- **List:** `CodexRolloutStream` decompresses from the start and stops once it has the title. The model is the last one named, so it takes the whole file; the files are read side by side, and `SessionFileSummaryCache` keeps what was found until a file changes.
- **Reader, map, and, until item 50, search:** `DecompressedRolloutCopy` writes the decompressed bytes to a temporary file with no name, 1 MiB at a time, and `CodexRolloutLogOpener` keeps it for the next page. It goes when its reader does, or with the app, even after a crash.
- **Forks and reverted sessions:** the earlier files never change, so they are opened once for each reader, and decompressed only as far as the fork.

**Measured:** Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4, release builds, load average 5 to 12. `CompressedCodexSessionMeasurements`, 20 sessions of 53 MiB, 19 MiB compressed; medians of five, the two listings once:

| | Plain | Compressed |
| --- | ---: | ---: |
| First listing of 20 | 91.3 ms | 143.3 ms |
| Listing them again | 2.7 ms | 3.6 ms |
| Opening the preview | 27.9 ms | 77.0 ms |
| Another page | 10.2 ms | 9.2 ms |
| Reading the map | 405.2 ms | 428.7 ms |
| Reading the search text | 363.9 ms | 426.0 ms |

One contributor's Codex home, 1,206 sessions, most of them compressed: the first listing took 5.0 s, once, and later ones 0.10 s. Its largest sessions, by compressed size:

| Compressed | Opening the preview | Reading the search text |
| ---: | ---: | ---: |
| 805 MiB | 2.5 s | 5.2 s |
| 113 MiB | 0.39 s | 0.89 s |
| 8 MiB | 28 ms | 61 ms |

Plain sessions, three runs each of `main` at 84bb7e37 and of this change, alternating, with `ConversationOutlineMeasurements` (27 and 100 MiB) and `IncrementalMessageSearchMeasurements` (27 and 500 MiB). The runs overlapped in every step but these:

| | Before | After |
| --- | ---: | ---: |
| The map's change check, which now looks which form the file is in | 1.9–2.9 µs | 5.6–7.2 µs |
| One-record append, 100 MiB map | 7.8–8.0 ms | 8.4–10.2 ms |
| Replaced copy, 100 MiB map | 17.1–17.5 ms | 17.7–17.9 ms |
| 10 appends, 500 MiB search text | 505–517 ms | 525–554 ms |
| First read, 500 MiB search text | 960–979 ms | 948–956 ms |

**Limits:** the decompressed copy takes its full size on the startup disk while a reader is open. The first listing of a home full of compressed sessions shows none of them until it is done.

### 45. Listing an SSH host's sessions looked each project up on this Mac's disk

**Evidence:** found while timing a refresh of this Mac (item 46), not from a report. `RemoteSessionDiscovery` listed a host's copy with the adapters of this Mac, which made each `Conversation` as one of this Mac's, then moved it to the host. A conversation of this Mac works out its project key by resolving symlinks in the project's path (PERF-02), so every session of an SSH host asked this Mac's disk about its path on the host. Under `/home`, which macOS mounts on demand (item 33), one key took 21 ms, against 0.003–0.005 ms for `/srv/app` or a folder of this Mac, and nothing keeps the answer. The key was thrown away: a host's key is made from the text of the path. It ran on each refresh, for each tool, off the main thread.

**Change:** each adapter is told its host and makes its conversations on that host. The function that moved a conversation from this Mac to a host is gone from the app, so no code can bring the lookup back by using it.

**Measured:** `SSHHostDiscoveryMeasurements`, which lists the copy of a host with 200 Claude Code sessions in 20 projects under `/home/ubuntu`. Release builds of `c94b27e3` and of this change, alternated, two runs each on an Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4.

| Listing the host's copy | Before | After |
| --- | --- | --- |
| First time, reading each file | 4,824–4,932 ms | 154–161 ms |
| Again, with nothing changed | 4,509–4,652 ms | 4–5 ms |

A copy of the Ubuntu 24.04 test VM, over SSH, with 207 Claude Code, 50 Codex, 2 OpenCode, and 1 Pi session: 6.4–7.9 s before, about 5 ms after once the files had been read. Both list the same 260 sessions, with the same projects, titles, times, and models.

**Limits:** the copy itself (`rsync` over SSH) is unchanged. The generated copy holds only Claude Code sessions.

### 46. What a refresh of this Mac still cost

**Evidence:** `sample` on v1.6.7 in ordinary use, then each step of a refresh timed on one contributor's real folders: about 1,400 Claude Code sessions and subagents, 1,214 Codex sessions, and 5 installed CLIs. Three things took most of it:

- **`/home/linuxbrew/.linuxbrew/bin`** is one of the common install folders CLIs are looked for in (DSC-20). It exists only on Linux, and on a Mac each look inside it waits about 12 ms for the automounter. Finding one CLI took 19 ms. A refresh looks for each provider's CLI and for tmux, and starting a session does it on the main thread: in the one start the sample caught, 33 of its 35 one-millisecond samples were there. The folder was also in the `PATH` of every CLI the app starts.
- **Telling whether a file changed** read its attributes with `FileManager.attributesOfItem`, which also reads every extended attribute: 46 ms for 1,349 files, against 1.2 ms with `lstat`.
- **Listing folders** made a URL of every entry and read its attributes before turning most down by name, and looked for a subagents folder for each of 1,303 Claude Code sessions, of which 86 had one.

A change in any session also wrote the provider's whole saved summaries again on that refresh: files of 0.9 to 3.4 MB of JSON, each 6 to 19 ms to encode.

**Change:** `CLISearchDirectories.standard` leaves the Linux folder out; SSH hosts are still searched in it. `FileStatus` reads a file's size, date, and number with `lstat`; its values equal the saved ones to the last bit, so no session is read again after the update. `FolderEntries` lists a folder with `readdir`, which names each entry's type, and a session's subagents are looked for only when its folder exists. Saved summaries are written at most once a minute, and a save put off is made once the minute is over; quitting before then costs reading the files changed since. The providers are scanned side by side.

**Measured:** release builds as in item 45, alternated three times on those folders, each timing the steps five times and the whole refresh six times in one process. Median of the runs after the first, as wall-clock time / CPU time on every core. The load average was 26, mostly other work. An earlier pair of runs at 7, without the whole refresh, gave wall-clock times within 20% of these, and about 470 ms of CPU for Codex before.

| Step | Before | After |
| --- | --- | --- |
| Claude Code's sessions | 131 / 131 ms | 30 / 30 ms |
| Codex's sessions | 94 / 684 ms | 30 / 55 ms |
| Finding the installed CLIs | 103 / 2.4 ms | 14 / 0.7 ms |
| Finding one CLI | 18 / 0.4 ms | 0.1 / 0.1 ms |
| Asking tmux for its server | 22 / 1.2 ms | 4.3 / 0.8 ms |
| **A whole refresh** | **403 / 857 ms** | **66 / 94 ms** |

**Limits:** these are one contributor's folders, read by a probe that isn't in the repository. They hold no Antigravity, Kiro, OpenCode, or Pi sessions, so those are covered only by tests.

### 47. Reopened tabs that wait to be shown

**Evidence:** a reopened tab starts its CLI once selected (TMX-42), but its Ghostty surface was made at launch with its renderer and I/O threads, three threads a tab. The app profiled in item 46 had 23 tabs, of which about 6 ran a CLI.

**Change:** a tab that waits gets its Ghostty surface when its CLI starts. A tab picked later has been laid out in the window by then, so its CLI starts at the tab's exact size, which `GhosttyWaitingTabSurfaceTests` checks. The tab selected at launch starts before its window is laid out, at the size of a 900 × 600 view, and gets its real size within about a second, as it did before. A tab that starts at once is unchanged, and so are SwiftTerm tabs.

**Measured:** `WaitingTabMeasurements`: 20 waiting Ghostty tabs in a 1,400 × 900 window. Release builds as in item 45, two runs each.

| 20 waiting tabs | Before | After |
| --- | --- | --- |
| Adding them to the window, main thread | 19.0–20.5 ms | 4.7–5.2 ms |
| Threads added | 60 | 0 |
| Memory footprint added | 12.6 MB | 0.7 MB |
| Showing one for the first time, main thread | 4.0–4.2 ms | 4.2–4.3 ms |

The app itself, reopened with 20 saved tabs of which one was selected, has 11 threads instead of 68. Its footprint hardly moves: 340 MB instead of 350 MB.

**What a Ghostty tab's memory is:** about 220 MB of the footprint above is graphics memory that comes with the first surface, much of it in 8 MB regions; with SwiftTerm tabs the app used 103 MB in all. It is Metal's, not Ghostty's or ours: a program that only draws one triangle into a texture gets 24 such regions with its first frame, and 13 are left after 3 idle seconds. More tabs add little to it, so there is nothing here to save by making fewer surfaces.

### 48. Reading a Claude Code session built a dictionary of every record

**Evidence:** reading 77 of one contributor's Claude Code sessions for message search, 654 MB in 135,343 records, took 4.1 s of CPU. `JSONSerialization` took 2.6 s of it, 63%. It builds every field of a record, and the reader uses a few: 45% of the bytes were in `user` records, mostly tool results it doesn't show, 17% in `assistant` records, and 38% in records it skips.

**Choosing a parser:** each read the same 77 files from memory on one thread, taking out the text of messages and tool calls. All five found the same 48,042 messages and 14,245,423 bytes of text. Medians of three alternating runs:

| Parser | CPU |
| --- | --- |
| `JSONSerialization` | 2.66 s |
| Rust, `serde_json` into its `Value` | 0.61 s |
| Rust, `serde_json` into structs | 0.24 s |
| Rust, `sonic-rs` into structs | 0.22 s |
| Swift, yyjson | 0.21 s |

**Change:** `ClaudeTranscriptReader` reads a record through `BorrowedJSONValue`, which points into yyjson's parsed document and copies only the fields asked for. The preview, message search, and everything else that pages through a Claude Code transcript use it. The other CLIs' readers still use `JSONSerialization` or `JSONDecoder`, as does listing sessions. See [yyjson](build-and-release.md#yyjson).

**Measured:** release builds of `main` (`a5e63dc0`) and of the change, alternating, two rounds each. The real sessions are the 77 above, read by `SessionMessageTextReader.read` one after another: the median of six reads. The generated one is `ClaudeMessageSearchMeasurements`: each round's median.

| Reading for message search | Before | After |
| --- | --- | --- |
| 77 real sessions, 654 MB, CPU | 3.86 s | 1.15 s |
| Generated session, 64 MiB, wall time | 417 / 412 ms | 226 / 226 ms |

The generated session gains less. It has more reply text for its size, and so more Markdown, and more escaped characters; how much each costs wasn't profiled.

**Same output:** the old and new readers gave the same entries, images, and timestamps for each of 998,426 records in 1,419 local transcripts, 7.6 GB, subagents' included.

**Limits of the result:** Apple M4 Max, macOS 27.0, Swift 6.4, files already in the page cache, with a load average of 5–9 from other work. Search reads 3 sessions at once; that wasn't timed.

### 49. Reading every session for message search

**Evidence:** the first message search of one contributor's 2,616 sessions, 1,402 of Claude Code (7.6 GB) and 1,214 of Codex (3.9 GB, most of them compressed), took 15 s and 42 s of CPU. A later one, a minute after the last, took 0.45 s to load the saved text. `sample` on release builds showed where it went:

- **Codex:** decompressing 27%, a tool call's summary line 21%, telling from a line's start whether to skip it 12%, `JSONSerialization` 11%, finding the lines 9%, a seek and a read for each record 8%. The summary shows one line of a tool's input, and the code split all of it into lines first, often a whole patch.
- **Claude Code:** Markdown 25%, finding the lines 21%, a seek and a read for each record 20%, yyjson 18%.
- With those done, Markdown was 65% of Codex's CPU and half of Claude Code's. Foundation builds an `AttributedString` for each reply, which takes a random number at each change under one lock, so the threads waited for each other. The search needs only the text.
- **Saved text** was JSON, and all of it was folded for matching again after each load.

**Change:**

- `TranscriptRecordWindow` reads 1 MiB at a time and hands out the records in it. `PositionedFileReading` reads with `pread`, and `LineBreakOffsets` finds lines with `memchr`.
- `CodexTranscriptReader` uses yyjson, as Claude Code's has since item 48. `CodexTranscriptLineFilter` compares a line's bytes instead of making a `String` of its start. `ToolCallSummary` stops at the end of the line it shows.
- `TranscriptMarkdownText` has the same parser build an `NSAttributedString`, which takes no lock, and keeps the text: 45,177 replies, 16 MB, took 590 ms instead of 3,407 on one thread, with the same text for each.
- The cache saves a session's text and its folded text end to end, with the places where each part ends, and a search reads them as they are. Folding ASCII text no longer goes through Foundation.
- Sessions are read as many at once as half the Mac's cores, at least 3, instead of always 3.

**Measured:** release builds of `257862bf` and of this change, alternating, on an Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4, with files in the page cache and a load average of 5 to 11. The contributor's own sessions, read by a probe that isn't in the repository, four runs before and four after, but two before for opening a session:

| Real sessions | Before | After |
| --- | --- | --- |
| First search of all 2,616, wall time | 14.6–16.0 s | 3.6–4.3 s |
| First search of all 2,616, CPU | 41.8–42.2 s | 16.4–16.7 s |
| A search after the text left memory | 448–457 ms | 39–46 ms |
| Finding one query in it | 25–38 ms | 26–38 ms |
| Opening a Claude Code session, 325 MB | 101 ms | 28 ms |
| Opening a Claude Code session, 130 MB | 41 ms | 11 ms |
| Highest memory footprint | 414–423 MB | 399–407 MB |
| Saved text on disk | 81 MB | 149 MB |

Generated sessions, with `CompressedCodexSessionMeasurements`, `ConversationOutlineMeasurements`, `IncrementalMessageSearchMeasurements`, and `ClaudeMessageSearchMeasurements`, one test at a time (`--no-parallel`), two runs each:

| | Before | After |
| --- | --- | --- |
| Codex, 53 MiB: opening the preview | 17 ms | 5 ms |
| Codex, 53 MiB: reading the map | 264–266 ms | 24–25 ms |
| Codex, 53 MiB: reading the search text | 253 ms | 23 ms |
| Codex, 53 MiB, compressed: reading the search text | 280–284 ms | 49 ms |
| Codex, 27 MiB: search text after a one-record append | 23 ms | 5 ms |
| Claude Code, 64 MiB: reading the search text | 206–209 ms | 49–50 ms |
| Pi, 95 MiB: reading the map | 576–584 ms | 485 ms |

**Same output:** both builds read each of the 2,616 sessions for search and in the preview: the latest page and the one before, the first page and the one after, and a page in the middle. The text, entries, 883 images, and timestamps were the same in every session but one, which a CLI was writing to at the time.

**Limits of the result:** what is left of Codex's time is mostly decompressing, and the largest session, 805 MB compressed, takes seconds on one core. The update reads every session again once, because the saved text's format changed. That contributor has no Antigravity, Kiro, OpenCode, or Pi sessions the probe could list, so those are covered only by tests.

### 50. Searching compressed Codex sessions without a copy

**Evidence:** after item 49, the first message search spent 11.1 of its 16.6 s of CPU on that contributor's 1,214 Codex sessions, 3.9 GB, most of them compressed, 8.9 GB decompressed. `sample` showed 41% of it in zstd, 17% writing the decompressed copies of item 44, 5% closing them, and 13% reading them back twice, once to find the lines and once for the records. The copies have no name, but macOS still wrote them to the disk: 8.5 GB for one search. zstd alone (1.6.0 from Homebrew; the app builds 1.5.7), decompressing the same files on 7 threads and keeping nothing, takes 5.5 s of CPU.

**Change:** a search goes through a session once from the start, so it needs no copy to go back in.

- `CompressedCodexSessionTextReader` reads the records while decompressing. `TranscriptRecordStream` finds them in one buffer of 1 MiB, which grows for a longer record, up to the 16 MiB a reader shows, and keeps only the start of one past that. Pages end where `TranscriptPageReader` ends them, since a page's end decides which tool calls are joined and so what the search finds.
- A fork or a reverted thread still goes through the copies, because its earlier files have to be checked before its own records are numbered. 3 of the 1,257 compressed files are one.
- `ZstandardStreamDecoder` decompresses into the caller's buffer, so the reader's and the map's copies no longer clear a new 1 MiB for each step.

**Measured:** release builds of `44e1fed4` and of this change, alternating, on an Apple M4 Max (14 cores), 36 GB, macOS 27.0.1, Swift 6.4, with files in the page cache. The whole first search had a load average of 8 to 10, three runs each; the Codex sessions over 30, four runs each; the largest one under 20, four runs each. The generated session is `CompressedCodexSessionMeasurements`, two runs each:

| | Before | After |
| --- | --- | --- |
| First search of all 2,617 sessions, wall time | 4.3–6.0 s | 2.6 s |
| First search of all 2,617 sessions, CPU | 16.6–16.8 s | 13.7–13.8 s |
| Reading the 1,214 Codex sessions, wall time | 3.0–4.8 s | 2.0 s |
| Reading the 1,214 Codex sessions, CPU | 11.1–11.3 s | 8.4–8.5 s |
| Written to the disk by that | 8.5 GB | 67 MB |
| The largest Codex session alone, 805 MiB compressed | 1.59 s | 1.24–1.26 s |
| Generated Codex session, 53 MiB, compressed: reading the search text | 52–54 ms | 39–40 ms |

Opening the same generated session's preview, 35 → 33–34 ms, and its map, 55–57 → 54–56 ms, changed no more than the runs differ. The highest memory footprint of the first search was 355–390 MB before and 359–427 MB after.

**Same output:** both builds read all 2,617 sessions for search and in the preview, as item 49 describes, and gave the same text, entries, images, and timestamps for each.

**Limits of the result:** zstd is now 57% of what reading the Codex sessions takes, about what it takes alone, so there is little left to win there. The largest session still takes over a second, because one session is read on one core.

### 51. Hidden Ghostty tabs took their graphics memory back at every new window size

**Evidence:** Ghostty frees a surface's render targets and buffers when the surface is hidden ([ghostty#14017](https://github.com/ghostty-org/ghostty/pull/14017), in the pinned library). But its layer sets `needsDisplayOnBoundsChange`, and the layer's `display` draws a frame whether or not the surface shows, which makes them all again. Nothing frees them until the tab is shown and hidden once more. In Ghostty's own app a hidden tab is in a window of its own; here it stays in the shown tab's window at zero opacity and is laid out with it, so each new window, sidebar, or Files panel width did this for every hidden tab. Changing the theme, light or dark, or the font size of a hidden tab, or taking its window off the screen and back, did not.

**Change:** `GhosttyTabTerminalView+HiddenDrawing` turns `needsDisplayOnBoundsChange` off while the tab is hidden. A tab whose size changed meanwhile draws once as it is shown, before its first frame on screen. A tab hidden in the same turn as it gets a new size draws it first, while its memory will still be freed. A hidden tab's terminal and its CLI still get each new size at once. SwiftTerm tabs are unchanged.

**Measured:** `HiddenGhosttyTabMemoryMeasurements`: 10 tabs, each shown once, in a 1,400 × 900 window at 2×. Release builds of `d960b866` and of this change, alternating, two rounds each, on an Apple M4 Max, macOS 27.0.1, Swift 6.4.

| Held by Metal / memory footprint | Before | After |
| --- | --- | --- |
| One tab shown, nine hidden | 61 / 411–418 MB | 61 / 445–452 MB |
| After making the window smaller | 213 / 552–554 MB | 54 / 357–360 MB |
| Then with every tab hidden | 160 / 305–307 MB | 1 / 110–112 MB |

The app itself, v1.6.7 against this change: isolated copies side by side, 8 plain terminals, a 1,400 × 850 window, `top`'s memory 6 s after each step.

| Step | Before | After |
| --- | --- | --- |
| Each tab shown once | 401 MB | 418 MB |
| Window made smaller, then larger again | 484, then 611 MB | 396, then 409 MB |
| Sidebar hidden, then shown | 575, then 675 MB | 418, then 416 MB |
| Files panel shown, then hidden | 486, then 617 MB | 401, then 418 MB |

Showing each tab again brought the old build back to about 400 MB. In both builds a tab resized while hidden showed its new size in the first frame captured after the switch, in 4 of 4 tries.

The footprint also holds the 200 MB or so that Metal takes for any program that draws and gives back after about 3 idle seconds (item 47), which is why its first row moves by more than the change does.

**Not worth doing:** the layer keeps a hidden tab's last frame as its contents. Clearing that too made no difference to the footprint: 360 and 112 MB in the last two rows against 363 and 115 MB.

### 52. Moving the pointer

**Evidence:** in a 20-second `sample` of the app in use, with 23 tabs, the main thread was busy 14.5% of the time, and 30% of that was SwiftUI finding what is under the pointer. At each move it walks down the views there, asking each one whether it holds the pointer.

**Measured:** `PointerMoveMeasurements` moves the pointer over the sidebar, the tab bar, and the terminal, with 2,000 sessions and 24 tabs. It counts instructions, because a move's CPU time varied two- to threefold with the Mac's load, while its instructions repeat within 2%. A move costs the same with 300 sessions as with 2,000, within 3%.

**Change:** `ThemePlainButtonStyle` followed the pointer also for the buttons that show no hover fill: project rows, session rows, and tabs, which draw their own. It now does so only for the ones that show it. Release builds of `d960b866` and of this change, alternating, two rounds each, median of 200 moves:

| Million instructions a move | Before | After |
| --- | --- | --- |
| Over the sidebar, projects collapsed | 8.89 | 8.05–8.09 |
| Over the sidebar, projects expanded | 8.62–8.68 | 7.88–7.93 |
| Over the tab bar | 12.31–12.66 | 11.64–11.98 |
| Over the terminal | 0.96–1.02 | 0.96–1.01 |

**Tried and dropped:** a `contentShape(Rectangle())` around a row, a tab, a tab group, the tab bar, the sidebar, or the detail pane, so that SwiftUI could answer for the whole container (debug builds). None was cheaper by more than the runs differ. Around rows it cost 9–16% more over the sidebar, around tabs and groups 8–14% more over the tab bar, and around the detail pane about 55% more over the tab bar.

### 53. What the syncs of each second did while nothing changed

**Evidence:** in the app in use, v1.6.7, with 24 Claude Code tabs running and 9 reopened tabs waiting to be shown, the syncs that run once a second did the same work again although nothing had changed. In a `sample` of the idle app they were two thirds of the main thread's work, and the live-name sync alone was almost half; `sample` slows file calls down, so the true shares are smaller.

- The live-name sync read and parsed the registry file of every Claude Code tab on the main thread, about 2.2 ms a second there. The activity sync read and parsed them all again in the background. Asking for the status of the same files takes 0.06 ms.
- For each tab with a name chosen by `/rename`, it then went through the listed sessions twice to find the tab's own.
- Following appended names opened and closed every tab's session file to ask for its size.
- The lookup of the CLIs' process IDs in tmux ran `tmux list-panes` every second. It skips a tab once its process is known, but a tab waiting to be shown has no CLI yet, so one such tab was enough to keep it going.

**Change:** `ClaudeLiveSessionRecordCache` keeps each registry record until its file's date, size, or number changes, for both syncs and every window. A chosen name finds its session through the id index, as PERF-88 does. `AppendedJSONLinesReader` opens a file only when it doesn't end where the last read stopped. The process lookup asks only for tabs whose CLI runs. What each sync finds, and how soon, stays the same.

**Measured:** `IdleSyncMeasurements`: 3,000 sessions listed, 24 running tabs with a chosen name, and 9 waiting ones, with nothing changing. It counts instructions, as item 52 does, because the Mac was busy with other work. Release builds of `0e79be6d` and of this change, alternating, two rounds each, median of 60 syncs on an Apple M4 Max, macOS 27.0.1, Swift 6.4:

| Million instructions a sync | Before | After |
| --- | --- | --- |
| Live names, on the main thread | 14.75–14.90 | 1.95–1.96 |
| Activity | 11.65–11.80 | 3.69–3.72 |
| Appended names | 5.62–5.82 | 2.27–2.28 |
| Process lookup in tmux, in the app | 5.90 | 0.12 |
| Process lookup in tmux, in `tmux` itself | 24.5 | none |

In the app itself, a build of #466 and one of this change started together as isolated copies, each with one Claude Code tab running and seven waiting: in their first 40 seconds they ran `tmux list-panes` 29 times and twice. With this change a new name and status in the registry file still showed in the tab and the sidebar about a second later. Both copies ran a stand-in for `claude` that writes the registry file.

SSH tabs read names and activity from the terminal's title, so of these only the id index concerns them.

### 54. Counting usage for Statistics

**Evidence:** on the Mac this was written on, 4,384 session files and databases hold 13.8 GB. Reading all of them takes seconds on half the cores, and longer every month.

**Design:** nothing is read twice.

- **A ledger keeps the counts.** `usage.sqlite` has one small row for each model response, keyed by a hash of its ID, so reading it again changes nothing, and one sum for each day, session, model, and price condition. A summary reads only the sums. An update changes the responses and their sums in one transaction, so quitting halfway loses at most the last batch.
- **An update skips what didn't change.** It compares each source's size and date with the saved ones, one file status each, and opens only those that differ.
- **A file that grew is read from where the last read stopped.** The saved position has a checksum of the 4 KB before it. When that no longer matches, because the file was rewritten, it is read from the start.
- **Lines without usage aren't parsed.** The readers look for the marker of a usage record in the raw bytes, and yyjson parses only the lines that have it.
- **Changed sources are read several at once,** on half the cores, and recorded in order by one writer.
- **Prices are applied when a summary is made,** so new prices or a new model need no recount. Claude Code's price list is read then too.

Nothing is counted before Statistics is first opened. While no window shows it, the database is closed.

**Measured:** release builds on an Apple M4 Max, macOS 27.0.1, Swift 6.4, while other work kept the Mac busy at a load of 40 to 110, which is what the ranges show. The real sessions above, 307,000 responses:

| | Time |
| --- | --- |
| First count of 13.8 GB | 5.1–7.2 s |
| Counting again with nothing changed: finding the 4,384 sources and comparing them | 0.1–0.4 s |
| Summary of today / 30 days / all time | 2–9 ms / 4–23 ms / 10–64 ms |

The ledger of those sessions is 15 MB.

`UsageStatisticsMeasurements`, with generated sessions:

| | Time |
| --- | --- |
| First count of 100 Claude Code sessions, 368 MiB | 0.18–0.37 s |
| Counting again, nothing changed | 0.3 ms |
| Counting again, one reply added | 0.3–0.5 ms |
| Ledger of 1,000,000 responses in 20,000 sessions over 10 years: size | 43 MiB |
| The same ledger: summary of today / 90 days / all time | 6–46 ms / 7–119 ms / 0.35–0.54 s |
| The same ledger: recording one more response | 0.2–14 ms |

The first version of the summary took 9–14 seconds for all ten years. Sessions with the same cost were put in order by `String(describing:)`, which looks the type up by reflection for every comparison. They are now ordered by their ID. Each session's project and host are also looked up once instead of for every sum. The totals of the real sessions that had not changed in between stayed the same to the last digit.

SSH hosts' sessions are read from the app's local copies the same way.

## How to profile

Attach to a running copy, so you keep your windows and sessions. Record in chunks, so you can analyze finished chunks while still using the app:

```sh
pid=$(pgrep -f 'JustSessions.app/Contents/MacOS/JustSessions' | head -1)
xcrun xctrace record --template 'Time Profiler' --instrument Hangs --attach "$pid" --time-limit 120s --output chunk.trace
xcrun xctrace export --input chunk.trace --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' > samples.xml
xcrun xctrace export --input chunk.trace --xpath '/trace-toc/run[@number="1"]/data/table[@schema="potential-hangs"]' > hangs.xml
```

Or open the trace in Instruments. Keep these points in mind:

- **Leave the SwiftUI instrument out of CPU profiles.** Its tracing shows up in the samples. Record it separately and briefly to find which state changes cause updates.
- **Profile a build made like the release.** The release is built on GitHub's `macos-latest` runner, with the macOS 26.5 SDK for v1.0.8. A build with a newer local SDK can compile some calls differently, as item 3 shows. Check a binary's SDK with `otool -l <binary> | grep -A4 LC_BUILD_VERSION`, and build with the Command Line Tools' SDK by setting `DEVELOPER_DIR=/Library/Developer/CommandLineTools`.
- **Test with an accessibility client running.** Many users run Raycast or a window manager, and SwiftUI's accessibility work only happens while one is connected.
- **Measurement suites:** the suites in `Tests/JustSessionsTests/Performance/` record only with `JUSTSESSIONS_PERF=1`; [Measurement suites](#measurement-suites) says what each one reports. To run several in one command, add `--no-parallel`: otherwise Swift Testing runs them at the same time and they disturb each other's timings (item 35).
  - `MessageSearchReadingMeasurements`: reading generated sessions with images for message search, decoding the images and leaving them undecoded.
  - `IncrementalMessageSearchMeasurements`: a growing Codex session's search text, read in full on every change against resumed, for 10, 100, and 500 MiB logs and a realistic 27 MiB one.
  - `ClaudeMessageSearchMeasurements`: reading a generated 64 MiB Claude Code session for message search (PERF-99).
  - `SharedWorkspaceReadMeasurements`: isolated and app-shared message indexing and full discovery with one, two, and four workspace consumers.
  - `SidebarInteractionMeasurements`: sidebar interactions.
  - `TerminalVisibilityMeasurements`: hidden terminals.
  - `TerminalWindowVisibilityMeasurements`: a selected terminal while its window is in sight, covered, or minimized.
  - `TerminalFairnessMeasurements`: keystroke-to-echo time in a quiet terminal while other terminals flood, visible and hidden, at full and at set rates, and with two conversation maps following growing sessions.
  - `TerminalEngineMeasurements`: Ghostty and SwiftTerm tabs under the same output, and their memory; see [Terminal engines](#terminal-engines-ghostty-and-swiftterm) and [Build and release](build-and-release.md#performance-measurements) for the commands.
  - `TranscriptInteractionMeasurements`: scrolling, hit testing, and opening Find in a 240- and 640-entry transcript, with SwiftUI's accessibility off and on. Run it with `JUSTSESSIONS_PERF=1 swift test -c release --filter TranscriptInteractionMeasurements`.
  - `OpenCodeTranscriptPagingMeasurements`: paging through OpenCode sessions of 1,000 and 10,000 messages, and reading them for message search.
  - `CompressedCodexSessionMeasurements`: listing, opening, mapping, and searching Codex sessions, plain and compressed (PERF-97).
  - `TranscriptImageDecodingMeasurements`: opening one, two, or four readers of a session full of screenshots, then opening it again.
  - `ConversationOutlineMeasurements`: reading a tab's conversation-map outline cold, after a one-record append, and after its file is replaced by a copy, its change check, ⌘D's newest message, and its size, for 27 and 100 MiB Codex logs, a 95 MiB Pi file, and a 10,000-message OpenCode session; and drawing a 10,000-block map (PERF-89, PERF-90).
  - `TerminalScalingMeasurements`: recovery ordering for 25–250 tabs and appended Pi name reads for 20–100 sessions.
  - `FilesPanelResizeMeasurements`: one pointer move on the sidebar's and on the Files panel's edge, beside the file list, Markdown, and code, and returning to an open file's tab (PERF-96).
  - `TabBarDragMeasurements`: one pointer move while a tab, or a group by its label, is dragged along a bar of 18 tabs in 3 groups.
  - `SSHHostDiscoveryMeasurements`: listing the copy of an SSH host with 200 sessions in projects under `/home`, for the first time and again (PERF-27).
  - `HiddenGhosttyTabMemoryMeasurements`: the memory of 10 Ghostty tabs shown once and hidden, then after the window changes size (PERF-101).
  - `PointerMoveMeasurements`: what one move of the pointer costs over the sidebar, the tab bar, and the terminal (PERF-102).
  - `IdleSyncMeasurements`: the syncs that run once a second for tabs on this Mac, while nothing changes (PERF-103).
  - `WaitingTabMeasurements`: 20 reopened Ghostty tabs that nobody has shown yet: the main thread's time, threads, and memory they add, and showing one for the first time (PERF-98).
  - `JumpPaletteMeasurements`: listing 2,000 and 10,000 sessions as ⌘K opens, then finding what matches each typed text (PERF-105).
- **The `justsessions` command (PERF-106):** time a release build's `.build/release/JustSessions sessions`, `search`, and `read` several times, with `HOME` and `CFFIXED_USER_HOME` set to a folder that links to your CLIs' folders and holds a copy of the app's caches, so the run doesn't write to the app's own. The first run after a build is slower. To time it with nothing saved, delete the copy's `SessionMessages` or `SessionSummaries`; without the summaries, the first list took 22 s on a busy Mac, which the app's own first refresh normally spares it.
  - `UsageStatisticsMeasurements`: counting usage in generated Claude Code sessions for the first time, again, and after one reply; and summaries of a ledger of 1,000,000 responses over 10 years (PERF-104).

## Measurement suites

Most suites report `Perf | <scenario> | <metric> | <value>` lines. These notes say what each one measures and how, where the list in [How to profile](#how-to-profile) doesn't.

- `CLIActivitySyncMeasurements`: one activity sync with thousands of sessions listed, most on an SSH host, and dozens running in tmux with no tab, on this Mac and on the host. The sync runs once a second on the main actor; before item 32 it went through every listed session for every tmux session. No host is asked: the SSH host needs Connect…, and this Mac's tmux sessions have no known pane process. The first sync pays for one-time setup, hundreds of milliseconds, that no later one does. The main thread's CPU time is what the sync takes from the window; the wall clock adds the wait for the reader's task.
- `ClaudeMessageSearchMeasurements`: medians of nine. The session's bytes are split as in the real ones of item 48: about 46% results of edits, 38% attachments, which the reader skips, and 17% replies and edits.
- `CompressedCodexSessionMeasurements`: 20 generated sessions, each the realistic log of `IncrementalMessageSearchMeasurements` and 100 images of random bytes, so that they compress to about half, as saved sessions do, rather than to a thousandth.
- `ConversationOutlineMeasurements`: medians of `runCount`. `JUSTSESSIONS_PERF_FIXTURES` picks fixtures, such as `codex27,pi95`; all four run by default.
  - Canvas draws: `ConversationMapCanvas` in a 110 × 800 column at 2× with 10,000 blocks, squeezed to one bar a pixel row, and 26 bookmarks with their letters, rendered `renderCount` times. Run it on `main` too, to compare.
  - Scrolling: that map at its minimum pitch with 26 labelled bookmarks, as the map does each scroll step: the layout at the new offset, the chips and their kept labels, then the render. 40 steps of 120 points from the top.
  - Size: the blocks' own storage, their snippets' beyond the 15 bytes a `String` keeps inline, and their line widths' arrays with a 32-byte header each.
- `FilesPanelResizeMeasurements`: the window's columns at 1,600 × 900 with synthetic drags of 120 moves; each time is the event, the layout, and the drawing it forces. Markdown of 20, 100, and 400 sections, each a heading, a paragraph, a list, and a code block; 4,000 lines of Swift that wrap, at the top and scrolled through 75%; and a list of 300 files. Returning takes the file's view away and shows it again.
- `IncrementalMessageSearchMeasurements`: each run of the resumed path is checked against a clean full read: entry IDs, segments, and the first match of several queries. The steps mirror `SessionMessageIndex.searchableText`: look the session up in the cache, read it, save it, and fold it for searching. Memory is how far the physical footprint rose above where it started during the operation, from the kernel's footprint high-water mark, reset before it. `JUSTSESSIONS_PERF_FIXTURES` picks fixtures, such as `10,realistic`; all four run by default.
- `MessageSearchReadingMeasurements`: image size 0 is the text-only control. 160 KiB and 745 KiB are the median and 90th percentile base64 length of 6,619 images in one contributor's Codex sessions, October 2026.
- `OpenCodeTranscriptPagingMeasurements`: paging through a long OpenCode session in its database, as the reader and message search do: the latest page, five pages back from it, a page in the middle, and the whole session read for search. Each reader keeps one page source, as the reader does. Medians of five. Messages carry what OpenCode stores: an assistant reply's model, token counts, cost, and paths, and on every fifth prompt a summary with file diffs, which hold whole files.
- `PointerMoveMeasurements`: sends the moves to the views that follow the pointer, as AppKit does for the key window, because a test process never has one. SwiftUI ignores them until its tracking area's owner has had a `mouseEntered` with that area's number. It reports the process's instructions, not time: the same work counts the same on a fast and a slow core and at any clock speed.
- `ProjectFileCodeMeasurements`: opening 1 MB of Swift, JSON, and HTML in the Files panel, each a short snippet repeated: the loader with and without tokens, then on the main thread a fresh `NSTextView` given the text as a plain string, as before item 37, as colored text without tokens, and with them, setting colored text built beforehand, and finding its line numbers. Medians of five.
- `ProjectFileDiffMeasurements`: showing a 1 MB Swift diff in the Changes tab: finding its tokens, then on the main thread a fresh `NSTextView` given the diff's text without tokens and with them, setting colored text built beforehand, and finding its line numbers. Medians of five.
- `RemoteToolStepMeasurements`: listing one tool's copy from an SSH host with thousands of sessions when the copy found what the last one did, which is what most of a refresh's 6 tool steps find. Before item 32 each step sorted, compared, and published the whole list again.
- `SidebarInteractionMeasurements`: what a user feels in the sidebar, one interaction at a time, with the real sidebar and detail views hosted in a visible 1400×900 window. Each scenario runs 3 times in-process and the median run, by total time, is reported. With `JUSTSESSIONS_PERF_LOG_DIR` set, the lines are also appended to `interactions.log` in that directory. Soak mode repeats one scenario at N=2,000 for about 15 s so `/usr/bin/sample` can catch its hot stacks: `JUSTSESSIONS_PERF=1 JUSTSESSIONS_PERF_SOAK=<scenario> swift test --filter SidebarInteractionMeasurements/soak`. The soaking process prints its pid and, with `JUSTSESSIONS_PERF_LOG_DIR` set, writes it to `soak.pid` there before looping, so a script can attach the sampler.
- `TerminalEngineMeasurements`: memory is read once the process's footprint has stopped changing for 2 seconds, after at least 3: a closed tab's memory is let go a while after it closes, and a new tab's settles a while after it opens.
- `TerminalFairnessMeasurements`: each keystroke's time until its bytes reach the quiet terminal (`dataReceived`) and until the quiet view next draws, as p50, p95, and worst; plus the flooders' throughput and the main thread's longest gap. Throughput is how many lines the flooding terminals got through: each flooder prints a running line number, and the largest one on its screen at the end is how far it got. Lines printed but not yet parsed aren't counted; this is what reached the screen.
- `TranscriptImageDecodingMeasurements`: the time until the process settles, when its CPU stays under 5% of a core for 300 ms; the CPU used until then, on every thread; the longest the main thread went without a turn; how much the memory footprint grew, with the readers still open; and how much of that the process keeps once every reader has closed. Each reader count starts with no decoded images cached.
- `TranscriptInteractionMeasurements`: scrolling goes from top to bottom in 60 steps; each step is the scroll, the layout and drawing it forces, and what the reader does in response on the next turn of the run loop, such as recording the reading position. Hit testing is what AppKit and SwiftUI do to find the view under the pointer, which they repeat for hover and cursor updates after every change to the window's content: 200 points spread over the transcript.
