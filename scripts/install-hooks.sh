#!/bin/bash
# Merge NotchBuddy hooks into ~/.claude/settings.json.
# Idempotent: re-running replaces only NotchBuddy hook entries.

set -euo pipefail

SETTINGS="$HOME/.claude/settings.json"
NOTIFY="$(cd "$(dirname "$0")/.." && pwd)/hooks/notify.sh"

if [ ! -f "$NOTIFY" ]; then
    echo "error: notify.sh not found at $NOTIFY" >&2
    exit 1
fi

chmod +x "$NOTIFY"

# Ensure settings.json exists.
if [ ! -f "$SETTINGS" ]; then
    mkdir -p "$(dirname "$SETTINGS")"
    echo "{}" > "$SETTINGS"
fi

# Backup once per day.
cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d)" 2>/dev/null || true

# Merge using jq. Strips any previous NotchBuddy entries (identified by notify.sh path)
# then inserts fresh ones.
jq --arg notify "$NOTIFY" '
  def strip_notchbuddy:
    if type == "object" and has("hooks") then
      .hooks |= map(select(.command | contains("notify.sh") | not))
      | if (.hooks | length) == 0 then empty else . end
    else . end;

  def ensure_event($name; $arg):
    .hooks[$name] = (
      ((.hooks[$name] // []) | map(.hooks |= map(select(.command | contains("notify.sh") | not))) | map(select(.hooks | length > 0)))
      + [{ "hooks": [{ "type": "command", "command": ($notify + " " + $arg) }] }]
    );

  . as $original
  | ($original
      | ensure_event("UserPromptSubmit"; "working")
      | ensure_event("PostToolUse"; "working")
      | ensure_event("Notification"; "needs-attention")
      | ensure_event("Stop"; "done")
    )
' "$SETTINGS" > "$SETTINGS.tmp"

mv "$SETTINGS.tmp" "$SETTINGS"

echo "Hooks installed in $SETTINGS:"
echo "  UserPromptSubmit  → working"
echo "  PostToolUse       → working"
echo "  Notification      → needs-attention"
echo "  Stop              → done"
echo
echo "notify.sh: $NOTIFY"
