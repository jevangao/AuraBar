#!/usr/bin/env bash
set -euo pipefail

CONFIG="${1:-release}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="AuraBar"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/${APP_NAME}.app"

cd "$ROOT_DIR"

echo "==> 正在构建 $APP_NAME ($CONFIG)..."
if [[ -n "${SWIFT_BUILD_FLAGS:-}" ]]; then
  # shellcheck disable=SC2086
  swift build -c "$CONFIG" $SWIFT_BUILD_FLAGS
  # shellcheck disable=SC2086
  BIN_PATH="$(swift build -c "$CONFIG" $SWIFT_BUILD_FLAGS --show-bin-path)/$APP_NAME"
else
  swift build -c "$CONFIG"
  BIN_PATH="$(swift build -c "$CONFIG" --show-bin-path)/$APP_NAME"
fi
if [[ ! -f "$BIN_PATH" ]]; then
  echo "错误：未找到构建产物 $BIN_PATH" >&2
  exit 1
fi

echo "==> 正在组装 $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>AuraBar</string>
    <key>CFBundleIdentifier</key>
    <string>com.aurabar.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>AuraBar</string>
    <key>CFBundleDisplayName</key>
    <string>AuraBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>AuraBar 需要与 Apple Music 通信，以实时显示当前播放曲目、专辑封面、歌词进度并提供播放控制。</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

echo "==> 执行本地 ad-hoc 签名..."
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "==> 完成！可通过以下命令运行："
echo "    open \"$APP_BUNDLE\""
