#!/usr/bin/env bash
# Shuts Android down properly, so that nothing is lost
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
SERIAL="$(find_serial)" || { say "Not running"; exit 0; }
say "Shutting down $SERIAL"
dev shell sync
dev shell reboot -p
running() { pgrep -f "qemu-system.* -avd $AVD( |\$)" >/dev/null; }
for _ in $(seq 30); do running || { say "Stopped"; exit 0; }; sleep 1; done
dev emu kill
for _ in $(seq 10); do running || { say "Stopped"; exit 0; }; sleep 1; done
die "The emulator does not want to stop"
