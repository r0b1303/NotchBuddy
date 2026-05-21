# NotchBuddy

A native macOS status indicator for [Claude Code](https://claude.com/claude-code) that turns the MacBook notch into a Dynamic-Island-style pill. Shows when Claude is working, needs your attention, or has finished — across multiple terminal sessions.

Includes a menubar app with a quick-access settings popover for sound, behavior, and per-state visibility.

## Features

- **Notch pill** — flat top flush with the screen edge, rounded bottom; brand mascot on the left, animated indicator on the right.
- **Multi-session aware** — tracks every Claude Code session, aggregates state across all of them (e.g. *"Braucht dich (1/3)"*).
- **Menubar app** — adaptive icon (orange on needs-attention, green on done) and a settings popover with sound, fade duration, state toggles, live session list, and a built-in test cycle.
- **Live config** — `~/.config/notchbuddy/config.json` is watched, external edits apply instantly.
- **Targeted focus** — clicking the pill (or a session in the popover) brings the specific terminal tab to the front via AppleScript `tty` matching (Terminal.app and iTerm2; fallback for others).
- **Pinned to the MacBook display** — never appears on external monitors; handles dock/undock automatically.

## How it works

```
Claude Code  ──[hook]──>  notify.sh  ──[POST /event]──>  NotchBuddy
                                                              │
                                                              ▼
                                                       SessionStore (aggregation)
                                                              │
                                                              ▼
                                                       NSPanel pill + menubar
```

NotchBuddy is a SwiftUI/AppKit menubar app that runs as a `launchd` LaunchAgent at login. A local HTTP server on `127.0.0.1:7842` receives hook events from Claude Code via `hooks/notify.sh`, which is wired into `~/.claude/settings.json` as `UserPromptSubmit`, `PostToolUse`, `Notification`, and `Stop` hooks. The script reads Claude Code's hook stdin JSON (for `session_id`, `cwd`) and the shell env (for `TERM_PROGRAM`, `TERM_SESSION_ID`, `tty`) and forwards everything as JSON.

Source layout:

```
Sources/NotchBuddy/
├── App/           Bootstrap & DI container
├── Models/        Pure data — Session, AggregatedStatus, Settings, ...
├── Stores/        Observables — SessionStore, SettingsStore, NotchController
├── Services/      IO — HTTPServer, SoundPlayer, TerminalFocuser, FileWatcher, TestSequenceRunner
├── UI/Notch/      NSPanel pill + SwiftUI content
├── UI/MenuBar/    NSStatusItem + settings popover
└── Shared/        Logger
```

## Installation

Requires macOS 14+, Swift 5.10+, and Xcode command-line tools.

```bash
git clone https://github.com/r0b1303/NotchBuddy.git
cd NotchBuddy
scripts/install-autostart.sh   # build + install LaunchAgent
scripts/install-hooks.sh       # wire Claude Code hooks into ~/.claude/settings.json
```

That's it — NotchBuddy now starts at every login. Open Claude Code in a terminal and the pill lights up on the next prompt.

To uninstall:

```bash
scripts/uninstall-hooks.sh
scripts/uninstall-autostart.sh
```

To rebuild after code changes:

```bash
swift build -c release
cp .build/release/NotchBuddy ~/Library/Application\ Support/NotchBuddy/NotchBuddy
launchctl kickstart -k gui/$(id -u)/com.notchbuddy.agent
```

## Configuration

Most settings live in the menubar popover. Manual edits go to `~/.config/notchbuddy/config.json`:

```json
{
  "attentionSound": "Pop",
  "doneFadeSeconds": 4.0,
  "notchEnabled": true,
  "showWorking": true,
  "showNeedsAttention": true,
  "showDone": true,
  "doneSessionTtlMinutes": 5.0
}
```

Available sounds match the macOS system sounds in `/System/Library/Sounds/` (e.g. `Pop`, `Tink`, `Glass`, `Hero`, `Funk`, `Ping`, `Submarine`, `Basso`). Set `"attentionSound": "off"` to disable.

## Testing without Claude Code

```bash
scripts/test-events.sh cycle    # runs through all states
scripts/test-events.sh working  # individual states
```

Or use the **"Alle States durchspielen"** button in the menubar popover.

## Disclaimer

NotchBuddy is an independent, third-party project. It is not affiliated with, endorsed by, or sponsored by Anthropic, PBC. **Claude** and **Claude Code** are trademarks of Anthropic, PBC.

## License

[MIT](LICENSE).
