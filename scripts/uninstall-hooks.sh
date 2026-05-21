#!/bin/bash
# Remove NotchBuddy hooks from ~/.claude/settings.json.

set -euo pipefail

SETTINGS="$HOME/.claude/settings.json"

if [ ! -f "$SETTINGS" ]; then
    echo "No settings.json at $SETTINGS — nothing to do."
    exit 0
fi

cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"

jq '
  if .hooks == null then . else
    .hooks |= with_entries(
      .value |= (map(.hooks |= map(select(.command | contains("notify.sh") | not))) | map(select(.hooks | length > 0)))
    )
    | .hooks |= with_entries(select(.value | length > 0))
    | if (.hooks | length) == 0 then del(.hooks) else . end
  end
' "$SETTINGS" > "$SETTINGS.tmp"

mv "$SETTINGS.tmp" "$SETTINGS"
echo "Removed NotchBuddy hooks from $SETTINGS"
