#!/usr/bin/env bash
# One command to test Shelter by hand in a visible emulator. Safe to run as often as you like:
# it never erases the emulator, the work profile or any data.
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/emulator"
set -e
"$D/setup.sh"
"$D/build-install.sh" --build-only "$@"   # before the emulator needs the memory
"$D/start.sh"
"$D/build-install.sh" --install-only
"$D/launch.sh"
cat <<X

Live logs:      scripts/emulator/logs.sh
Sample apps:    scripts/emulator/prepare-test-apps.sh   (needs a work profile)
Status / stop:  scripts/emulator/status.sh, scripts/emulator/stop.sh
X
