# Phone access

[Back to requirements](../README.md) · [Design](../../development/phone-access.md)

## On the Mac

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| PHN-01 | Settings → Phone access is off by default. While it is on, the app listens on TCP port 47800 on every interface and advertises `_justsessions._tcp` over Bonjour, with the first 8 bytes of the SHA-256 of the Mac's public key in the `id` record. While it is off, the app listens on nothing. | [design](../../development/phone-access.md) | `PhoneAccessConnectionTests`, `AppBundleInfoContractTests` |
| PHN-02 | **Show Code** shows a QR code with the Mac's name, port, addresses, public key, and a one-time 128-bit code that works for 5 minutes. The first phone to present the code uses it up. That phone is named on the page with **Allow** and **Deny**; nothing pairs without **Allow**, and no answer within 60 seconds is **Deny**. | [design](../../development/phone-access.md) | `PhonePairingTests`, `PhonePairingLinkTests` |
| PHN-03 | Each paired phone has its own 256-bit token. The Mac keeps only the token's SHA-256, with the phone's push key, in a file only the user can read under Application Support. **Remove…** asks first, then disconnects the phone at once. A phone that unpairs while connected removes itself from the Mac the same way. With **Can type** off, the Mac refuses the phone's text, keys, and terminal input. | [design](../../development/phone-access.md) | `PhonePairingTests`, `PairedPhoneFileTests`, `PhoneUnpairTests` |
| PHN-04 | Every connection is encrypted in the app: X25519 with the Mac's static key and fresh keys on both sides, HKDF-SHA256, then ChaCha20-Poly1305 frames numbered in order. A replayed, reordered, or changed frame closes the connection, and so does a connection whose phone has not sent its hello or pairing request within 10 seconds. A busy Mac that checks the hello later does not count against the phone. | [design](../../development/phone-access.md) | `SecureChannelTests`, `PhoneAccessConnectionTests` |
| PHN-05 | The phone lists the CLI sessions running on this Mac, with or without a tab, waiting ones first. Plain terminals, sessions on SSH hosts, and sessions of CLIs hidden in Settings are not listed. The list comes from the open windows, so with no window open it is empty. | [design](../../development/phone-access.md) | `PhoneSessionMappingTests` |
| PHN-06 | The chat view shows the last 200 messages from the CLI's own files. While the CLI waits on you, and for 5 seconds after the phone sends input, it also shows the bottom 15 lines of the CLI's pane. | [design](../../development/phone-access.md) | `PhoneSessionMappingTests`, `PhoneTmuxCommandsTests` |
| PHN-07 | Text from the phone is pasted into the CLI's pane as a bracketed paste, and Enter follows 150 ms later. The quick keys send Esc, ↑, ↓, Enter, Tab, Shift-Tab, and Ctrl-C. | [design](../../development/phone-access.md) | `PhoneTmuxCommandsTests`, `PhoneMessageCodingTests` |
| PHN-08 | The terminal view is one more tmux client. When a Mac tab shows the session, the phone's client ignores its own size and draws the Mac's window size scaled, so the Mac tab never changes size. With no Mac client attached, the window follows the phone's size. The phone switches between the two within a second of a Mac tab opening or closing the session. The phone's pseudo-terminal has a size in pixels as well as cells, as TRM-04 asks of a tab, so tmux never asks the phone for its size and can't take a stale answer. | [design](../../development/phone-access.md) | `PhoneTmuxCommandsTests` |
| PHN-09 | Each paired phone with a push token gets a push at the moments a Mac notification posts, for the kinds Settings → Notifications allows (ACT-43), and also for a tab on screen while the Mac's screen is locked or it has had no input for 60 seconds. The Mac encrypts the title, body, and session with the phone's push key. One session pushes one reason at most once in 10 seconds, however many windows see it. | [design](../../development/phone-access.md) | `PhonePushTests` |
| PHN-10 | **Keep this Mac awake while on power**, on by default, stops idle sleep while phone access is on and the Mac runs on its power adapter. | [design](../../development/phone-access.md) | Manual |

## On the iPhone

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| PHN-30 | The iPhone app (`PhoneApp`, iOS 17 or later) pairs with one Mac by scanning the QR code with the camera or opening its `justsessions://pair` link, then waits up to 2 minutes for **Allow** on the Mac. Pairing with a new Mac unpairs the old one. The token and keys stay in the Keychain, readable after first unlock on this device only. | [design](../../development/phone-access.md) | `PairingStorageTests`, `ControlChannelLoopbackTests` |
| PHN-31 | To connect, the app tries the Mac's Bonjour service and every address it knows, starting one more every 250 ms, and keeps the first whose handshake succeeds. After a failure it waits 0.5, 1, 2, 4, 8, 15, 30, then 60 seconds, and 90 seconds from the twelfth round on; a network change or returning to the app retries at once. | [design](../../development/phone-access.md) | `ConnectionRaceTests`, `ConnectionRouteTests`, `ReconnectScheduleTests` |
| PHN-32 | A session opens as **Chat** (messages, the screen card, quick keys, and a compose bar) or **Terminal**, which draws the Mac's window size scaled to the phone's width and zooms with a pinch. With **Can type** off, the app says the Mac allows viewing only and hides input. | [design](../../development/phone-access.md) | `MacSessionStateTests`, `AssistantMessageSegmentTests` |
| PHN-33 | The notification extension decrypts each push with the pairing's push key and shows the Mac's title and body; tapping it opens that session. Without the key, the notification keeps the relay's fixed text. | [design](../../development/phone-access.md) | `PushNotificationDecryptorTests` |
| PHN-34 | **Require Face ID**, on by default, locks the app whenever the iPhone locks; Face ID or the passcode opens it. | [design](../../development/phone-access.md) | Manual |

## Push relay

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| PHN-20 | The relay in `Cloudflare/PushRelay` takes `POST /v1/push` with a push token, an environment, and ciphertext, keeps nothing, and has persisted logs off (PRD-02). It sends Apple the fixed alert "A session needs you" with `mutable-content` and the ciphertext. | [design](../../development/phone-access.md) | `Cloudflare/PushRelay/tests` |
| PHN-21 | The relay limits each push token to 60 pushes a minute, refuses malformed requests without calling Apple, and answers 410 when Apple rejects the token. | [design](../../development/phone-access.md) | `Cloudflare/PushRelay/tests` |
