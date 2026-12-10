# iPhone and iPad App Store listing

This page holds what App Store Connect asks for when the iPhone and iPad app is submitted. Copy it from here, and change it here first, so the listing and the repository agree. Building and uploading the app is in [iPhone app releases](build-and-release.md#iphone-app).

## First release order

Version 0.1.0 goes straight to the App Store, without outside TestFlight testers. The steps depend on each other in this order:

1. The Apple Developer Program membership is active. App Store Connect uploads need it.
2. Create the app record in App Store Connect: platform iOS, name JustSessions, primary language English (U.S.), bundle ID `dev.zichaoyang.justsessions.phone`, SKU `justsessions-phone`. The bundle ID cannot change after this.
3. Upload 0.1.0 with a `phone-v0.1.0` tag or `make phone-upload PHONE_APP_VERSION=0.1.0`, and install it from TestFlight.
4. Publish the Mac release that contains Phone access. Reviewers and users need it to pair, and v1.5.3 does not have it.
5. Fill in the listing below, pick the build, and submit it for review. In Pricing and Availability, turn off availability on Apple silicon Macs, because the Mac has its own app.

## Listing

App Store limits are in brackets. Guideline 2.3.7 bars packing metadata with trademarked terms or other apps' names, so the keywords leave out the CLI names and the description names them once, as compatibility.

Apple product names follow [Apple's trademark guidelines](https://www.apple.com/legal/intellectual-property/guidelinesfor3rdparties.html). Use them only in a referential phrase such as "for iPhone and iPad" or "works with", and write them in English, as Apple writes them, in Chinese text too. Never use a possessive or plural form such as "Mac's", and never join them with a slash. Keep them out of the name and the subtitle. App Review rejected 0.1.1 under guideline 5.2.5 because the subtitle used Mac, iPhone, and iPad "in an inappropriate manner". The subtitles then were "Answer your Mac's AI sessions" and "在 iPhone/iPad 上回复 Mac 的 AI 会话".

| Field | English (U.S.) | Simplified Chinese |
|---|---|---|
| Name [30] | JustSessions | JustSessions |
| Subtitle [30] | Answer your AI coding sessions | 随时查看和回复 AI 编程会话 |
| Promotional text [170] | Your coding agents keep working on your Mac. Pair once with a QR code, then read and answer each session from your iPhone or iPad. No account needed. | 编程 agent 在 Mac 上继续工作。扫码配对一次，就能在 iPhone 或 iPad 上查看和回复每个会话。无需账号。 |
| Keywords [100] | coding agent,AI,terminal,tmux,CLI,remote,companion,developer,session,prompt | 编程,AI,终端,命令行,远程,开发者,会话,助手,tmux,CLI |

Description, English:

```text
JustSessions for iPhone and iPad is the companion to JustSessions for Mac, a workspace for command-line coding agents. Your sessions keep running on your Mac. The app lets you check on them and answer them when you are away from your desk.

• Pair by scanning the code your Mac shows. There is no account.
• See every session running in JustSessions on your Mac and which agent runs it.
• Read a session as a conversation and send it a message.
• Answer permission menus and interrupt a turn with quick keys: Esc, arrows, Return, Tab, Shift-Tab, and Control-C.
• Open the terminal view to see the tab as it looks on your Mac. The tab on your Mac keeps its size.
• Lock the app with Face ID or Touch ID.

It works with Claude Code, Codex CLI, Antigravity CLI, Kiro CLI, OpenCode, and Pi running in JustSessions.

Your iPhone or iPad connects straight to your Mac over your local network, Tailscale, or your own VPN. What they send each other is encrypted with keys only those two devices hold.

Requires JustSessions for Mac with Phone access turned on in its Settings. The Mac must be awake and reachable from your iPhone or iPad.
```

Description, Simplified Chinese:

```text
适用于 iPhone 和 iPad 的 JustSessions 是 JustSessions Mac 应用的配套应用。JustSessions 是命令行编程 agent 的工作区。会话继续在 Mac 上运行，离开电脑时，你可以在 iPhone 或 iPad 上查看和回复它们。

• 扫描 Mac 上显示的二维码即可配对，无需账号。
• 查看 Mac 上 JustSessions 中正在运行的每个会话，以及运行它的 agent。
• 以对话形式阅读会话，并给它发送消息。
• 用快捷键回答权限菜单或中断当前回合：Esc、方向键、回车、Tab、Shift-Tab 和 Control-C。
• 打开终端视图，看到和 Mac 上一样的标签页，Mac 上的标签页大小不变。
• 用面容 ID 或触控 ID 锁定应用。

支持在 JustSessions 中运行的 Claude Code、Codex CLI、Antigravity CLI、Kiro CLI、OpenCode 和 Pi。

iPhone 或 iPad 通过局域网、Tailscale 或你自己的 VPN 直接连接 Mac。两台设备之间传输的内容用只有它们持有的密钥加密。

需要在 Mac 上的 JustSessions 设置中打开“手机访问”。Mac 必须保持唤醒，并且 iPhone 或 iPad 能连到它。
```

Add a notifications bullet ("Get a notification when a session needs you." / "会话需要你时收到通知。") only after a locked iPhone has shown a real push from the relay.

| Field | Value |
|---|---|
| Category | Developer Tools; secondary Productivity |
| Price | Free |
| Support URL | https://github.com/yangzichao/JustSessions/issues |
| Marketing URL | https://yangzichao.github.io/JustSessions/ |
| Privacy policy URL | https://yangzichao.github.io/JustSessions/privacy.html |
| Copyright | 2026 Zichao Yang |
| Age rating | No to every question |
| Sign-in required | No |

App Store Connect requires at least one iPhone screenshot for the Dynamic Island medium display and, because the app runs on iPad, one for the 13-inch iPad display ([Apple's sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)). The iPhone 17 Pro Simulator takes 1206 × 2622 portrait screenshots and the iPad Pro 13-inch (M5) Simulator takes 2064 × 2752; both sizes are on Apple's list. Take them in the Simulator against disposable demo sessions, so no real project or conversation shows.

## App accessibility

Declare Dark Interface for iPhone and iPad, and nothing else yet. Every screen takes its colors from `ThemePalette`, which follows the system appearance; Simulator screenshots in dark mode on 2026-12-10 showed the session list, chat, question, and terminal views dark on iPhone, and the list and chat on iPad. The other features need a real test before they are declared: VoiceOver and Voice Control have not been tried, and 18 places set fixed font sizes that do not follow Dynamic Type. App Store Connect saves the declaration as a draft and publishes it only after a version is on the App Store.

## TestFlight test information

Outside testers are not used, but the page is filled so a group can be added without more work. The description, in both languages, is the first paragraph of the listing description, then what to try, then the requirement paragraph. What to try: pairing from Settings → Phone access, reading a session as a conversation, sending a reply, the quick keys, the terminal view, and switching between the Mac's open tabs. Feedback email and contact are the App Review contact; the marketing and privacy policy URLs are the listing's; the review notes are the App Review notes below.

## App privacy

Answer "Data Not Collected". Apple counts data as collected when it leaves the device and you or a partner can access it for longer than it takes to serve the request ([Apple's definition](https://developer.apple.com/support/app-privacy-on-the-app-store/)). The app sends session content only to the paired Mac. The push relay receives a ciphertext, a push token, and the Mac's IP address, forwards them to Apple, and keeps none of them. The app includes no analytics or advertising code; its only outside package is the SwiftTerm fork. The [privacy policy](../../website/privacy.html) says the same for users.

## Export compliance

The owner answered "None of the algorithms mentioned above" for build 20261209.0717 on 2026-12-09. The app encrypts its own channel to the Mac only through CryptoKit, which is part of iOS: Curve25519 key agreement, HKDF-SHA256, and ChaChaPoly. It uses the Security framework only for the Keychain and bundles no encryption library. `PhoneApp/Support/App-Info.plist` sets `ITSAppUsesNonExemptEncryption` to false, so later builds skip the question. Recheck this answer before adding an encryption library or an algorithm that iOS does not provide.

## Notes for App Review

```text
JustSessions for iPhone and iPad is a companion to the free JustSessions Mac app and needs it to do anything.

To try it:
1. Download JustSessions for Mac from https://github.com/yangzichao/JustSessions/releases/latest/download/JustSessions.dmg and open it.
2. Open Settings → Phone access, turn on "Let paired phones use this Mac", and click Show Code under "Pair a phone".
3. Put the iPhone or iPad on the same Wi-Fi network, open the app, and scan the code. Click Allow on the Mac.
4. Start a session in the Mac app. It appears on the iPhone or iPad, where you can read it and reply.

About VPN: JustSessions has no VPN features. It does not create or configure a VPN, does not use the NetworkExtension framework, and has no VPN entitlement. It connects directly to the user's own paired Mac over the local network, or over a network the user already set up, such as Tailscale or a company VPN. It collects no data and shares none with third parties.

A video of these steps: <demo video URL>
```

Keep the VPN paragraph. App Review rejected 0.1.0 under guideline 2.1 after an automated analysis reported VPN functionality. Apple did not say what the analysis matched; the description names Tailscale and VPN. The reply to App Review gave the same answer.

Record the demo video on real devices before submitting, with disposable sessions only.
