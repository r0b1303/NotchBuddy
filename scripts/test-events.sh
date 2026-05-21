#!/bin/bash
# Simulate Claude Code hook events against a running NotchBuddy instance.
# Useful for verifying the UI without spinning up Claude Code.

curl_event() {
    local event="$1"
    curl --silent --max-time 1 -X POST "http://127.0.0.1:7842/event" \
        -H "Content-Type: text/plain" --data "$event" || true
}

case "${1:-cycle}" in
    working)         curl_event working ;;
    needs|attention) curl_event needs-attention ;;
    done)            curl_event done ;;
    idle)            curl_event idle ;;
    cycle)
        echo "Cycling through all states (Ctrl+C to abort)..."
        echo "→ working";        curl_event working;        sleep 2
        echo "→ needs-attention"; curl_event needs-attention; sleep 2.5
        echo "→ working";        curl_event working;        sleep 1.5
        echo "→ done";           curl_event done;           sleep 4
        ;;
    *)
        echo "Usage: $0 [working|needs|done|idle|cycle]"
        exit 1
        ;;
esac
