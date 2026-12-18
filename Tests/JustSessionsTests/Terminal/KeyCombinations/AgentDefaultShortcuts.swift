import Testing

@testable import JustSessions

/// The keys each agent's own default shortcuts use, but for characters typed alone, which are text. A chord's keys
/// stand on their own.
struct AgentDefaultShortcuts: CustomTestStringConvertible {
    let provider: ConversationProvider
    let keys: [String]

    var testDescription: String { provider.rawValue }

    private init(_ provider: ConversationProvider, _ keys: String) {
        self.provider = provider
        self.keys = keys.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static let all = [
        // Claude Code 2.1.352, its keybindings reference.
        AgentDefaultShortcuts(
            .claude,
            """
            escape enter tab space up down left right pageup pagedown home end backspace delete
            ctrl+a ctrl+b ctrl+c ctrl+d ctrl+e ctrl+f ctrl+g ctrl+j ctrl+k ctrl+l ctrl+n ctrl+o ctrl+p ctrl+r ctrl+s ctrl+t
            ctrl+u ctrl+v ctrl+x ctrl+y ctrl+z ctrl+= ctrl+- ctrl+_ ctrl+] ctrl+shift+- ctrl+shift+b ctrl+shift+c
            ctrl+up ctrl+down ctrl+home ctrl+end ctrl+enter alt+up alt+down alt+o alt+p alt+t alt+w
            shift+tab shift+up shift+down shift+left shift+right shift+home shift+end shift+space
            """),
        // `codex-rs/tui/src/keymap.rs` in openai/codex, December 2026.
        AgentDefaultShortcuts(
            .codex,
            """
            escape enter tab up down left right pageup pagedown home end backspace delete insert f2 f3 f4 f7 f8 f9 shift+f7
            ctrl+a ctrl+b ctrl+c ctrl+d ctrl+e ctrl+f ctrl+g ctrl+h ctrl+j ctrl+k ctrl+l ctrl+m ctrl+n ctrl+o ctrl+p ctrl+r
            ctrl+s ctrl+t ctrl+u ctrl+v ctrl+w ctrl+y ctrl+/ ctrl+] ctrl+shift+a ctrl+alt+h
            ctrl+left ctrl+right ctrl+backspace ctrl+shift+backspace ctrl+delete ctrl+shift+delete
            alt+, alt+. alt+b alt+d alt+f alt+r alt+z alt+shift+z alt+up alt+down alt+left alt+right alt+enter alt+backspace
            alt+delete shift+enter shift+tab shift+up shift+down shift+left shift+right shift+backspace shift+delete shift+space
            """),
        // `keybind.ts` in anomalyco/opencode, December 2026.
        AgentDefaultShortcuts(
            .opencode,
            """
            escape enter tab space up down left right pageup pagedown home end backspace delete f2 shift+f2
            ctrl+0 ctrl+1 ctrl+2 ctrl+3 ctrl+4 ctrl+5 ctrl+6 ctrl+7 ctrl+8 ctrl+9 ctrl+- ctrl+. ctrl+a ctrl+b ctrl+c ctrl+d
            ctrl+e ctrl+f ctrl+g ctrl+j ctrl+k ctrl+m ctrl+n ctrl+o ctrl+p ctrl+r ctrl+t ctrl+u ctrl+w ctrl+x ctrl+z
            ctrl+left ctrl+right ctrl+enter ctrl+backspace ctrl+delete ctrl+tab ctrl+shift+tab
            ctrl+alt+b ctrl+alt+d ctrl+alt+e ctrl+alt+f ctrl+alt+g ctrl+alt+u ctrl+alt+y
            ctrl+shift+a ctrl+shift+d ctrl+shift+e ctrl+shift+t
            alt+a alt+b alt+d alt+e alt+f alt+shift+a alt+shift+b alt+shift+e alt+shift+f alt+up alt+down alt+left alt+right
            alt+shift+up alt+shift+down alt+shift+left alt+shift+right alt+home alt+end alt+enter alt+backspace alt+delete
            shift+enter shift+tab shift+up shift+down shift+left shift+right shift+home shift+end shift+backspace shift+delete
            """),
        // Pi 1.1.0, `pi-tui/dist/keybindings.js` and `dist/core/keybindings.js`.
        AgentDefaultShortcuts(
            .pi,
            """
            escape enter tab up down left right pageup pagedown home end backspace delete
            ctrl+a ctrl+b ctrl+c ctrl+d ctrl+e ctrl+f ctrl+g ctrl+j ctrl+k ctrl+l ctrl+n ctrl+o ctrl+p ctrl+r ctrl+s ctrl+t
            ctrl+u ctrl+v ctrl+w ctrl+x ctrl+y ctrl+z ctrl+- ctrl+] ctrl+alt+] ctrl+shift+f ctrl+shift+g ctrl+shift+o ctrl+shift+p
            ctrl+up ctrl+down ctrl+shift+up ctrl+shift+down ctrl+left ctrl+right ctrl+pageup ctrl+pagedown ctrl+home ctrl+end
            ctrl+backspace alt+b alt+d alt+f alt+y alt+up alt+down alt+left alt+right alt+enter alt+backspace alt+delete
            shift+enter shift+tab
            """),
        // Antigravity CLI 1.6.0, the shortcuts its `?` lists.
        AgentDefaultShortcuts(
            .antigravity,
            """
            escape enter tab up down left right f2 f4 f5
            ctrl+c ctrl+d ctrl+g ctrl+j ctrl+k ctrl+l ctrl+o ctrl+r ctrl+v ctrl+y ctrl+z ctrl+_ ctrl+shift+- ctrl+shift+z
            ctrl+home ctrl+end alt+j alt+m alt+v alt+enter shift+enter shift+tab shift+up shift+down
            """),
    ]
}
