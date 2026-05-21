#!/bin/bash
# Send a status event to NotchBuddy, enriched with Claude Code's session info
# (read from stdin JSON when available) and terminal info (from shell env).
#
# Usage: notify.sh <event>
#   event ∈ { working | needs-attention | done | idle }
#
# Always exits 0 — never blocks Claude Code on this hook.

set -u

event="${1:-}"
[ -z "$event" ] && exit 0

# 1. Claude Code's hook contract: JSON delivered on stdin.
stdin_json=""
if [ ! -t 0 ]; then
    stdin_json=$(cat 2>/dev/null || true)
fi

session_id="default"
cwd="${PWD:-}"

if [ -n "$stdin_json" ] && command -v jq >/dev/null 2>&1; then
    parsed_session=$(printf '%s' "$stdin_json" | jq -r '.session_id // empty' 2>/dev/null || true)
    parsed_cwd=$(printf '%s' "$stdin_json" | jq -r '.cwd // empty' 2>/dev/null || true)
    [ -n "$parsed_session" ] && session_id="$parsed_session"
    [ -n "$parsed_cwd" ] && cwd="$parsed_cwd"
fi

# 2. Terminal identification from shell env. Tabs/windows can be re-focused by
#    matching `tty` in TerminalFocuser; the program/session-id are descriptive.
term_program="${TERM_PROGRAM:-}"
term_session_id="${TERM_SESSION_ID:-${ITERM_SESSION_ID:-${WT_SESSION:-}}}"

tty_path=""
if which tty >/dev/null 2>&1; then
    candidate=$(tty 2>/dev/null || true)
    case "$candidate" in
        /dev/*) tty_path="$candidate" ;;
    esac
fi

# 3. POST to NotchBuddy. JSON via jq when available; plain text fallback.
if command -v jq >/dev/null 2>&1; then
    payload=$(jq -n \
        --arg event "$event" \
        --arg session_id "$session_id" \
        --arg cwd "$cwd" \
        --arg term_program "$term_program" \
        --arg term_session_id "$term_session_id" \
        --arg tty "$tty_path" \
        '{event: $event, session_id: $session_id, cwd: $cwd,
          terminal_program: $term_program, terminal_session_id: $term_session_id,
          tty: $tty}')
    curl --silent --max-time 0.5 -X POST "http://127.0.0.1:7842/event" \
        -H "Content-Type: application/json" \
        --data "$payload" > /dev/null 2>&1 || true
else
    curl --silent --max-time 0.5 -X POST "http://127.0.0.1:7842/event" \
        -H "Content-Type: text/plain" \
        --data "$event" > /dev/null 2>&1 || true
fi

exit 0
