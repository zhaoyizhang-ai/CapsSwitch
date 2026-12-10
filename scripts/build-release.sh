#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-1.0.0}"
BUNDLE_ID="io.github.zhaoyizhang-ai.capsswitch"
OUT_DIR="${REPO_DIR}/dist"
STAGE_DIR="${OUT_DIR}/CapsSwitch-${VERSION}-macos-universal"
APP_DIR="${STAGE_DIR}/CapsSwitch.app"

rm -rf "${OUT_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS" "${STAGE_DIR}/bin" "${STAGE_DIR}/scripts"

echo "==> Compiling arm64 slice..."
swiftc -O -target arm64-apple-macosx14.0 \
  -framework Cocoa \
  -framework ApplicationServices \
  -framework CoreGraphics \
  -framework IOKit \
  "${REPO_DIR}/Sources/CapsSwitch.swift" \
  -o "${OUT_DIR}/CapsSwitch-arm64"

echo "==> Compiling x86_64 slice..."
swiftc -O -target x86_64-apple-macosx14.0 \
  -framework Cocoa \
  -framework ApplicationServices \
  -framework CoreGraphics \
  -framework IOKit \
  "${REPO_DIR}/Sources/CapsSwitch.swift" \
  -o "${OUT_DIR}/CapsSwitch-x86_64"

echo "==> Creating Universal Binary with lipo..."
lipo -create -output "${APP_DIR}/Contents/MacOS/CapsSwitch" \
  "${OUT_DIR}/CapsSwitch-arm64" \
  "${OUT_DIR}/CapsSwitch-x86_64"

cat > "${APP_DIR}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>CapsSwitch</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleName</key>
    <string>CapsSwitch</string>
    <key>CFBundleDisplayName</key>
    <string>CapsSwitch</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

codesign --force --sign - --identifier "${BUNDLE_ID}" "${APP_DIR}"

cp "${REPO_DIR}/bin/capsswitch" "${STAGE_DIR}/bin/capsswitch"
chmod 755 "${STAGE_DIR}/bin/capsswitch"
cp "${REPO_DIR}/config.example.json" "${STAGE_DIR}/config.example.json"
cp "${REPO_DIR}/scripts/install.sh" "${STAGE_DIR}/scripts/install.sh"
cp "${REPO_DIR}/scripts/uninstall.sh" "${STAGE_DIR}/scripts/uninstall.sh"
cp "${REPO_DIR}/README.md" "${STAGE_DIR}/README.md"
cp "${REPO_DIR}/README_CN.md" "${STAGE_DIR}/README_CN.md"
cp "${REPO_DIR}/LICENSE" "${STAGE_DIR}/LICENSE"

ZIP_PATH="${OUT_DIR}/CapsSwitch-v${VERSION}-macos-universal.zip"
(cd "${OUT_DIR}" && ditto -c -k --sequesterRsrc --keepParent "CapsSwitch-${VERSION}-macos-universal" "${ZIP_PATH}")

rm -f "${OUT_DIR}/CapsSwitch-arm64" "${OUT_DIR}/CapsSwitch-x86_64"
echo "==> Built release archive: ${ZIP_PATH}"
ls -lh "${ZIP_PATH}"
file "${APP_DIR}/Contents/MacOS/CapsSwitch"
