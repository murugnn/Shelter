#!/usr/bin/env bash
# Checks what is needed, installs missing SDK parts, creates the emulator. Never replaces anything.
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
[ "$(uname -m)" = x86_64 ] || die "These scripts need an x86_64 PC"
for c in python3 git zip keytool; do command -v $c >/dev/null || die "Please install \"$c\""; done
[ -x "${JAVA_HOME:-}/bin/javac" ] || die "Please install JDK 17"
[ -w /dev/kvm ] || die "No access to /dev/kvm. Enable virtualization in the BIOS, or run: sudo usermod -aG kvm $USER  (then log in again)"
SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
[ -x "$SDKMANAGER" ] || die "Android command line tools not found in $ANDROID_HOME. Get them from https://developer.android.com/studio#command-tools"
missing=()
for p in platform-tools emulator "platforms;android-35" "build-tools;35.0.0" "$IMAGE"; do
    [ -d "$ANDROID_HOME/${p//;//}" ] || missing+=("$p")
done
if [ ${#missing[@]} -gt 0 ]; then
    say "Installing: ${missing[*]} (you may have to accept licenses)"
    "$SDKMANAGER" "${missing[@]}" || die "Installation failed"
fi
"$EMULATOR" -accel-check 2>&1 | grep -q "is installed and usable" || die "KVM does not work, see: $EMULATOR -accel-check"
[ -n "$(ls -A "$REPO/libs/SetupWizardLibrary" 2>/dev/null)" ] ||
    git -C "$REPO" submodule update --init || die "Cannot download the Git submodule"
if "$EMULATOR" -list-avds | grep -qx "$AVD"; then
    say "Dependencies are fine, emulator \"$AVD\" exists"
else
    say "Creating emulator \"$AVD\""
    echo no | "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" create avd -n "$AVD" -k "$IMAGE" -d pixel_6 >/dev/null || die "Cannot create it"
    cfg="${ANDROID_AVD_HOME:-$HOME/.android/avd}/$AVD.avd/config.ini"
    sed -i -E '/^(hw.ramSize|hw.cpu.ncore|disk.dataPartition.size|hw.keyboard|hw.gpu.enabled|hw.gpu.mode|hw.initialOrientation|showDeviceFrame|fastboot\.[a-zA-Z]+) *=/d' "$cfg"
    cat >> "$cfg" <<X
hw.ramSize=$RAM
hw.cpu.ncore=$CORES
disk.dataPartition.size=8G
hw.keyboard=yes
hw.gpu.enabled=yes
hw.gpu.mode=auto
hw.initialOrientation=portrait
showDeviceFrame=no
X
fi
