#!/bin/bash
# Stop and remove the NotchBuddy LaunchAgent.

set -euo pipefail

PLIST_LABEL="com.notchbuddy.agent"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_LABEL}.plist"

launchctl bootout "gui/$(id -u)/${PLIST_LABEL}" 2>/dev/null || true
rm -f "$PLIST_PATH"
echo "Removed LaunchAgent ${PLIST_LABEL}"
echo "(Binary remains in ~/Library/Application Support/NotchBuddy/ — delete manually if desired)"
