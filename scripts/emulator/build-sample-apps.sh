#!/usr/bin/env bash
# Builds the sample apps from sample-app/ without Gradle
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
set -e
OUT="$WORK/apks"; TMP="$WORK/tmp"; BT="$ANDROID_HOME/build-tools/35.0.0"; JAR="$ANDROID_HOME/platforms/android-35/android.jar"
SRC="$HERE/sample-app/SampleActivity.java"
[ -f "$OUT/done" ] && [ "$OUT/done" -nt "$SRC" ] && [ "$OUT/done" -nt "${BASH_SOURCE[0]}" ] && { say "Sample apps are up to date"; exit 0; }
say "Building sample apps"
rm -rf "$TMP"; mkdir -p "$OUT" "$TMP/classes"
# Keep the key: with a different one the installed apps could not be updated
[ -f "$WORK/samples.jks" ] || keytool -genkeypair -keystore "$WORK/samples.jks" -storepass samples -keypass samples \
    -alias a -keyalg RSA -keysize 2048 -validity 9999 -dname CN=ShelterSamples 2>/dev/null
"$JAVA_HOME/bin/javac" -nowarn -source 8 -target 8 -bootclasspath "$JAR:$BT/core-lambda-stubs.jar" -d "$TMP/classes" "$SRC" 2>&1 | grep -v -i "warning\|^Note" || true
[ -f "$TMP/classes/com/shelter/sample/SampleActivity.class" ] || die "Compilation failed"
"$BT/d8" --min-api 30 --lib "$JAR" --output "$TMP" $(find "$TMP/classes" -name '*.class')

finish() { # dir name
    "$BT/zipalign" -f 4 "$1/u.apk" "$1/a.apk"
    "$BT/apksigner" sign --ks "$WORK/samples.jks" --ks-pass pass:samples --out "$OUT/$2.apk" "$1/a.apk"
    rm -f "$OUT/$2.apk.idsig"
}
app() { # name label color letter target padding(MB)
    local d="$TMP/$1"; mkdir -p "$d/res/drawable" "$d/assets"
    cat > "$d/res/drawable/icon.xml" <<X
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="48dp" android:height="48dp" android:viewportWidth="48" android:viewportHeight="48">
<path android:fillColor="$3" android:pathData="M0,0h48v48h-48z"/><path android:strokeColor="#fff" android:strokeWidth="4" android:pathData="$4"/></vector>
X
    cat > "$d/AndroidManifest.xml" <<X
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.shelter.sample.$1" android:versionCode="1" android:versionName="1.0">
<uses-sdk android:minSdkVersion="22" android:targetSdkVersion="$5"/>
<application android:label="$2" android:icon="@drawable/icon" android:allowBackup="false" android:theme="@android:style/Theme.Material.Light.NoActionBar">
<activity android:name="com.shelter.sample.SampleActivity" android:exported="true"><intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter></activity>
<receiver android:name="com.shelter.sample.SampleActivity\$SeedReceiver" android:exported="true"/>
</application></manifest>
X
    "$BT/aapt2" compile --dir "$d/res" -o "$d/res.zip"
    "$BT/aapt2" link --manifest "$d/AndroidManifest.xml" -I "$JAR" "$d/res.zip" -o "$d/u.apk"
    [ "$6" = 0 ] || { head -c "$6M" /dev/urandom > "$d/assets/data.bin"; (cd "$d" && zip -q0 u.apk assets/data.bin); }
    (cd "$TMP" && zip -q "$d/u.apk" classes.dex)
    finish "$d" "$1"
}
N="M15,36V12L33,36V12"; T="M12,13H36M24,13V37"; M="M12,36V13L24,28L36,13V36"; V="M13,12L24,36L35,12"
P="M17,37V13H31V25H17"; L="M17,12V35H33"; D="M16,12V36H26L33,30V18L26,12Z"; O="M14,14H34V34H14Z"
app notes    "Sample Notes"     "#1565c0" "$N" 34 0
app tasks    "Sample Tasks"     "#2e7d32" "$T" 34 0
app workmail "Sample Work Mail" "#c62828" "$M" 34 0
app vault    "Sample Vault"     "#6a1b9a" "$V" 34 0
app splitapp "Sample Split App" "#ef6c00" "$P" 34 1
app large    "Sample Large App" "#00838f" "$L" 34 40
app diary    "Sample Diary"     "#ad1457" "$D" 34 0
app oldapp   "Sample Old App"   "#5d4037" "$O" 22 0
d="$TMP/split"; mkdir -p "$d/assets"
echo '<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.shelter.sample.splitapp" android:versionCode="1" split="config.en"><uses-sdk android:minSdkVersion="22" android:targetSdkVersion="34"/><application android:hasCode="false"/></manifest>' > "$d/AndroidManifest.xml"
"$BT/aapt2" link --manifest "$d/AndroidManifest.xml" -I "$JAR" -o "$d/u.apk"
head -c 1M /dev/urandom > "$d/assets/split.bin"; (cd "$d" && zip -q0 u.apk assets/split.bin); finish "$d" splitapp.config.en
rm -rf "$TMP"; touch "$OUT/done"
