#!/usr/bin/env bash
# Opens Shelter in the emulator
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
need_serial
dev shell am start -n "$MAIN" >/dev/null || die "Cannot open Shelter"
sleep 3
dev shell pidof $PKG >/dev/null || { dev logcat -d -b crash -t 30; die "Shelter has crashed"; }
if u="$(work_user)"; then say "Shelter is open. It owns the work profile (user $u)."
else say "Shelter is open. There is no work profile yet: follow the setup in the emulator window."; fi
