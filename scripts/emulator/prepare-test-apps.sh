#!/usr/bin/env bash
# Installs the sample apps in both profiles. Existing apps and data are left alone.
# prepare-test-apps.sh --wait  waits for the work profile to be set up first
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
"$HERE/build-sample-apps.sh" || die "Cannot build the sample apps"
need_serial
if [ "${1:-}" = --wait ]; then
    say "Waiting for you to finish the work profile setup"
    # Shelter disables its own launcher icon in the work profile as the last step of its setup
    for _ in $(seq 900); do
        U="$(work_user)" && dev shell dumpsys package $PKG | sed -n "/^    User $U:/,/^    User [^$U]/p" | grep -q "ui.MainActivity" && break; sleep 2
    done
fi
U="$(work_user)" || die "There is no work profile owned by Shelter yet. Finish the setup in the emulator first."
say "Work profile: user $U, owned by Shelter"
P=com.shelter.sample; A="$WORK/apks"
has() { dev shell dumpsys package "$P.$2" | grep -q "^    User $1:.* installed=true"; }
put() { # user app [extra options and files]
    local u=$1 n=$2; shift 2
    has "$u" "$n" && return 0
    case "$n" in
        splitapp) dev install-multiple --user "$u" "$A/splitapp.apk" "$A/splitapp.config.en.apk";;
        oldapp) dev install --user "$u" --bypass-low-target-sdk-block "$A/oldapp.apk";;
        *) dev install --user "$u" "$A/$n.apk";;
    esac >/dev/null || die "Cannot install $n for user $u"
}
seed() { # user app note counter. The app ignores this if it has data already
    dev shell "am broadcast --user $1 -f 0x20 -n $P.$2/com.shelter.sample.SampleActivity\\\$SeedReceiver --es note '$3' --ei counter $4" >/dev/null
}
for a in notes tasks diary; do put 0 $a; done
for a in notes tasks workmail vault splitapp large oldapp; do put "$U" $a; done
seed 0 notes "PERSONAL note, must survive" 100;  seed "$U" notes "WORK note, will be deleted" 5
seed 0 tasks "PERSONAL task" 200;                seed "$U" tasks "WORK task" 7
seed 0 diary "PERSONAL diary" 300;               seed "$U" workmail "WORK mail draft" 9
seed "$U" splitapp "WORK split data" 11;         seed "$U" large "WORK large data" 13
if ! dev shell dumpsys package $P.vault | grep -q "User $U:.*hidden=true"; then
    seed "$U" vault "WORK vault secret" 15
    sleep 1
    # Same flag that Shelter's "Freeze" sets. Needs root, which the Play Store image doesn't have
    dev shell su 0 pm hide --user "$U" $P.vault >/dev/null 2>&1
    dev shell dumpsys package $P.vault | grep -q "User $U:.*hidden=true" || say "Please freeze Sample Vault in Shelter by yourself"
fi
dev shell sync
say "Sample apps are ready"
