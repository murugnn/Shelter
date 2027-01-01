# Shared by all scripts in this directory. Source it, don't run it.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
WORK="$REPO/.emulator-test"          # ignored by Git: sample APKs, their signing key, logs
LOGS="$WORK/logs"
AVD="${SHELTER_AVD:-Shelter_Play_Test}"
# MB. The Play Store image wants 2 GB at least
RAM="${SHELTER_EMU_RAM:-$(awk '/MemAvailable/{print ($2 > 4500000) ? 3072 : 2048}' /proc/meminfo)}"
CORES="${SHELTER_EMU_CORES:-4}"
GPU="${SHELTER_EMU_GPU:-auto}"       # swiftshader_indirect if there are graphics problems
# Includes the Play Store and runs ARM apps. The plain one (...;default;x86_64) needs less memory
IMAGE="${SHELTER_EMU_IMAGE:-system-images;android-34;google_apis_playstore;x86_64}"
PKG=net.typeblog.shelter
MAIN="$PKG/.ui.MainActivity"
APK="$REPO/app/build/outputs/apk/debug/app-debug.apk"

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
if ! "${JAVA_HOME:-/nonexistent}/bin/java" -version 2>&1 | grep -q '"17'; then
    for j in /usr/lib/jvm/java-17-openjdk /usr/lib/jvm/java-17-openjdk-amd64; do
        [ -x "$j/bin/javac" ] && export JAVA_HOME="$j" && break
    done
fi
ADB="$ANDROID_HOME/platform-tools/adb"
EMULATOR="$ANDROID_HOME/emulator/emulator"
mkdir -p "$LOGS"

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }

# Print the serial of OUR emulator, found by its AVD name. Phones are never even considered.
find_serial() {
    local s name
    for s in $("$ADB" devices 2>/dev/null | awk '/^emulator-[0-9]+\t/{print $1}'); do
        name="$(timeout 5 "$ADB" -s "$s" emu avd name 2>/dev/null </dev/null | head -1 | tr -d '\r')"
        [ "$name" = "$AVD" ] && { echo "$s"; return 0; }
    done
    return 1
}
need_serial() {
    SERIAL="$(find_serial)" || die "The emulator \"$AVD\" is not running. Start it with ./run-emulator.sh"
}
# The only way these scripts talk to a device
dev() { "$ADB" -s "$SERIAL" "$@" </dev/null; }
booted() { [ "$(timeout 5 "$ADB" -s "$1" shell getprop sys.boot_completed 2>/dev/null </dev/null | tr -d '\r')" = 1 ]; }

# User ID of the work profile, if there is one that belongs to Shelter
work_user() {
    local u
    for u in $(dev shell pm list users | grep -oE 'UserInfo\{[0-9]+' | grep -oE '[0-9]+$'); do
        [ "$u" = 0 ] && continue
        dev shell dumpsys device_policy | grep -A2 "Profile Owner (User $u)" | grep -q "$PKG/" && { echo "$u"; return 0; }
    done
    return 1
}
