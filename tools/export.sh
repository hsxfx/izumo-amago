#!/usr/bin/env bash
# Build Windows x86_64 exe and Android arm64 apk for 出云尼子.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
ANDROID_HOME="${ANDROID_HOME:-$HOME/android-sdk}"
JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/java-21-openjdk-amd64}"
KEYSTORE_DIR="$ROOT/android/keystore"
DEBUG_KEYSTORE="$KEYSTORE_DIR/debug.keystore"
EDITOR_SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.8.tres"

mkdir -p "$ROOT/build/windows" "$ROOT/build/android" "$KEYSTORE_DIR"

if [[ ! -f "$DEBUG_KEYSTORE" ]]; then
  keytool -genkeypair -v \
    -keystore "$DEBUG_KEYSTORE" \
    -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass android -keypass android \
    -dname "CN=Izumo Amago Debug,O=hsxfx,C=CN"
fi

mkdir -p "$(dirname "$EDITOR_SETTINGS")"
python3 - "$EDITOR_SETTINGS" "$ANDROID_HOME" "$JAVA_HOME" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
sdk, java = sys.argv[2], sys.argv[3]
text = path.read_text(encoding="utf-8") if path.exists() else "[gd_resource type=\"EditorSettings\" format=3]\n\n[resource]\n"
def upsert(src, key, value):
    line = f'{key} = "{value}"'
    if key + " =" in src:
        import re
        return re.sub(rf'^{re.escape(key)} = ".*"$', line, src, flags=re.M)
    return src.rstrip() + "\n" + line + "\n"
text = upsert(text, "export/android/android_sdk_path", sdk)
text = upsert(text, "export/android/java_sdk_path", java)
path.write_text(text, encoding="utf-8")
PY

export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$DEBUG_KEYSTORE"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android"

"$GODOT" --headless --path "$ROOT" --import
"$GODOT" --headless --path "$ROOT" --export-release "Windows" "$ROOT/build/windows/izumo-amago.exe"
"$GODOT" --headless --path "$ROOT" --export-debug "Android" "$ROOT/build/android/izumo-amago.apk"

echo "Windows: $ROOT/build/windows/izumo-amago.exe"
echo "Android: $ROOT/build/android/izumo-amago.apk"
file "$ROOT/build/windows/izumo-amago.exe" || true
ls -lh "$ROOT/build/windows/izumo-amago.exe" "$ROOT/build/android/izumo-amago.apk"
