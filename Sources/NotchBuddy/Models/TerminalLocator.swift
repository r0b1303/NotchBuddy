import Foundation

/// Identifies a specific terminal window/tab so a click on the notch can
/// activate the right one. Filled from the hook's shell env vars
/// (`TERM_PROGRAM`, `TERM_SESSION_ID`, …) plus the output of `tty`.
struct TerminalLocator: Codable, Equatable {
    /// e.g. "Apple_Terminal", "iTerm.app", "ghostty", "vscode", "WarpTerminal".
    let program: String?
    /// Terminal-specific session UUID (iTerm) or composite id (Terminal.app).
    let sessionId: String?
    /// The output of `tty` in the hook process — most reliable handle into the tab.
    let tty: String?

    var isEmpty: Bool {
        program == nil && sessionId == nil && tty == nil
    }

    var bundleId: String? {
        guard let program else { return nil }
        switch program {
        case "Apple_Terminal":  return "com.apple.Terminal"
        case "iTerm.app":       return "com.googlecode.iterm2"
        case "ghostty":         return "com.mitchellh.ghostty"
        case "vscode":          return "com.microsoft.VSCode"
        case "WarpTerminal":    return "dev.warp.Warp-Stable"
        case "WezTerm":         return "com.github.wez.wezterm"
        default:                return nil
        }
    }

    var displayName: String {
        guard let program else { return "Terminal" }
        switch program {
        case "Apple_Terminal":  return "Terminal"
        case "iTerm.app":       return "iTerm2"
        case "ghostty":         return "Ghostty"
        case "vscode":          return "VS Code"
        case "WarpTerminal":    return "Warp"
        case "WezTerm":         return "WezTerm"
        default:                return program
        }
    }
}
