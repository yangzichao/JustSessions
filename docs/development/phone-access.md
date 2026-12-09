# Phone access

[Back to documentation](../README.md) · [Feature requirements](../requirements/README.md) · [Source layout](source-layout.md)

**Status:** version 1 is built, with open questions 1 to 3 answered as recommended: the Mac's phone server in `Sources/JustSessions/Services/PhoneAccess/`, the iPhone and iPad app in `PhoneApp/`, the shared protocol in `PhoneProtocol/`, and the relay in `Cloudflare/PushRelay/`. Its behavior is listed as [PHN](../requirements/phone/phone-access.md). Before release, the relay needs an APNs key and a deploy, and the iPhone app needs a real-device test and a TestFlight build. One change from this proposal: connections are encrypted in the app instead of with TLS, as [The Mac serves the phone from inside the app](#the-mac-serves-the-phone-from-inside-the-app) explains.

We propose a native iPhone app that pairs with the Mac by scanning a QR code and then works the Mac's running sessions over the local network, Tailscale, or the user's own VPN, with no JustSessions account. The phone shows which sessions wait for you, a chat view of each conversation, and the CLI's own terminal as a fallback, and it can send messages and the keys a CLI's menus need. Version 1 leaves out starting or resuming sessions, deleting anything, and sessions on SSH hosts. The main cost is one new service: a push relay on Cloudflare that forwards notifications the Mac encrypted for a paired phone, keeps none of them, and cannot read them.

## Context

A CLI that stops for your answer while you are away waits until you are back, because everything JustSessions shows lives on the Mac. Three problem cases show the gap, and one running example carries through the rest of this document: you start Claude Code on a refactor in a project, go to lunch, and ten minutes later it stops to ask whether it may run `git push`.

### Problem case 1: the question goes unseen

Today the Mac posts a notification (ACT-40) and the bell lists the session under **Waiting for you** (ACT-44). Both appear only on the Mac's screen. In the running example, Claude Code waits for the whole lunch.

### Problem case 2: answering from a phone breaks the Mac tab

A user can answer today only with a phone SSH app, Remote Login turned on, and the bundled tmux's full path to run `tmux -L justsessions attach`. The phone then becomes tmux's latest client, and tmux's default `window-size latest` shrinks the Mac tab to the phone's width, 54 columns in the prototype. Claude Code's permission menu also needs arrow keys and Escape, which a phone keyboard lacks.

### Problem case 3: the Mac is unreachable away from home

On cellular data the phone cannot reach a Mac behind a home router. The usual remedies are a relay run by the vendor or a VPN the user runs. PRD-02 rules out the first unless this proposal changes it.

### What exists today

The CLIs' own remote features cover part of these cases, as checked on this Mac on 13 October and 4 December 2026. Claude Code's Remote Control works, but it keeps the conversation on Anthropic's servers. Codex's enrolment failed with HTTP 403 because this account's ChatGPT workspace lacks access, OpenCode and Pi have no remote feature, and Antigravity's `--remote-control` and Kiro CLI are untested. So one CLI is confirmed to work, and it works only through its vendor's service.

Comparable tools already reach the phone: Claude Code, Orca, T3 Code, and VibeTunnel ship phone access, and cmux has an iPhone app in TestFlight. [Orca](https://github.com/stablyai/orca), an open-source agent workspace, ships the shape this proposal follows: a phone app pairs by QR code and connects over the same Wi-Fi or Tailscale without an account, and an Orca sign-in adds Orca's relay for connecting from anywhere. Where this design departs from Orca's code (commit `a8491d1f`), the section that makes the choice says so. How often a wait goes unanswered for long is unknown, because the app does not record it. [evidence: count of waits longer than 10 minutes, if the project wants it before approving.]

## Goals and non-goals

Goals 1 to 3 answer the three problem cases, goal 4 keeps PRD-02, and each says how you would see it met.

1. **See every wait.** The phone lists the sessions the bell lists, and a push reaches the phone when a session starts waiting. Met when the running example's question shows on a locked iPhone while the session's tab stays on screen at the unattended Mac (open question 3).
2. **Answer without breaking the Mac.** From the phone you read the conversation, send a message, and pick a menu option, and the Mac tab keeps its size. Met when the real-device checklist passes for all six CLIs.
3. **Connect with no JustSessions account.** The phone connects over the local network, Tailscale or Headscale, or the user's VPN, and switches between them by itself. Met when a session stays usable while the phone moves from Wi-Fi to cellular with Tailscale on.
4. **Keep content private.** Only the Mac and its paired phones can read session content; the push relay, Apple, and Tailscale cannot. Met when the relay's code and logs hold only ciphertext and push tokens.

These could have been goals, and version 1 leaves them out on purpose:

- **Starting new sessions or resuming closed ones.** The phone works the CLIs already running in the app's tmux server; starting one needs folder and flag choices that the Mac's New session sheet holds.
- **Deleting or archiving.** PRD-26 asks before any data change, and a phone tap is the easiest place to delete by mistake. Orca's phone can remove worktrees, delete files, and discard git changes; this one cannot.
- **Sessions on SSH hosts.** See [SSH hosts](#ssh-hosts).
- **Connecting from anywhere without a VPN.** That needs a relay that carries every byte of every session and holds a connection for each phone. Tailscale and VPNs already reach the Mac, so this design adds a JustSessions service only where the platform leaves no other way, which is push.
- **Android and waking a sleeping Mac.**

## Design

The design runs outside in: what you see on both devices, how data flows between them, then each part in turn (the Mac's phone server, pairing, finding the Mac, the chat view and input, the terminal view, the list of the Mac's tabs, and push), and last what happens when something fails.

### What you see

You pair once, then the phone opens on the sessions that wait for you. On the Mac, **Settings → Phone access** turns access on (it is off by default) and **Pair a phone** shows a QR code. You scan it with the JustSessions app on the iPhone, the Mac asks **Allow "iPhone" to use your sessions?**, and you click **Allow**. From then on the phone connects by itself whenever it can reach the Mac.

The phone's home screen lists the sessions that wait for you first, as the bell orders them. Each of these rows shows the CLI, the session's title, its project, its status, and why and for how long it waits. In the running example the top row reads "Claude Code · Refactor the tab model · JustSessions · waiting for permission · 10 min". Below them the phone repeats the Mac's open tabs, grouped by project in the Mac's colors, as [The phone mirrors the Mac's tabs](#the-phone-mirrors-the-macs-tabs) describes. On an iPad the list stays in a sidebar, and the session you open fills the rest of the screen.

Opening a session shows the chat view by default and a **Terminal** tab beside it. The chat view shows your messages, the agent's replies as Markdown, and tool calls as one-line entries. Below it sit a compose box and a row of quick keys: Esc, ↑, ↓, ⏎, Tab, ⇧Tab, and ^C. When the session waits, the chat ends with a screen card that shows the bottom of the CLI's screen. In the running example the chat ends with the pending `git push` call, and the card shows Claude Code's permission menu; you tap ↓ to move to "Yes", tap ⏎, and the card updates. Typing a follow-up and tapping send delivers it to the CLI as if you had typed it on the Mac.

The **Terminal** tab shows the CLI's own interface, drawn by SwiftTerm, the engine the Mac app already uses. It shows the Mac tab's full width scaled to the screen, and you use it when the screen card is not enough, such as for a long menu or a full-screen view. It accepts the phone keyboard and the same quick keys.

The phone looks like the Mac app in its default JustSessions theme, light or dark as the device is set: the same warm surfaces, Ink for primary buttons and switches, each CLI's icon on its tinted badge, and the terminal's colors. Both apps take these colors from the `Appearance/` package, so a change to the theme reaches both (PHN-36). The phone keeps iOS's layout: a grouped list, a sidebar on iPad, and system navigation.

The phone shows one of these states at the top of every screen:

| State | What the phone shows |
| --- | --- |
| Not paired | "Open JustSessions on your Mac, then Settings → Phone access → Pair a phone." |
| Connecting | The Mac's name and a spinner while it tries each route. |
| Connected | "Wi-Fi", "Tailscale", or the VPN host name, beside the Mac's name. |
| Can't reach the Mac | A checklist: same Wi-Fi or Tailscale on, the Mac awake, phone access on, local network permission given. |
| Not trusted any more | "This Mac removed this phone, or was reset. Pair again." |
| No sessions | "No CLIs are running on <Mac>." |
| Session ended | The chat stays readable; the compose box and keys are disabled. |
| View only | The compose box and keys are hidden; "This phone can only view. Change it on your Mac." |

On the Mac, the **Phone access** page lists each paired phone with its name, when it last connected and over which route, a **Can type** switch, and **Remove**, which asks first (PRD-26). The pairing code lists the addresses the phone can use: the local network addresses, then the Tailscale address when Tailscale runs. A VPN that gives the Mac an address of its own adds it to that list.

### How it flows

The Mac app itself serves the phone, so the phone sees exactly the sessions, titles, and waits the Mac shows. The diagram marks each part new, changed, or untouched, and each dashed line crosses a trust boundary.

```text
 iPhone app (new)                              JustSessions on the Mac
 ┌────────────────────────┐                   ┌──────────────────────────────────────────┐
 │ sessions · chat ·      │ - encrypted - - - │ phone server (new)                       │
 │ terminal · quick keys  │   Mac key, device │   session list  ◄── sidebar, bell (untouched)
 │                        │   token; LAN,     │   chat          ◄── conversation reader (untouched)
 │ notification extension │   Tailscale, VPN  │   input         ──► tmux paste-buffer, send-keys
 │ decrypts each push     │                   │   terminal      ──► tmux attach -f ignore-size
 └───────────▲────────────┘                   │   push          ◄── attention tracker (changed)
             │                                └───────────────┬──────────────────────────┘
        Apple APNs                                            │
             │                                                │
 ┌───────────┴────────────┐ - ciphertext + push token - - - - ┘
 │ push relay (new,       │
 │ Cloudflare Worker)     │
 └────────────────────────┘
```

Three boundaries matter. First, session content crosses the network only between the Mac and a paired phone, encrypted with keys that only a phone holding the Mac's public key from the QR code can derive. Second, the relay receives a push token and a ciphertext it has no key for. Third, Apple sees the push token, the time, and the payload's size, and Tailscale's coordination server sees which devices are online; neither sees content.

### The Mac serves the phone from inside the app

A new phone server in the Mac app listens for the phone while **Phone access** is on and closes when it is turned off; Orca similarly keeps its server on 127.0.0.1 until its pairing QR code is shown. The server listens on TCP port 47800 on every network interface, because the phone may arrive over Wi-Fi, Tailscale, or a VPN. IANA has not assigned port 47800, and a fixed port lets a VPN or firewall rule name it. The server also advertises itself over Bonjour as `_justsessions._tcp` so the phone finds it on the local network.

Every connection is encrypted by the app, as Orca's are, inside a plain WebSocket. The Mac makes an X25519 key pair the first time access is turned on and keeps it in a file only the user can read, and the QR code carries its public key. The phone sends a fresh public key and a random nonce as the first text message, and the Mac answers with a fresh key and a nonce of its own. Both sides then derive two ChaCha20-Poly1305 keys, one per direction, with HKDF-SHA256 over two X25519 results: the phone's fresh key with the Mac's long-term key, which proves the Mac, and the two fresh keys, which keeps recorded traffic safe if the Mac's key leaks later. Every later message is a binary frame sealed with its sequence number as the nonce, so a replayed, reordered, or changed frame closes the connection. This proposal first chose TLS with a pinned self-signed certificate, but on macOS 14 a self-signed TLS identity has to go through the Keychain, while CryptoKit gives the same protection with no Keychain item. Then the phone must present a device token before the server answers anything. A connection that sends neither a valid token nor a pairing code within 10 seconds is closed; the handshake and first message take under a second on a working route, so 10 seconds leaves room for a slow cellular path. [verify: whether the macOS firewall or local network privacy prompts the signed app before it can listen and advertise.]

The phone talks to the server with frames over that connection. A frame's first byte says whether it holds a JSON message or terminal bytes. A control connection carries the messages, and each open terminal gets a connection of its own for raw bytes. A session's ID is its tmux session name. These are the control messages:

```json
→ {"type": "hello", "hello": {"deviceID": "…", "token": "…", "appVersion": "1.0", "push": {"deviceToken": "…", "environment": "production"}}}
← {"type": "welcome", "welcome": {"macName": "…", "canType": true, "endpoints": ["192.168.1.20", "100.101.102.103"]}}
← {"type": "sessions", "sessions": [{"id": "justsessions-claude-1f75…", "toolName": "Claude Code", "title": "Refactor the tab model",
     "projectName": "JustSessions", "status": "waiting", "wait": {"reason": "Run git push?", "since": "2026-12-07T12:10:00Z"}}]}
→ {"type": "followTranscript", "sessionID": "justsessions-claude-1f75…"}
← {"type": "transcript", "sessionID": "justsessions-claude-1f75…", "messages": [{"role": "assistant", "text": "…"}]}
← {"type": "screen", "sessionID": "justsessions-claude-1f75…", "lines": ["❯ 1. Yes", "  2. No"]}
→ {"type": "sendText", "sessionID": "justsessions-claude-1f75…", "text": "Yes, push it."}
→ {"type": "sendKey", "sessionID": "justsessions-claude-1f75…", "key": "down"}
```

The server pushes a new `sessions` message whenever the list or a status changes, so the phone never polls. The message types live in one Swift package that the Mac app and the iPhone app both build, so a change to the protocol changes both sides in the same pull request.

### Pairing gives each phone its own revocable token

Pairing proves the phone was in front of the Mac, then hands it a secret only that phone holds. The QR code is a link with six fields:

```text
justsessions://pair?v=1&mac=Zichao%27s%20MacBook%20Pro&port=47800
  &addrs=192.168.1.20,100.101.102.103&pk=<Mac's X25519 public key, base64url>&code=<128-bit one-time code>
```

The phone connects to one of the addresses, runs the handshake against the key in `pk`, and sends the code with its device name. The code works once and expires after 5 minutes; 5 minutes leaves time to unlock the phone and open the app, and a photo of the code is useless after that. A 128-bit code cannot be guessed over the network. The Phone access page then shows **“iPhone” wants to use this Mac** with **Allow** and **Deny**, so a QR code that leaked in a screenshot still needs a click at the Mac. Orca puts the device token itself in its QR code, valid for 10 minutes, and shows a notice with **Revoke** after the phone connects; the code and the question here cost one click and keep a photo of the QR code from granting access.

After **Allow**, the Mac sends the phone three things: a device ID, a device token of 256 random bits, and a push key of 256 random bits for encrypting that phone's notifications. The Mac keeps the token's SHA-256 hash, never the token, with the device's name, its **Can type** setting, and its push token, as Zellij keeps its web tokens. The push key is kept beside the hash, in a file only the user can read under Application Support. The phone keeps all three in its Keychain, readable after first unlock so that its notification extension can decrypt while the phone is locked.

**Remove** on the Mac deletes the device's record and closes its live connections at once, as Zellij does. **Unpair** on a connected phone sends an `unpair` message that does the same on the Mac; a phone that unpairs while it cannot reach the Mac tells the user to remove it there. Turning **Can type** off makes the server refuse text, keys, and terminal input from that phone.

### The phone tries every route and keeps the first that answers

The phone needs no setting to pick a route, because it tries all of them and the handshake decides: only the Mac holding the key from the QR code can answer. It keeps a list of candidate addresses: the Bonjour service on the current network, the addresses from the QR code, and the addresses the Mac sent in its last `welcome`. The `welcome` list keeps the phone current when the Mac's address changes or Tailscale starts after pairing.

On each connect the phone opens a connection to each candidate, 250 ms apart as Happy Eyeballs (RFC 8305) staggers its attempts, and keeps the first whose handshake succeeds. It starts over when iOS reports a network change or the connection drops, waiting 0.5, 1, 2, 4, 8, 15, 30, then 60 seconds between rounds and every 90 seconds after 12 rounds, the schedule Orca uses. Orca puts one address in its QR code and never moves between the local network and Tailscale by itself; racing every route costs a few extra connection attempts, and the owner chose it so the phone moves between routes with no setting. In the running example, the phone at lunch finds no Bonjour service and no answer on 192.168.1.20, and connects over 100.101.102.103 through Tailscale.

The same handshake and token run on every route, so the server needs no Tailscale identity headers and no `tailscale serve` entry. The cost is that the phone must reach the Mac's address directly: Tailscale or a VPN on both devices is the user's job, and the app says so in the "Can't reach the Mac" checklist.

### The chat view reads the conversation; input goes through tmux

The chat view shows what the Mac's conversation reader already parses, so it needs no new parser. For a session the phone follows, the server reads the latest page with the reader the Mac's preview uses (`TranscriptPageSource`), limited to 200 entries and 2 MB, and sends its messages. The page reader indexes a file once and then reads only its end; the prototype, which parsed whole files for 22 running sessions, 3.3 GB in total, timed out. [estimate: time the latest page on the largest single transcript.] The server reads the page again when the session file's size or modification time changes, checked once a second while a phone follows it, the same interval as the Claude Code activity relay (SSH-90), and at least every 5 seconds for CLIs that keep their sessions in a database.

The screen card covers what a session file lacks: a pending menu's options exist only on the CLI's screen. While a session waits, and for 5 seconds after the phone sends input, the server reads the bottom 15 lines of its screen with `tmux capture-pane -p` once a second and sends them when they change. [estimate: 15 lines holds the tallest permission menu; measure each CLI's in milestone 3.]

A message from the compose box reaches the CLI as a paste followed by Return. The server loads the text into a tmux buffer and pastes it with `paste-buffer -p`, which wraps it in bracketed-paste codes when the CLI asked for them, so a newline inside the message stays a newline. It then sends Return as a separate key 150 ms later. [verify: the delay each CLI needs, in milestone 2.] The text goes through the phone's own keyboard first, so the Chinese input method and dictation work as in any iPhone app.

Each quick key maps to a tmux key name the server sends with `send-keys`, and each exists for a reason a CLI gives:

- **Esc** cancels a menu or interrupts Claude Code's turn.
- **↑ and ↓** move through permission and selection menus.
- **⏎** confirms a menu choice.
- **Tab and ⇧Tab** complete, and ⇧Tab cycles Claude Code's modes.
- **^C** interrupts a CLI.

### The terminal view is a second tmux client that never resizes the Mac tab

Each open terminal on the phone is its own tmux client, so the Mac tab keeps running untouched. The server starts `tmux -L justsessions attach-session -f ignore-size -t <session>` in a pseudo-terminal, sends its output to the phone, and writes the phone's keys into it. With `ignore-size`, tmux leaves the client out when it sizes the window, so the Mac tab keeps its width (checked on the bundled tmux 3.7c). When no Mac tab has the session open, the phone attaches without the flag and the window takes the phone's size. The server checks the other clients every second and sets or clears the flag on the phone's client with `refresh-client -f`, so a Mac tab that opens later gets its width back. When the connection drops, the phone attaches again and tmux redraws the whole screen, so nothing is replayed.

The phone's client takes the window's size while the Mac tab is attached, the Mac sends that size in a `terminalSize` message whenever it changes, and the phone draws it scaled down to the screen's width, with pinch to zoom and drag to pan, as Orca's desktop mode does. When no Mac client is attached, as after closing a tab with **Keep running**, the client takes the phone's size and the window follows it. The price is small text: a Mac tab 160 columns wide fits a 390-point-wide screen only at about 2.4 points per column, so reading on the phone is the chat view's job, and the terminal is for menus and moments the chat view cannot cover. [verify: SwiftTerm on iOS draws at a scale, or the view needs a transform.]

### The phone mirrors the Mac's tabs

The phone's list follows the Mac's **Open tabs** list (SBL-48), as the Mac follows Chrome's tab model (PRD-25), so a session sits in the same place on both. With every session list, the Mac sends each window's tabs in tab order, grouped by project, with the group's color index, SSH host, each tab's CLI, title, and status, and the tab the window shows (PHN-11). The phone draws **Waiting for you** first, then the groups, then **Not in a tab** for sessions in tmux with no tab (PHN-37). It titles each window only when the Mac has more than one, and it rings the tab each window shows.

Tabs the phone can't open stay in their place, dimmed, with the reason (PHN-38). The phone opens only CLI sessions in this Mac's tmux, so it can't open a plain terminal, a tab on an SSH host, a tab whose CLI has not started, or an ended tab. Leaving them out would make the phone's groups differ from the Mac's, and the user would have to find a session again in a shorter list.

Switching sessions follows Chrome for iOS. On an iPhone, a header above the session swipes to the next or previous session in the Mac's tab order, and a count button returns to the list, as Chrome's toolbar swipe and tab count button do (PHN-40). Chrome for iPad shows a tab strip only at regular width, and the phone app does the same, drawing the Mac's tab bar above the session (PHN-41). The header and the strip sit outside the session view, so switching keeps the strip's scroll position and the **Chat** or **Terminal** choice.

The tabs travel as an optional `tabs` key on the existing `sessions` message, and the protocol version stays 1. The handshake checks the version exactly, so a new version would refuse every phone running 0.1.0. A 0.1.0 phone ignores the key, because its decoder skips keys it does not know. A newer phone that gets no `tabs` key, or one it can't read, such as one with a status added later, shows the plain **Waiting for you** and **Running** list.

### Push goes through a relay that cannot read it

A push needs Apple's push service, and Apple accepts a push only from a server that holds the developer account's APNs key, which cannot ship inside the Mac app, so a relay is unavoidable. The relay is a Cloudflare Worker in `Cloudflare/PushRelay/`, beside the Workers this repository already deploys. It holds the APNs key, keeps nothing, and turns off persisted Workers logs, as the update feed Worker does.

A push starts at the same moments a Mac notification does, from the attention tracker (ACT-43), and follows the kinds Settings → Notifications turns off. It also starts for a tab on screen when nobody is at the Mac, by the rule open question 3 settles. For each paired phone with a push token, the Mac encrypts the notification's title (at most 80 characters), body (at most 180 characters), and session ID with that phone's push key, using ChaCha20-Poly1305 with a random nonce. It posts the ciphertext and the push token to the relay:

```json
POST /v1/push   {"pushToken": "…", "environment": "production", "ciphertext": "<base64>"}
```

The relay sends Apple an alert with a fixed placeholder text, "A session needs you", the ciphertext, and `mutable-content: 1`. On the phone, the notification extension decrypts the ciphertext with the push key and replaces the placeholder with the real title and body, and tapping the notification opens that session. The payload stays far below Apple's 4 KB limit: 260 characters of UTF-8 are at most 780 bytes, about 1.1 KB after encryption and base64.

Orca's push gateway, which also works without a sign-in, proves each desktop by its keys and keeps a database of registrations; this relay keeps no database, so it relies on push tokens staying secret and on a rate limit. The relay limits each push token to 60 pushes a minute, using Cloudflare's rate limiting, so a leaked push token cannot be flooded. Ten sessions that finish in the same minute send ten pushes, so 60 leaves six times that. A push token is seen only by the Mac, the phone, Apple, and the relay while it forwards, but a junk push would still show the placeholder text, because an extension cannot drop a notification without an entitlement Apple grants case by case. [verify: Cloudflare's rate limiting on the plan in use.]

The relay is the riskiest part, because Apple requires HTTP/2 and Cloudflare does not document that a Worker's outgoing requests use it. Developers report that it works in production. Milestone 1 tests it with a real iPhone before anything else is built. If a Worker cannot reach Apple, the same relay runs as a small container, on Cloudflare Containers or another host; it still keeps nothing, so PRD-02 still holds.

### The Mac must stay awake

The phone reaches nothing while the Mac sleeps, so while **Phone access** is on the Mac holds a power assertion that stops idle sleep, as VibeTunnel does; open question 4 asks whether to hold it on battery too. A switch on the Phone access page turns this off. Closing a MacBook's lid still sleeps it unless an external display is attached; the phone then shows "Can't reach the Mac", and no push arrives, because the Mac sends them.

### What happens when something fails

Each failure below leaves the Mac's sessions running, because the phone only attaches to them.

| Failure | What the user sees | Recovery |
| --- | --- | --- |
| The Mac sleeps, is off, or the lid is closed | "Can't reach the Mac", no pushes | Wake the Mac; the phone reconnects on its own. |
| JustSessions is not running on the Mac | "Can't reach the Mac", no pushes | Open the app; **Launch JustSessions at login** (SET-21) keeps it running. |
| The phone is on cellular without Tailscale or a VPN | "Can't reach the Mac" with the Tailscale hint | Turn Tailscale on, or join the Mac's Wi-Fi. |
| iOS local network permission was denied | "Can't reach the Mac" naming the permission | A button opens the app's iOS settings. |
| The Mac removed the phone, or its key changed | "Not trusted any more" | Pair again. |
| The session's CLI exits while open | "Session ended"; the chat stays readable | Go back to the list. |
| `tmux attach` fails | The terminal tab shows the error; the chat view keeps working | Retry, or use the chat view. |
| The push relay or Apple is down | No pushes; the app works when opened | None needed; pushes resume with the service. |
| The phone's push token changes | Pushes stop until the next connection | The phone sends its new token in every `hello`. |
| Two phones type into one session | Both inputs reach the CLI in arrival order | None; the same as two people at one keyboard. |

## Alternatives considered

Each alternative below does something well, and each fails a problem case, a rule, or, for alternatives 7 and 8 about the list of the Mac's tabs, the reader of a small screen.

### Alternative 1: do nothing and point to the CLIs' remote features

This costs nothing and gives Claude Code users a polished app today. But only Claude Code is confirmed to work on this Mac, so it fails problem cases 1 and 2 for the other CLIs. It also keeps the conversation on Anthropic's servers.

### Alternative 2: a web app served by the Mac

A web app needs no App Store and works on any phone. But iOS Safari rejects a self-signed certificate outright, so on the local network the user would have to install a certificate profile and turn on full trust by hand. The local and Tailscale addresses are also two web origins, so the user would pair twice and the app could not switch routes, which fails problem case 3. Web push under such a certificate is untested. A web app served only over Tailscale, through `tailscale serve`, would get a trusted certificate and one origin, but it drops the local-network and VPN routes the owner wants, needs the user to turn on HTTPS certificates in their tailnet, and gets web push only after the user adds it to the Home Screen.

### Alternative 3: our own session relay, as Orca's signed-in mode does

A relay reaches the Mac from anywhere with no VPN, which solves problem case 3 best, and with end-to-end encryption and pairing keys it would need no account either. But it carries every byte of every session and holds an open connection for each phone, a running service the project would have to keep up, while Tailscale and VPNs already solve the case. The project decided on 4 December 2026 to use only routes that need no JustSessions registration, and PRD-02 now allows a JustSessions service only for push, which Apple leaves no other way to do.

### Alternative 4: a phone SSH app attaching to tmux

Blink or Termius with `tmux attach` needs nothing built, and both add a row of extra keys. But the phone client resizes the Mac tab unless the user knows `-f ignore-size`, the user must turn on Remote Login, which opens a full shell to the phone, and nothing tells the user a session waits, so it fails problem case 1.

### Alternative 5: a terminal-only phone app

Mirroring the terminal, as cmux and VibeTunnel do, works for any CLI with no parsing. But a CLI's interface at the Mac's width is hard to read on a 6-inch screen, and the prototype's SwiftTerm view spaced Chinese text widely. The chat view reuses the reader the Mac app already maintains, so it adds little cost; the terminal stays as the fallback.

### Alternative 6: only the push relay, with a phone SSH app for answering

This would solve problem case 1 with the smallest build. But Apple delivers a push only to the app its bundle identifier names, so a relay cannot push to Blink or Termius, and push alone still needs an iPhone app of our own. Once that app exists, the session list and chat view add the Mac's phone server and two screens, and they spare the user Remote Login and the `-f ignore-size` flag that alternative 4 needs.

### Alternative 7: a tab grid, as Chrome for iOS shows

Chrome's grid of page thumbnails works because pictures tell web pages apart. A CLI session's thumbnail is a screen of small text, so a grid tells sessions apart only by title, and it spends most of each card on the thumbnail. Every comparable phone app checked in December 2026, Happy, Orca, Codex, Cursor, Claude, and Termius, lists sessions vertically with the ones that need you first.

### Alternative 8: a tab strip on the iPhone

A strip like the Mac's tab bar shows two or three tabs at an iPhone's width. Orca shipped a tab strip in its phone app and replaced it with a list (Orca issue #49979). Its users also asked for fewer taps to switch sessions (#45134) and for the phone to follow the tab the desktop shows (#59203). The swiping header switches in one gesture, and the ring marks the tab the Mac shows.

## Cross-cutting concerns

### Privacy and security

Session content leaves the Mac only for paired phones, encrypted with keys only that phone can derive. The push relay receives push tokens, ciphertext, and the Mac's IP address, and keeps none of them. Apple receives push tokens, times, and payload sizes. Tailscale's coordination server, when the user runs Tailscale, sees device names and online times.

The new risk is a listening port on the local network. A device on the same Wi-Fi can open a connection, but it gets no answer without a device token or a live pairing code, and the connection closes after 10 seconds. A lost phone is cut off by **Remove** on the Mac.

A paired phone that can type has the power of a person at the Mac's keyboard in those sessions. It can approve a command a CLI asks about, or ask a CLI to run anything the CLI's own permission settings allow. It cannot open a shell, because the phone lists CLI sessions only, never the app's plain terminals, and it cannot start, resume, or delete sessions. So **Can type** is on by default, because answering is the point, and the phone app asks for Face ID or the passcode each time it opens after the phone was locked, also on by default, so an unlocked phone left on a table does not drive the Mac's CLIs.

### Cost

The project pays no new fees, because the Apple Developer Program membership already signs the Mac app and Cloudflare's free plan allows 100,000 Worker requests a day. The build is about five weeks of one person's work, split by milestone in the [plan](#plan). Contributors also pay ongoing costs: `make verify` gets slower when they change the phone app or the shared protocol, and the iPhone app adds a second release flow.

### Rules this changes

This pull request changes PRD-02 so it names the push relay as the only JustSessions service allowed on a data path. The work changes these later, each in the pull request that ships the behavior:

- **PRD-05:** Sparkle stays the Mac app's only update path; the iPhone app updates through the App Store.
- **PRD-06:** the iPhone app's bundle identifier (open question 2).
- **PRD-07:** the iPhone app is localized in English and Simplified Chinese too.
- **PRD-26:** the phone offers no deletion.
- **A new requirements area, `PHN`,** for phone behavior, added to the [requirements index](../requirements/README.md).
- **[Session storage and privacy](../guides/session-storage.md)** says what phone access sends and where.
- **[AGENTS.md](../../AGENTS.md):** `make verify` builds the iPhone app only when `PhoneApp/` or the shared protocol changes, as Orca's CI runs its mobile checks only for mobile paths.
- **[Source layout](source-layout.md)** gains the phone server, `PhoneApp/`, and `Cloudflare/PushRelay/`.

### SSH hosts

Version 1 serves only sessions on this Mac, and the phone shows an SSH host's tabs dimmed in their groups. A later version can serve SSH hosts' sessions through the Mac: the Mac would attach to the host's tmux over its existing SSH connection and read the host's transcripts from the copy it already keeps. The phone would never hold SSH keys.

### How success is measured

Success is measured in three ways. First, push latency: 90% of 40 pushes, 20 on Wi-Fi and 20 on cellular, reach the phone's lock screen within 10 seconds of the Mac's notification. A wait in the running example lasts minutes, so 10 seconds is small beside it. Second, a real-device checklist on all six CLIs, with disposable sessions: send a message, answer a permission menu with the quick keys, interrupt a turn, and confirm the Mac tab's size did not change. Third, privacy: `wrangler tail` during milestone 5 shows no title or body text.

## Rollout and rollback

Phone access ships off by default behind its Settings switch. Turning it off closes the listener, stops the Bonjour advertisement, ends every phone connection and terminal client, and releases the power assertion. Paired phones stay listed until **Remove…** deletes each one's record.

Each `phone-v*` tag uploads an iPhone build to App Store Connect, as [iPhone app releases](build-and-release.md#iphone-app) describes. The owner installs it from TestFlight as an internal tester, then submits it for App Store review. Version 0.1.0 goes straight to the App Store without outside testers, by the owner's decision on December 8, 2026. The relay deploys from `Cloudflare/PushRelay/` with `make push-relay-deploy`, and taking it down only stops pushes; the app keeps working when opened. Its APNs key is two Worker secrets, set there with `wrangler secret put APNS_PRIVATE_KEY` (the `.p8` file's text) and `wrangler secret put APNS_KEY_ID`; they are never committed.

## Plan

Each milestone can land and be checked alone, and the riskiest comes first. The durations are estimates scaled from the prototype, which took one day for a list, chat view, and terminal over the Mac's own loopback address.

1. **Push relay probe**, 1 day. A Worker sends pushes through Apple to the owner's iPhone. Done when the banner appears and 10 pushes show the 10-second target is reachable.
2. **Mac phone server**, 1 week, behind a hidden setting: encryption, pairing, the device list, sessions, the chat feed, input, and terminal clients. Done when tests and a scripted client pass on the protocol, as the prototype's probe did.
3. **iPhone app on the local network**, 2 weeks: pairing, the list, the chat view, compose, quick keys, and the terminal. Done when the real-device checklist passes for all six CLIs.
4. **Routes**, 3 days: Tailscale, other addresses, switching, and the "Can't reach the Mac" checklist. Done when a session survives a move from Wi-Fi to cellular with Tailscale on.
5. **Push end to end** with the notification extension, 3 days. Done when a locked phone shows the real title, the 40-push latency target holds, and `wrangler tail` shows no plain text.
6. **Settings page, localization, and TestFlight**, 1 week. Done when the owner installs from TestFlight and pairs from scratch.

## Open questions

Before work starts:

1. **Version 1 works only sessions already running on this Mac.** Recommended: yes. The phone server then needs only the app's tmux server and reader; starting or resuming a session needs the New session sheet's choices on a phone.
2. **The iPhone app's bundle identifier.** Recommended: `dev.zichaoyang.justsessions.phone`, beside the Mac app's (PRD-06). It cannot change once the App Store record exists.
3. **Push when the session's tab is on screen but nobody is at the Mac.** The Mac stays quiet for a visible tab (ACT-41), which would also silence the phone, and goal 1's check depends on the answer. Recommended: push anyway when the Mac's screen is locked or it has had no keyboard or mouse input for 60 seconds, as Orca's "only when desktop away" setting checks idle time and screen lock. The 60 seconds is an estimate of how long a person reading the screen goes without touching anything.

During implementation:

4. **Keep the Mac awake by default.** Recommended: on while phone access is on and the Mac is on power, because idle sleep on battery protects the battery more than it costs a missed push. Orca's keep-awake setting is off by default and follows running agents, not phone connections.
5. **The minimum iOS version.** Recommended: iOS 17, which the prototype used for SwiftUI's Observation. It leaves out the iPhone X and older; Orca supports iOS 16.
6. **A "Fit to phone" button in the terminal view** that resizes the Mac tab to the phone while it shows, as Orca's automatic mode and Zellij do. Recommended: not in version 1, because the chat view covers reading and the scaled view covers menus.
7. **Finished turns in Waiting for you.** The Mac's bell also lists a turn that finished unseen, and the phone's **Waiting for you** lists only sessions that need input. Recommended: keep it so until the phone can mark a turn seen, because a finished turn the phone can't clear would stay listed until someone looks on the Mac.
