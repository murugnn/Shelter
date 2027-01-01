#!/usr/bin/env bash
# Live view of what Shelter and Android are doing. Ctrl+C to stop. Also saved to a file.
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
need_serial
exec python3 "$HERE/monitor.py" "$ADB" "$SERIAL" "$LOGS/session-$(date +%Y%m%d-%H%M%S).log"
