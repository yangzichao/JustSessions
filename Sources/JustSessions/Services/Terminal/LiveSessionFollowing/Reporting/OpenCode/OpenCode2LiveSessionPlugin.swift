import Foundation

/// The OpenCode 2 TUI plugin that reports the session an OpenCode 2 CLI shows, and what it is doing, as
/// `OpenCodeLiveSessionPlugin` does for 1.x; see `LiveSessionReporting`. OpenCode 2 no longer reads
/// `OPENCODE_TUI_CONFIG`: it loads a TUI plugin from a directory whose `tui.js` exports `{ id, setup }`, named in the
/// `plugins` of its CLI configuration (`OpenCode2CLIConfiguration`). The plugin also branches a session: OpenCode 2's
/// TUI has no `--fork`, so a branch starts OpenCode 2 on its home screen with `branchFromSessionVariable`, and the
/// plugin forks that session through OpenCode's server and opens the fork, as the TUI's own `--fork` did.
enum OpenCode2LiveSessionPlugin {
    static let directoryName = "justsessions-live-session"
    static let entryFileName = "tui.js"
    static let branchFromSessionVariable = "JUSTSESSIONS_OPENCODE_BRANCH_FROM_SESSION"

    static let source = #"""
        // JustSessions starts OpenCode 2 with this TUI plugin and rewrites this file when the app changes it. It tells
        // the app which session this OpenCode shows, so the tab in the app follows /new and the sessions you open, and
        // whether OpenCode is working, waiting on you, or done with its turn. When you branch a session in the app, it
        // forks that session and opens the fork.
        \#(LiveSessionTmuxActivity.importTheJavascriptNeeds)
        import { mkdirSync, renameSync, rmSync, writeFileSync } from "node:fs";
        import { join } from "node:path";

        \#(LiveSessionTmuxActivity.javascript)

        const openTheForkOf = async (context, sessionId) => {
          try {
            const fork = await context.client.session.fork({ sessionID: sessionId });
            context.ui.router.navigate({ type: "session", sessionID: fork.id });
          } catch (error) {
            context.ui.toast.show({ variant: "error", message: `JustSessions couldn't branch ${sessionId}: ${error?.message ?? error}` });
          }
        };

        export default {
          id: "justsessions-live-session",
          setup: (context) => {
            const branchFromSessionId = process.env.\#(branchFromSessionVariable);
            // OpenCode sets a plugin up again in the same process when its file changes.
            delete process.env.\#(branchFromSessionVariable);
            if (branchFromSessionId) void openTheForkOf(context, branchFromSessionId);

            const directory = process.env.\#(LiveSessionReporting.reportsDirectoryVariable);
            if (!directory && !showInTmux) return;
            const reportFile = directory ? join(directory, `${process.pid}.json`) : undefined;
            const sessions = context.data.session;
            let reportedJSON;

            // Read as OpenCode's own session tabs read it: the top-level session and its subagents.
            const activity = (topLevelSessionId) => {
              const family = [topLevelSessionId, ...sessions.family(topLevelSessionId).filter((id) => id !== topLevelSessionId)];
              if (family.some((id) => (sessions.permission.list(id)?.length ?? 0) > 0)) return { activity: "waiting", waitingFor: "permission" };
              if (family.some((id) => (sessions.form.list(id)?.length ?? 0) > 0)) return { activity: "waiting", waitingFor: "question" };
              const isWorking = family.some(
                (id) => sessions.status(id) === "running" || sessions.pending.list(id).some((item) => item.type !== "synthetic"),
              );
              return { activity: isWorking ? "working" : "idle" };
            };

            const report = () => {
              const route = context.ui.router.current();
              const sessionId = route.type === "session" && route.sessionID !== "dummy" ? sessions.root(route.sessionID) : null;
              const sessionActivity = sessionId ? activity(sessionId) : {};
              showInTmux?.(sessionActivity.activity, sessionActivity.waitingFor);
              const json = JSON.stringify({ pid: process.pid, sessionId, ...sessionActivity });
              if (!reportFile || json === reportedJSON) return;
              try {
                mkdirSync(directory, { recursive: true });
                writeFileSync(`${reportFile}.partial`, json);
                renameSync(`${reportFile}.partial`, reportFile);
                reportedJSON = json;
              } catch {}
            };

            const changeEvents = ["session.status", "session.idle", "permission.asked", "permission.replied", "form.created", "form.replied", "form.cancelled"];
            const unsubscribers = changeEvents.map((type) => context.data.on(type, report));
            report();
            const timer = setInterval(report, 500);
            timer.unref?.();
            return () => {
              clearInterval(timer);
              for (const unsubscribe of unsubscribers) unsubscribe();
              if (!reportFile) return;
              try {
                rmSync(reportFile, { force: true });
              } catch {}
            };
          },
        };

        """#
}
