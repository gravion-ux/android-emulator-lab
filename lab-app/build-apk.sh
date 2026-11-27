#!/usr/bin/env bash
# build-apk.sh — build the lab APK with SDK command-line tools only
# (aapt2 + javac + d8 + zipalign + apksigner). No Gradle required.
# Output: lab-app/build/gravion-lab.apk (debug-signed).
set -euo pipefail

API_LEVEL="${API_LEVEL:-34}"
SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
HERE="$(cd "$(dirname "$0")" && pwd)"
BUILD="$HERE/build"
ANDROID_JAR="$SDK_ROOT/platforms/android-${API_LEVEL}/android.jar"
BUILD_TOOLS="$SDK_ROOT/build-tools/${API_LEVEL}.0.0"

for f in "$ANDROID_JAR" "$BUILD_TOOLS/aapt2" "$BUILD_TOOLS/d8" "$BUILD_TOOLS/zipalign" "$BUILD_TOOLS/apksigner"; do
  if [ ! -e "$f" ]; then
    echo "missing: $f — run scripts/setup-sdk.sh first" >&2
    exit 1
  fi
done

mkdir -p "$BUILD/classes" "$BUILD/dex"

echo "[1/5] aapt2 link"
"$BUILD_TOOLS/aapt2" link \
  -o "$BUILD/base.apk" \
  -I "$ANDROID_JAR" \
  --manifest "$HERE/AndroidManifest.xml" \
  --min-sdk-version 26 \
  --target-sdk-version "$API_LEVEL"

echo "[2/5] javac"
javac -cp "$ANDROID_JAR" -d "$BUILD/classes" \
  "$HERE/src/com/gravion/lab/MainActivity.java"

echo "[3/5] d8"
"$BUILD_TOOLS/d8" --lib "$ANDROID_JAR" --output "$BUILD/dex" \
  "$BUILD/classes/com/gravion/lab/MainActivity.class"

echo "[4/5] package + zipalign"
cp "$BUILD/base.apk" "$BUILD/unsigned.apk"
(cd "$BUILD/dex" && zip -q "$BUILD/unsigned.apk" classes.dex)
"$BUILD_TOOLS/zipalign" -f 4 "$BUILD/unsigned.apk" "$BUILD/aligned.apk"

echo "[5/5] debug sign"
if [ ! -f "$BUILD/debug.keystore" ]; then
  keytool -genkeypair -keystore "$BUILD/debug.keystore" \
    -storepass android -keypass android -alias androiddebugkey \
    -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 \
    -validity 10000 >/dev/null 2>&1
fi
"$BUILD_TOOLS/apksigner" sign \
  --ks "$BUILD/debug.keystore" --ks-pass pass:android \
  --out "$BUILD/gravion-lab.apk" "$BUILD/aligned.apk"

echo "built: $BUILD/gravion-lab.apk"
