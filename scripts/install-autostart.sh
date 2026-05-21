#!/bin/bash
# Build NotchBuddy in release, install to a stable location, and register
# a LaunchAgent so it auto-starts at login.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$HOME/Library/Application Support/NotchBuddy"
APP_BIN="$APP_DIR/NotchBuddy"
PLIST_LABEL="com.notchbuddy.agent"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_LABEL}.plist"
LOG_DIR="$HOME/Library/Logs/NotchBuddy"

echo "→ Release build..."
cd "$PROJECT_DIR"
swift build -c release

echo "→ Installing binary to $APP_DIR"
mkdir -p "$APP_DIR" "$LOG_DIR"
cp ".build/release/NotchBuddy" "$APP_BIN"
chmod +x "$APP_BIN"

echo "→ Writing LaunchAgent plist to $PLIST_PATH"
mkdir -p "$(dirname "$PLIST_PATH")"
cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${APP_BIN}</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
    <key>StandardOutPath</key>
    <string>${LOG_DIR}/stdout.log</string>
    <key>StandardErrorPath</key>
    <string>${LOG_DIR}/stderr.log</string>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>LimitLoadToSessionType</key>
    <string>Aqua</string>
</dict>
</plist>
EOF

echo "→ Reloading LaunchAgent"
# Unload silently if previously loaded.
launchctl bootout "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
launchctl enable "gui/$(id -u)/${PLIST_LABEL}"

echo
echo "NotchBuddy is now installed and starts at login."
echo "  Binary  : $APP_BIN"
echo "  Plist   : $PLIST_PATH"
echo "  Logs    : $LOG_DIR/"
echo "  Manage  : launchctl kickstart -k gui/$(id -u)/${PLIST_LABEL}   (restart)"
echo "          : launchctl bootout    gui/$(id -u)/${PLIST_LABEL}   (stop & disable)"
