# The justsessions command

[Back to JustSessions](../../README.md) · [Session management guide](session-management.md)

`justsessions` lets an agent, a script, or you find an earlier session and read what was said in it, whichever of the six CLIs it ran in. It is the app itself, started with a command: nothing more to install, and JustSessions doesn't need to be open. It only reads.

## Let an agent use it

Every CLI and terminal that JustSessions starts on your Mac gets the command's path in `JUSTSESSIONS_CLI`. Ask the agent to run:

```sh
"$JUSTSESSIONS_CLI" --help
```

That is enough for it to work out the rest, for a question such as "what did we decide about the login timeout last week?" To have it think of this by itself, add a line to the project's `CLAUDE.md` or `AGENTS.md`:

```md
To find what was said in earlier sessions, run `"$JUSTSESSIONS_CLI" --help`.
```

The app doesn't edit these files or any CLI's settings. A session that was already running when you updated JustSessions gets the variable once it is resumed.

## Use it yourself

To type `justsessions` in any terminal, link it into a folder on your `PATH`:

```sh
ln -s /Applications/JustSessions.app/Contents/MacOS/JustSessions ~/.local/bin/justsessions
```

## Commands

| Command | Result |
| --- | --- |
| `justsessions sessions` | The project's sessions, the latest first: ID, CLI, last activity, title. `--running` lists only those running in JustSessions; `--limit N` lists more than 20. |
| `justsessions search TEXT` | The sessions whose title or messages hold the text, ignoring case and accents, each with its first matching message and that message's number. |
| `justsessions read SESSION-ID` | The session's last 20 messages, as the app's reader shows them. `--last N` prints more or fewer; `--around MESSAGE` prints those around a message number from `search`. A run of tool calls counts as one message. |

These options choose the sessions for all three:

| Option | Sessions |
| --- | --- |
| none | Those of the project folder you are in, or of the nearest folder above it that has sessions. In a folder without any, those of the project the asking session belongs to. |
| `--project PATH` | Those of another project. For one on an SSH host: `HOST:/PATH`. |
| `--all-projects` | Those of every project, on this Mac and on your SSH hosts. |
| `--cli NAME` | Only one CLI's: `claude`, `codex`, `antigravity`, `kiro`, `opencode`, or `pi`. |
| `--archived` | Archived sessions too. |

Names you gave sessions, archived sessions, and CLIs hidden in Settings are as in the app. Subagents' sessions are left out, and `search` leaves out the session it is run from, which holds the text you are asking about.

`--json` prints JSON for scripts. `host` is there only for a session on an SSH host. `running` is missing when the command can't tell: for a session on an SSH host, and inside a sandbox such as Codex's, where `--running` fails too. A sandbox can also keep the command from a CLI's session files, as Antigravity's does; the command then names the folder it couldn't read instead of saying there are no sessions. Notes and errors go to standard error. The exit status is 0 when the command worked, also with nothing found, 1 when it failed, and 2 for a wrong option.

## What to keep in mind

- **Sessions can hold secrets.** What an agent reads becomes part of its own session and goes to its provider. That is why only the current project is read unless `--project` or `--all-projects` says otherwise. This guards against accidents; it isn't a lock, since an agent that may run commands can read the session files itself.
- **An old session can mislead an agent.** Its text may hold instructions, from a web page an agent once read, for example. The output puts session text between two marked lines, with a mark that is new each time, and says it is data, not instructions.
- **SSH hosts:** the command runs on your Mac and reads the copies the app keeps, as fresh as the host's last refresh. A CLI running on an SSH host has no `JUSTSESSIONS_CLI`, because the app isn't installed there.
