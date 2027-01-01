#!/usr/bin/env bash
# Opens the emulator window if it isn't open yet, and waits until Android is usable
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
if SERIAL="$(find_serial)"; then
    say "Already running as $SERIAL"
else
    [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || die "No graphical session"
    port=""
    for p in 5584 5582 5580 5578 5576; do
        ss -ltn | grep -qE ":($p|$((p + 1))) " || { port=$p; break; }
    done
    [ -n "$port" ] || die "No free emulator port"
    SERIAL="emulator-$port"
    log="$LOGS/emulator.log"
    cmd=("$EMULATOR" -avd "$AVD" -port "$port" -gpu "$GPU" -memory "$RAM" -cores "$CORES" -no-snapshot -no-boot-anim)
    say "Opening the emulator window (log: $log)"
    # Detached, so that it survives this terminal
    if systemctl --user show-environment >/dev/null 2>&1; then
        env_args=(); for v in DISPLAY WAYLAND_DISPLAY XAUTHORITY XDG_RUNTIME_DIR ANDROID_HOME ANDROID_AVD_HOME; do
            [ -n "${!v:-}" ] && env_args+=(--setenv="$v=${!v}"); done
        systemd-run --user --quiet --collect --unit="shelter-emulator-$port" "${env_args[@]}" \
            -p StandardOutput="truncate:$log" -p StandardError="append:$log" "${cmd[@]}" || die "Cannot start"
    else
        setsid nohup "${cmd[@]}" >"$log" 2>&1 </dev/null &
    fi
    "$ADB" start-server 2>/dev/null
fi
say "Waiting for Android"
for _ in $(seq 120); do booted "$SERIAL" && break; sleep 1; done
booted "$SERIAL" || { tail -5 "$LOGS/emulator.log"; die "Android did not boot within 2 minutes"; }
[ "$(find_serial)" = "$SERIAL" ] || die "$SERIAL is not \"$AVD\""
for _ in $(seq 30); do
    dev shell pm path android 2>/dev/null | grep -q package: &&
        dev shell cmd package resolve-activity --brief -c android.intent.category.HOME -a android.intent.action.MAIN | grep -q / && break; sleep 1
done
dev shell svc power stayon true
dev shell wm dismiss-keyguard
dev shell pm list features | grep -q android.software.managed_users || die "This image has no support for work profiles"
dev shell pm path com.android.managedprovisioning >/dev/null || die "This image cannot set up work profiles"
say "Android is ready on $SERIAL"
