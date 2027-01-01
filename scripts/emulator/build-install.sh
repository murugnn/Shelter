#!/usr/bin/env bash
# build-install.sh [--build-only|--install-only] [--force]
# Builds the APK if any source is newer, and updates the app in the emulator. Keeps all data.
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
mode=""; force=""
for a in "$@"; do case "$a" in --force) force=1;; *) mode="$a";; esac; done
if [ "$mode" != --install-only ]; then
    if [ -z "$force" ] && [ -f "$APK" ] && [ -z "$(find "$REPO/app/src/main" "$REPO/app/build.gradle" \
            "$REPO/app/proguard-rules.pro" "$REPO/build.gradle" "$REPO/gradle.properties" -newer "$APK" -type f 2>/dev/null | head -1)" ]; then
        say "The APK is up to date"
    else
        say "Building"
        cd "$REPO"
        # If memory runs out, let it be Gradle that gets killed and not the emulator
        choom=(); command -v choom >/dev/null && choom=(choom -n 800 --)
        "${choom[@]}" ./gradlew --no-daemon -Dorg.gradle.jvmargs=-Xmx1200m :app:assembleDebug ||
            die "Build failed. If memory ran out: run stop.sh first, then ./run-emulator.sh"
    fi
fi
[ -f "$APK" ] || die "No APK at $APK"
"$ANDROID_HOME/build-tools/35.0.0/aapt2" dump badging "$APK" | grep -q "^package: name='$PKG'" || die "Unexpected APK"
[ "$mode" = --build-only ] && exit 0
need_serial
code="$("$ANDROID_HOME/build-tools/35.0.0/aapt2" dump badging "$APK" | sed -nE "1s/.*versionCode='([0-9]+)'.*/\1/p")"
if dev shell dumpsys package $PKG | grep -q "versionCode=$code "; then
    say "This build is already installed"
else
    say "Installing on $SERIAL"
    dev install -r "$APK" || die "Installation failed"
    dev shell sync
fi
