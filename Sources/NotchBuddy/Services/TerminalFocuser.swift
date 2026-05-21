import AppKit
import Foundation

/// Bring a specific terminal window/tab to the front, identified by a
/// `TerminalLocator`. Falls back to plain app activation when the locator
/// is incomplete or the terminal doesn't support AppleScript-based selection.
///
/// First AppleScript call triggers a macOS Automation permission prompt;
/// after the user grants access it works silently.
@MainActor
final class TerminalFocuser {
    func focus(_ locator: TerminalLocator?) {
        if let locator, let bundleId = locator.bundleId {
            activateApp(bundleId: bundleId)
            if let tty = locator.tty {
                runFocusScript(bundleId: bundleId, tty: tty)
            }
            return
        }
        fallbackFocus()
    }

    private func activateApp(bundleId: String) {
        NSWorkspace.shared.runningApplications
            .first { $0.bundleIdentifier == bundleId }?
            .activate()
    }

    private func fallbackFocus() {
        let bundleIds = [
            "com.apple.Terminal",
            "com.googlecode.iterm2",
            "com.mitchellh.ghostty",
            "dev.warp.Warp-Stable",
            "com.microsoft.VSCode",
            "com.todesktop.230313mzl4w4u92"
        ]
        let running = NSWorkspace.shared.runningApplications
        for id in bundleIds {
            if let app = running.first(where: { $0.bundleIdentifier == id }) {
                app.activate()
                return
            }
        }
    }

    private func runFocusScript(bundleId: String, tty: String) {
        let script: String
        switch bundleId {
        case "com.googlecode.iterm2":
            script = """
            tell application "iTerm"
                repeat with w in windows
                    repeat with t in tabs of w
                        repeat with s in sessions of t
                            if tty of s is "\(tty)" then
                                select s
                                tell w to set frontmost to true
                                return
                            end if
                        end repeat
                    end repeat
                end repeat
            end tell
            """
        case "com.apple.Terminal":
            script = """
            tell application "Terminal"
                repeat with w in windows
                    repeat with t in tabs of w
                        if tty of t is "\(tty)" then
                            set frontmost of w to true
                            set selected tab of w to t
                            return
                        end if
                    end repeat
                end repeat
            end tell
            """
        default:
            // Ghostty, Warp, VS Code, Cursor: no scripting bridge for tab selection.
            // The earlier `activateApp` call is the best we can do.
            return
        }
        runAppleScript(script)
    }

    private func runAppleScript(_ script: String) {
        let task = Process()
        task.launchPath = "/usr/bin/osascript"
        task.arguments = ["-e", script]
        task.standardOutput = Pipe()
        task.standardError = Pipe()
        do {
            try task.run()
        } catch {
            Logger.warn("AppleScript focus failed: \(error)")
        }
    }
}
