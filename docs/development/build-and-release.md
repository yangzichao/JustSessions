# Building and releasing JustSessions

[Back to JustSessions](../../README.md) · [Source layout](source-layout.md)

## Build from source

Requires macOS 14+ and Swift 6.2 or later (Xcode 26 or its Command Line Tools), which libghostty-spm needs. Run these commands from the repository root.

```sh
make format # Format Swift files in place with swift format
make check  # Lint, then compile the Swift development build
make dead-code-check # Fail on unused Swift (Periphery)
make test   # Run tests against the bundled tmux runtime
make verify # Check the website, tests, localization, and packaged app launch
make        # Package dist/JustSessions.app, including tmux
make dev    # Build the app, quit its running copy, and open it
```

### Formatting and lint

Swift code is formatted by `swift format`, which ships with the Swift toolchain, using the rules in `.swift-format` (4-space indentation, 140 columns). `make lint` runs `swift format lint --strict` over `Package.swift`, `Sources`, `Tests`, and the Swift under `Scripts`. `make check`, `make`, `make dev`, and `make verify` run it first and stop on any finding. Run `make format` to fix layout; it cannot fix a few rules, such as a `forEach` that should be a `for` loop, so change those by hand. Silence a rule for one declaration, with `// swift-format-ignore: RuleName`, only when the rule is wrong for that code.

The repository was formatted with the `swift format` in Swift 6.4. Other toolchain versions can lay out a few lines differently; use Swift 6.4 or later when `make lint` disagrees with `make format`. The release workflow calls `Scripts/build-app.sh` directly and does not lint, so its older Swift cannot block a release.

### Dead code

`make dead-code-check` runs [Periphery](https://github.com/peripheryapp/periphery) (`brew install periphery`; checked with 3.8.0) and fails on unused declarations, parameters, imports, and properties that are only ever assigned. `make verify` runs it. Periphery reads an index store, which Swift Build does not write, so `Scripts/check-dead-code.sh` builds the package and its tests with the native build system into `.build/periphery`; the first run takes about a minute. Options are in `.periphery.yml`: it keeps `Codable`, `Equatable`, and `Hashable` properties, SwiftUI previews, and declarations Objective-C can reach.

Delete what it finds. Mark code it cannot see as used with `// periphery:ignore - <reason>` on the line above, or `// periphery:ignore:parameters <name>` for a parameter. It misses an `@State` read only through its `$` binding, an `@NSApplicationDelegateAdaptor`, a property kept only to hold an observer alive, and a protocol requirement SwiftUI calls by name. For a parameter that only a selector or signature needs, name it `_` instead.

`make help` lists the commands. `make run` is an alias for `make dev`. `make dmg` packages `dist/JustSessions.dmg`, and `make website` builds and validates the product site. Set `APP_BUNDLE_PATH` or `INSTALLER_PATH` to change the output paths, for example `make build APP_BUNDLE_PATH="dist/JustSessions Preview.app"`. The targets use the existing build scripts and respect their version and signing environment variables.

A local build's version is the commit it was built from, as `Scripts/Version/describe-development-version.sh` prints it from `git describe`: `1.1.0-3-gf45492c` is three commits after v1.1.0, and `-dirty` marks uncommitted changes to tracked files. Settings → General, feedback, and crash reports show it with build number 0. Local builds don't check for updates on their own; **Check for updates** still offers the latest release, and installing it replaces the build. Only the release workflow sets `APP_VERSION`, from the tag, together with `APP_BUILD_NUMBER`.

`build-app.sh` builds a pinned tmux runtime from checksum-verified upstream archives, statically links libevent, ncurses, and utf8proc, and packages the binary, terminal database, and license notices under `Contents/Resources/Tmux`. The first package build downloads sources; subsequent builds reuse the verified runtime when its build fingerprint matches. End users need no separate tmux install. Direct `swift run` development builds still use an installed tmux 3.3+.

```sh
./Scripts/Tmux/build-runtime.sh
python3 Scripts/Tmux/verify-runtime.py .build/Tmux/arm64/runtime
JUSTSESSIONS_TEST_TMUX_RUNTIME="$PWD/.build/Tmux/arm64/runtime" swift test
```

The verifier relocates the runtime to a path with spaces, restricts `PATH` to system tools, checks system-only dynamic linkage and license notices, checks that tmux targets the `macos_deployment_target` from `Scripts/Tmux/versions.sh` (macOS 14.0) with no weak imports, and detaches and reattaches a real terminal client without replacing the running process. Both local `make test` and the release workflow build this runtime before testing, so tmux integration tests run against the shipped binary. Local builds reuse it when the build fingerprint matches; the release workflow builds it from source without an Actions cache. `build-app.sh` signs the nested tmux executable before signing the app; the existing notarization and Sparkle archive include it. The runtime build compiles against the active SDK but must run on macOS 14: calls to newer APIs fail the build, and a weak import means a dependency's `configure` found a newer function, such as `pipe2()` in the macOS 27 SDK, which is missing on older macOS and crashes tmux. Disable such functions in `Scripts/Tmux/build-helpers.sh`. Update `Scripts/Tmux/versions.sh` and its archive checksums together when upgrading dependencies, and retest client/server compatibility with existing sessions.

## SwiftTerm fork

The terminal comes from [yangzichao/SwiftTerm](https://github.com/yangzichao/SwiftTerm), a fork of [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm). Its `justsessions-1.20` branch is upstream `v1.20.0` plus five commits:

- `minimumContrastRatio`: text whose color falls below the ratio against its cell's background, after dimming, is darkened or lightened just enough to reach it, as in VS Code's terminal. Powerline separators, box drawing, and block elements keep their colors. The app sets the ratio to 4.5 in `TerminalAppearanceStyling`. SwiftTerm draws selected text in the one selection text color without that minimum, so the app first makes that color readable on the selection (`TerminalColorScheme.readableSelectionForeground`). Upstream merged it in [#747](https://github.com/migueldeicaza/SwiftTerm/pull/747), after `v1.99.0`.
- Cells as wide as the font's glyph for the character W, not the glyph it names W. Fonts whose glyphs are unnamed or named by CID, such as BIZ UDGothic, BIZ UDMincho, and PCMyungjo, name no glyph W, which made every cell as wide as a Chinese character. `SwiftTermCellWidth` mirrors this for the font picker and Ghostty's cell size. Upstream merged it in [#749](https://github.com/migueldeicaza/SwiftTerm/pull/749), after `v1.99.0`.
- Option-Left and Option-Right alone send Esc b and Esc f while Option is Meta, as in Terminal and iTerm2, which shells and Claude Code read as word motion (TRM-66). Upstream [`ae914b7`](https://github.com/migueldeicaza/SwiftTerm/commit/ae914b7), released in `v1.19.0`, sends arrows, Home, and End with Shift, Option, or Control as xterm does, `CSI 1 ; 1+modifiers final` (TRM-72), before its Option-as-Meta handling, so these two sent `CSI 1;3 D` and `CSI 1;3 C` instead. While Option isn't Meta, upstream sends nothing for these keys with Option; the commit sends them as xterm does too.
- Option-Left and Option-Right alone send Esc b and Esc f while Option isn't Meta too (TRM-75). The commit above sent them as xterm does, `CSI 1;3 D` and `CSI 1;3 C`, which zsh and bash read as Esc and then `[1;3D` typed into the line. Other arrows, Home, and End with Option keep the xterm encoding.
- The Mac `TerminalView.keyDown(with:)` is `open`, so `SelectableTerminalView` can send Shift-Return and Shift with the keypad's Enter as CSI u before SwiftTerm handles the key (TRM-61). SwiftTerm sends the keypad's Enter from `keyDown` itself, as a plain Return when no CLI asked for the kitty keyboard protocol, so it never reached `interpretKeyEvents`, where the app caught Shift-Return before.

Since `v1.16.0`, SwiftTerm rounds a cell's width to the nearest pixel rather than up ([#606](https://github.com/migueldeicaza/SwiftTerm/issues/606)), so SF Mono at 13 points on a Retina screen has cells 16 pixels wide, as in Ghostty, rather than 17. `TerminalCellPixelSize.swiftTerm` mirrors it. SwiftTerm also leaves cells in the default background for the layer's background color to show through, which `cacheDisplay` doesn't draw, so tests read a SwiftTerm terminal's pixels through `snapshotOverLayerBackground()`.

Before `v1.18.0`, `LocalProcess` started its child-exit `DispatchSource` before setting its handler. A Ghostty tab's process reports on a queue of its own, so an exit in that gap, as when a command fails as it starts on a busy Mac, was never delivered: the tab never showed it had ended, and the child stayed a zombie until the tab closed. Upstream [`1c3f3538`](https://github.com/migueldeicaza/SwiftTerm/commit/1c3f3538cb) sets the handler first; the app has it since `v1.2.13`. Keep that order when rebasing the fork.

Fork tags are named `v<upstream version>-justsessions.<n>`, and `Package.swift` pins one exactly. To move to a newer SwiftTerm, rebase the commits upstream doesn't have onto the upstream tag, run `swift test` in the fork, push a new tag, and update `Package.swift` and `Package.resolved`. Drop the fork once an upstream release has all its changes.

## libghostty

The Ghostty terminal engine comes from [libghostty-spm](https://github.com/Lakr233/libghostty-spm), through a fork that `Package.swift` pins exactly. It provides `libghostty.a` prebuilt from a pinned upstream Ghostty commit with its own patches, as a binary target SwiftPM downloads with the package (about 77 MB), and the `GhosttyTerminal` AppKit view around it. Nothing here builds Ghostty or needs Zig.

`Package.swift` pins [yangzichao/libghostty-spm](https://github.com/yangzichao/libghostty-spm), a fork. Its `justsessions-open-paste` branch is upstream `2.2.2026100901` plus two commits:

- The search actions go to `TerminalSurfaceSearchDelegate`, with Ghostty's search count and selected match, which the upstream wrapper drops. Upstream review: [Lakr233/libghostty-spm#82](https://github.com/Lakr233/libghostty-spm/pull/82).
- `AppTerminalView`'s `paste(_:)` is `open`, so a Ghostty tab overrides the Edit menu's Paste for an image on the clipboard; see `GhosttyTabTerminalView+ImagePaste`. Upstream review: [Lakr233/libghostty-spm#84](https://github.com/Lakr233/libghostty-spm/pull/84).

Both change only Swift code. The fork's manifest downloads the same `libghostty.a` archive, with the same URL and checksum, so the library and its licenses are upstream's. Fork tags are named `<upstream version>-justsessions.<n>`, without a `v`, as upstream's tags are. To move to a newer release, rebase the commits upstream doesn't have onto the upstream tag, run `swift test` in the fork, push a new tag, and update `Package.swift` and `Package.resolved`. Drop the fork once an upstream release has both changes.

`Scripts/build-app.sh` copies `GhosttyKit_GhosttyTerminal.bundle`, Ghostty's shell integration and terminfo, into the app. Ghostty's package finds it through SwiftPM's generated resource accessor and stops the app when that finds nothing. Only Swift Build, the default from Swift 6.4, makes an accessor that looks in the app's `Contents/Resources`; the native build system, the default on the release runner's older Swift, makes one that looks only beside the `.app` and in the building machine's own build folder, which stopped v1.2.0 on every other Mac as soon as Ghostty was chosen. So `build-app.sh` builds with `--build-system swiftbuild` and takes its paths from `--show-bin-path`, and fails when the build has no bundle. The launch check opens the app with `-checksGhosttyResourcesAtLaunch YES`, which makes the Ghostty controller a terminal makes first and quits if the bundle or its resources can't be found, with the build folder's bundles hidden, so the app must find its own copy. The release workflow's `make test` still builds with the native build system, which copies a link among `.copy` resources as the link itself; `Resources/Guides` links to `docs/guides`, so `Package.swift` lists it with `.process`, and `PackageResourcesContractTests` fails on such a link. The library adds about 9 MB to the app's executable, measured on `2.2.2026100901` in an arm64 release build (13.9 MB without it, 22.9 MB with it), and the bundle about 124 KB.

The library statically links Ghostty's dependencies, including FreeType, Oniguruma, libpng, zlib, GNU libintl, and its built-in fonts. Their license texts, versions, and the obligations still open are in `Branding/ThirdParty/Ghostty/`, which the app ships as `Contents/Resources/Ghostty-Licenses`. To move to a newer release, update the pin and `Package.resolved`, then recheck that folder against the new archive's members, as its README describes.

The release workflow tests on a GitHub virtual machine, where Ghostty drew its background in the configured color but its text and cell colors in others. The rendering tests that check those exact colors skip there (`TestMachine.isVirtual`), so `make verify` on a Mac is what checks them before a release.

## swift-syntax-tint

The Files panel colors code (FIL-21), and the reader colors code blocks (RDR-04), with [swift-syntax-tint](https://github.com/yangzichao/swift-syntax-tint), the project's own package, which `Package.swift` pins exactly. It is a lexical highlighter in pure Swift with no dependencies: it finds a language by a file's name, extension, or `#!` line, or by a Markdown code block's info string, and returns the text's tokens as `NSRange`s in UTF-16 units, so they go straight onto an `NSAttributedString`. It reads tokens, not syntax trees, in one pass over the text. `ProjectFilePreviewLoader` finds them off the main thread, as does `TranscriptMarkdownParser` when it prepares a reply's Markdown (PERF-64), and `AppThemeColors+Syntax` gives each kind of token a color from the theme's terminal palette, made readable on the preview and on code blocks.

To change what is colored, change the package and run its `make verify`, which its README describes: `swift format` and SwiftLint, the tests with warnings as errors and again under the sanitizers, DocC, an API check against the latest tag, and Periphery. Then push a new tag and update `Package.swift` and `Package.resolved`. Tags are semantic versions without a `v`, such as `0.2.0`.

## Zstandard

Codex compresses sessions it hasn't used for a week (DSC-63), and macOS has no public API that reads the format (checked in the macOS 27.0 SDK). The app decompresses them with [zstd](https://github.com/facebook/zstd), Meta's own C library, which `Package.swift` pins exactly and builds from source as `libzstd`. Only `ZstandardStreamDecoder` calls it in the app, and only to decompress; the tests also compress with it, since macOS has no `zstd` command either. `Scripts/build-app.sh` copies its license into the app.

## yyjson

Claude Code's and Codex's transcripts are read with [yyjson](https://github.com/ibireme/yyjson), a JSON parser in C, which `Package.swift` pins exactly and builds from source (PERF-99, PERF-100). `Services/JSONDocuments/` is the only code that calls it. `JSONSerialization` builds a dictionary of every field in a record; yyjson lets the reader copy out only the ones it shows. `JSONDocumentParserTests` checks that both read and turn down the same input, such as invalid UTF-8, half an emoji, and numbers too large for a `Double`. They differ on three things that no CLI writes: yyjson turns down a comma before a closing bracket and a byte order mark, and reads records nested deeper than 512 levels. `Scripts/build-app.sh` copies its license into the app.

## Gherkin features

Behavior that reads best as a story is written as Gherkin in `Tests/JustSessionsTests/Gherkin/Features/`, one folder per feature, and run by [CucumberSwift](https://github.com/cucumberswift/CucumberSwift) as part of `make test`. Each feature's steps live beside it under `Tests/JustSessionsTests/Gherkin/` and register in `CucumberStepImplementation.swift`, the one step implementation SwiftPM's single test bundle allows. A step matches by its text in every feature, so steps that read the same in several features, such as what a tab or the sidebar shows, are written once in `Gherkin/Shared/` and reach each tool's world through `CurrentSessionTabWorld`. A step's text cannot hold `|`: CucumberSwift's lexer reads it as the start of a table cell and drops the rest of the line.

CucumberSwift makes an XCTest case for each step when the run starts, so `swift test list` does not show them, `swift test --filter` cannot pick a scenario, and `swift test --parallel` runs none of them while still passing. Run them with plain `swift test`, as `make test` does. `CUCUMBER_VERBOSE=1 make test` prints each scenario's result; `CUCUMBER_TAGS=<tag> swift test` runs only the scenarios with that tag.

## End-to-end tests in a tmux sandbox

Tests that need the app's own launch, tmux, and CLI activity sync run in `ThisMacTmuxSandbox`: a private tmux server with its own home folder and a `bin` folder of stand-in CLIs, so the app's own server and your sessions are never touched. `Activity/UnseenTurns/EndToEnd/` runs the unseen-turn dot and the Waiting for you filter this way. Its `StandInActivityCLI` scripts report what they do as Claude Code and Codex do, in the live registry and the rollout file, and as Pi and OpenCode do, in the report file their extension writes, only when the app started them with it. A test drives them by typing in their tab's terminal. A tab starts its CLI with only that `bin` folder on `PATH`, so a stand-in sets its own. These tests pass without running where tmux is missing or too old, so run them through `make test`, which provides the bundled tmux.

## Display awake during tests

Terminal tests wait for the terminal view to take input and redraw, which stops while the Mac's display sleeps: a `make release-check` that ran with the display off failed 3 Ghostty and SwiftTerm input tests at their 120-second limits, and the suite took 588 s instead of about 110. Keep the display awake for `make test`, `make verify`, and `make release-check`, for example with `caffeinate -u -t 1; caffeinate -d -i make verify`, which turns the display on and keeps it on until the command ends.

## Tests that hold a thread

Swift Testing runs tests on Swift concurrency's shared threads, which number the CPU count: 12 on an M4 Pro and three on the release runner. A test that blocks one, with `Thread.sleep`, a semaphore, or a synchronous wait for a process, holds it from every other test. Tests that do this on purpose are run one at a time with a trait, and a test waiting for its turn holds no thread:

- `.oneTmuxSandboxAtATime` for the synchronous tests that wait on a `TmuxSandbox`.
- `.oneHeldThreadAtATime` for tests whose stand-in holds a thread until the test lets it go, such as `SimulatedSSHHosts(holdingAttempt:)`. The test lets it go from its own task, which needs a free thread to wake, so several of these at once could hold every thread with none able to wake: two release runs hung that way, with about 2,000 tests started and none finishing.

Mark a new test of either kind with its trait.

## Stand-in CLIs

Tests stand in for CLIs and other programs with shell scripts written by `writeExecutableScript`. macOS checks each newly written executable the first time it runs, one file at a time across the Mac: about 160 ms each, against a few milliseconds once the file has run. A full run's start queued 185 of these checks, for 30 seconds, with each waiting test holding one of Swift concurrency's shared threads (see [Tests that hold a thread](#tests-that-hold-a-thread)). So each distinct script is written once per test run, and each stand-in is a hard link to that copy (`StandInScripts`): a script many tests use is checked once. A stand-in a test gives a time limit is written with `writeTimedStandIn`, which runs the `#!/bin/sh` script once before the test starts timing, ending at a line it adds, so that run does nothing the test could count. It refuses to run on the main thread, where running every stand-in once held up the main-actor tests. Write stand-ins with these helpers, starting with `#!/bin/sh`, and replace a stand-in by writing it again rather than changing the file in place, which would change it for every test that shares the script.

## Live CLI checks

`LiveCLIEvidence` runs the Claude Code and Codex CLIs installed on this Mac in real tabs, directly and in a sandboxed tmux server, and saves a PNG and the screen text of each terminal. It is opt-in, since it starts the real CLIs; each run gives them a home folder and settings folders of their own, so they show their first-run screen and never read your sessions or settings:

```sh
JUSTSESSIONS_LIVE_EVIDENCE=1 JUSTSESSIONS_LIVE_EVIDENCE_DIRECTORY="$(mktemp -d)" \
CLAUDE_CONFIG_DIR="$(mktemp -d)" CODEX_HOME="$(mktemp -d)" \
JUSTSESSIONS_TEST_TMUX_RUNTIME="$(./Scripts/Tmux/build-runtime.sh)" swift test --filter LiveCLIEvidence
```

Add `JUSTSESSIONS_LIVE_SSH_HOST=<host>` to also open a tab on an SSH host, such as the [test VM](ssh-testing.md): a login shell, and Claude Code if the host has it, with a settings folder of its own that the test removes afterwards.

## Live FSEvents check

The Files panel's tests report folder changes through a stand-in. The one test that waits for real FSEvents is opt-in, because `fseventsd` reports late on a busy Mac: with it at full CPU, a change took 15 seconds to arrive, and during a full `make test` more than 60. Run it after changing `FolderChangeWatcher`:

```sh
JUSTSESSIONS_LIVE_FSEVENTS=1 swift test --filter FolderChangeWatcherTests
```

## Performance measurements

Run these opt-in suites separately, with a release build, so their visible test windows do not compete for the main thread:

```sh
JUSTSESSIONS_PERF=1 swift test -c release --filter SidebarInteractionMeasurements
JUSTSESSIONS_PERF=1 swift test -c release --filter TerminalVisibilityMeasurements
JUSTSESSIONS_PERF=1 JUSTSESSIONS_PERF_SAMPLE_DIR=/tmp/engine-profiles swift test -c release --filter 'TerminalEngineMeasurements/(tuiRepaint|bulkStream|hiddenTabsRepaint)'
for round in 1 2 3; do
  for memory_case in ghostty swiftTerm swiftTerm10k swiftTermMetal; do
    JUSTSESSIONS_PERF=1 JUSTSESSIONS_PERF_MEMORY_CASE=$memory_case swift test -c release --filter TerminalEngineMeasurements/memory
  done
done
```

The sidebar suite records interaction time and main-thread heartbeat gaps at 300 and 2,000 sessions. The terminal suite replays continuous ANSI output through five or ten SwiftTerm views, comparing the original opacity-only behavior with inactive-output coalescing. It reports process CPU as a percentage of one core, taking the median of three runs; it starts no CLI sessions. These are controlled workloads, not battery-life measurements.

The engine suite runs the same output through a Ghostty tab, a SwiftTerm tab, and a SwiftTerm tab drawing with Metal (see [item 6](performance.md#6-terminal-drawing)), from a script on each tab's own pseudo-terminal: a TUI-style repaint, a 20 MB log stream, and the repaint with hidden tabs. It reports process and main-thread CPU, the longest main-thread gap, and frames drawn, as the median of three runs that alternate the engines. With `JUSTSESSIONS_PERF_SAMPLE_DIR` set, it also saves a `sample` profile of each engine's repaint there. Its memory test measures one case per process, since a second run in the same process reads too low, so the loop above runs each case three times. See [Performance](performance.md#terminal-engines-ghostty-and-swiftterm) for the method and results.

Discovery metadata is cached under the app's macOS Caches directory in `SessionSummaries`. The snapshots are versioned and disposable; each entry is checked against the source file's size, modification date, and inode before use. A missing, incompatible, or corrupt cache falls back to reading source files.

## Releases

### Curated release notes

`Sources/JustSessions/Resources/ReleaseNotes/releases.json` is the shared editorial history for Settings → About → Release notes,
the [website release notes](https://yangzichao.github.io/JustSessions/release-notes.html), GitHub release bodies, and Sparkle's update window.
Before tagging, add the version, release date (the publication day in America/Los_Angeles), a short title, and user-facing changes under
`new`, `improved`, or `fixed`. Keep newest versions first and include English and Simplified Chinese copy. Follow the required
[release-note writing standard and editorial review](release-notes.md): aim for 1–3 concrete bullets, with at most 5, and verify each claim
against the changes since the previous release. The initial history covers the published
1.0 releases; v1.0.7 repackaged the same source as v1.0.6.

Preview a version's GitHub Markdown and Sparkle HTML with:

```sh
python3 Scripts/ReleaseNotes/prepare_release_notes.py v1.0.9 --output-directory dist/release-notes
make website
```

The release workflow fails before signing if the tag has no curated entry or the copy fails the automated editorial checks. It publishes the rendered Markdown as the GitHub release body
and gives Sparkle a matching `JustSessions.html` beside `JustSessions.zip`, which `generate_appcast --embed-release-notes` embeds in the feed.
The native history is bundled and works offline; its website link opens newer notes. Adding entries triggers the independent website build, but the website lists only versions whose GitHub release is published;
after publishing, the release workflow redeploys it. Local website builds show every entry.
Historical GitHub release bodies are not changed by a source commit and need a separate publication when backfilling notes.

### Checks on pull requests

The `Checks` workflow runs on every pull request and every push to `main`, in four jobs:

- **Website, Workers, and scripts** (Linux): the tracked-files and release-note checks, `make website-check`, and the update feed and push relay Worker tests.
- **Lint, build, and launch**: `make build`, which lints first, then the launch check on the ad-hoc signed app and `make localization-check`.
- **Dead code**: `make dead-code-check` with Periphery from Homebrew.
- **Swift tests**: `make test` with the display kept awake.

GitHub's standard runners, macOS included, cost nothing for a public repository. The tests job runs on the same 3-vCPU runner as the release, where waits stretch and now and then time out (see [Signed publication](#signed-publication)), so a red tests job with only wait timeouts, in tests the pull request didn't touch, is worth one rerun before it is read as a failure. No job is a required check; local `make verify` on the final commit stays the requirement.

### Signed publication

App release Actions run for pushed version tags (`vX.Y.Z`). Website changes on `main` also run an independent website workflow, which can be triggered manually from `main`. Pull requests and pushes to `main` run the [Checks workflow](#checks-on-pull-requests); other branch pushes run none. Run `make verify` locally on the final commit before opening or updating a pull request, merging, pushing to `main`, or tagging a release; neither the Checks workflow nor the website Actions replace it. It runs the website tests and build, the traffic and [feedback](website.md#feedback) Worker tests, the [update feed Worker](update-checks.md) tests, Swift tests against bundled tmux, and localization checks, then builds the app and opens it with `Scripts/Release/check-app-launches.sh`. The check hides the resource bundles in `.build/release`, because SwiftPM's `Bundle.module` falls back to that absolute path on the build machine but not on users' Macs. Its launch disables tab restoration and overrides `remoteHosts` with an empty argument-domain list, so it does not start saved CLIs, refresh SSH hosts, or migrate their cached copies; the override does not change saved preferences.

Use the PR template to record the tested commit SHA, verification date, macOS and Swift versions, commands, results, and a concise log summary. Refresh the evidence after each PR update, including rebases and conflict resolution. Workflow changes also require local `actionlint`. Required checks must pass before merging or pushing; report the same evidence in the delivery summary for direct pushes to `main`. Repository merge rules must not require the retired `Test` or website CI checks.

The `Publish JustSessions release` workflow first validates the tag and website on Linux, then runs Swift tests and localization checks on macOS before Developer ID signing, notarization, and app publication. It does not deploy Pages itself; after publishing, it starts the website workflow so the release notes page lists the new version. App releases have no scheduled or manual triggers; use GitHub's rerun facility to retry a failed tag run. To update or redeploy the website independently, use the [website workflow](website.md#deployment-and-discovery). The tag sets the app version. Choose a new, unused semantic version for each release:

Before tagging user-facing changes, update the README, affected user guides, and concise homepage copy or guide links in the same change. Run `python3 Scripts/Website/build_site.py` to check capability claims against the app and validate the Pages artifact. After the signed installer is published, update any source-build availability notes that became part of the release. See [website maintenance](website.md).

```sh
# Replace vX.Y.Z with the next release version.
# Complete the editorial review, commit the notes, and check that exact commit.
make release-check RELEASE_TAG=vX.Y.Z
git tag vX.Y.Z
git push origin vX.Y.Z
```

Tag the exact commit that passed local `make verify`. The release workflow reruns the tests, checks localization, and runs the same launch check on the signed app before notarizing it. A test failure there is a warning on the run and doesn't stop the release: the 3-vCPU runner stalls for a minute or more now and then, which times out whichever tests are waiting (v1.4.5 needed three attempts, and v1.5.0 failed twice on waits it never touched). The localization and launch checks still stop it. Each release includes the notarized `JustSessions.dmg`, plus `appcast.xml` and the Sparkle-signed `JustSessions.zip` used for updates. Apps fetch that appcast through the update feed Worker, which counts checks per day; see [Counting update checks](update-checks.md). CI signing uses the repository secrets `APPLE_CERTIFICATE_P12_BASE64`, `APPLE_CERTIFICATE_PASSWORD`, `APPLE_NOTARY_KEY`, `APPLE_NOTARY_ISSUER_ID`, `APPLE_NOTARY_KEY_ID`, and `SPARKLE_EDDSA_PRIVATE_KEY`.

### iPhone app

The iPhone app has its own version and its own tags. Pushing a `phone-vX.Y.Z` tag runs the `Publish iPhone app` workflow, which the Mac workflow's `v*` filter does not match. The workflow runs `make phone-test` in the runner's first iPhone Simulator, archives the app, and uploads the build to App Store Connect. It runs on GitHub's `xcode-27` runner, whose default Xcode 27.1 builds with the iOS 27 SDK. From April 2027, App Store Connect refuses builds made with an older SDK; the 0.1.0 build came from `macos-latest` with Xcode 26.6 and drew the ITMS-90725 warning. The tag sets the version. The build number is the UTC upload time as `YYYYMMDD.HHMM`, so a rerun uploads a new build. `MARKETING_VERSION` in `PhoneApp/project.yml` names only development builds.

```sh
# Run make verify and make phone-test on the commit first.
git tag phone-vX.Y.Z
git push origin phone-vX.Y.Z
```

`make phone-upload PHONE_APP_VERSION=X.Y.Z` does the same archive and upload from a Mac, signed in through Xcode's account settings. Both paths need an active Apple Developer Program membership and the app record for `dev.zichaoyang.justsessions.phone` in App Store Connect.

Signing is automatic. The archive is signed with an Apple Development certificate, and the export re-signs it with Apple's cloud-managed distribution certificate. A fresh runner has no certificate, so the workflow imports the owner's Apple Development certificate into a temporary keychain first. The App Store Connect API key fetches the profiles and does the cloud signing. Give it the Admin role: forum reports say Developer and App Manager keys fail with "Cloud signing permission error" ([thread](https://developer.apple.com/forums/thread/698117)).

The workflow reads five repository secrets:

- `APP_STORE_CONNECT_API_KEY`: the text of the API key's `.p8` file.
- `APP_STORE_CONNECT_API_KEY_ID` and `APP_STORE_CONNECT_API_ISSUER_ID`: from App Store Connect → Users and Access → Integrations.
- `PHONE_DEVELOPMENT_CERTIFICATE_P12_BASE64` and `PHONE_DEVELOPMENT_CERTIFICATE_PASSWORD`: the Apple Development certificate and its private key, exported from Keychain Access as `.p12`. Export it again when the certificate expires.

An uploaded build appears in App Store Connect's TestFlight tab after processing. The app's Info.plist answers the export compliance question, as [Export compliance](phone-app-store.md#export-compliance) explains. The owner installs it from TestFlight as an internal tester, which needs no review, then picks the build on the version page and submits it for App Store review. The listing copy, privacy answers, and review notes are in [iPhone App Store listing](phone-app-store.md).
