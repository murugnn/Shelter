#!/usr/bin/env bash
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
echo "AVD:      $AVD"
SERIAL="$(find_serial)" || { echo "Emulator: not running"; exit 0; }
echo "Emulator: $SERIAL, booted: $(booted "$SERIAL" && echo yes || echo no)"
echo "Shelter:  $(dev shell dumpsys package $PKG | grep -m1 -oE 'versionCode=[0-9]+' || echo 'not installed')"
if u="$(work_user)"; then
    echo "Work profile: user $u, owned by Shelter"
    for p in $(dev shell pm list packages -3 --user "$u" | tr -d '\r' | sed 's/package://' | sort); do echo "  work      $p"; done
    dev shell pm list packages -u --user "$u" | grep -q sample.vault &&
        dev shell dumpsys package com.shelter.sample.vault | grep -q "User $u:.*installed=true hidden=true" && echo "  work      com.shelter.sample.vault (frozen)"
else echo "Work profile: none"; fi
for p in $(dev shell pm list packages -3 --user 0 | tr -d '\r' | sed 's/package://' | sort); do echo "  personal  $p"; done
free -m | awk 'NR==2{print "Free memory on this PC: " $7 " MB"}'
