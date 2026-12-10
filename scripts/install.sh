#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="1.0.0"
BUNDLE_ID="io.github.zhaoyizhang-ai.capsswitch"
APP_DIR="${HOME}/Applications/CapsSwitch.app"
BIN_DIR="${HOME}/.local/bin"
CONFIG_DIR="${HOME}/.config/capsswitch"
CONFIG_FILE="${CONFIG_DIR}/config.json"
LAUNCH_AGENT_DIR="${HOME}/Library/LaunchAgents"
LAUNCH_AGENT_PLIST="${LAUNCH_AGENT_DIR}/${BUNDLE_ID}.plist"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "Error: swiftc not found. Please install Xcode Command Line Tools:" >&2
  echo "  xcode-select --install" >&2
  exit 1
fi

echo "==> Compiling CapsSwitch v${VERSION} natively..."
mkdir -p "${APP_DIR}/Contents/MacOS" "${BIN_DIR}" "${CONFIG_DIR}" "${LAUNCH_AGENT_DIR}"

swiftc -O \
  -framework Cocoa \
  -framework ApplicationServices \
  -framework CoreGraphics \
  -framework IOKit \
  "${REPO_DIR}/Sources/CapsSwitch.swift" \
  -o "${APP_DIR}/Contents/MacOS/CapsSwitch"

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

echo "==> Ad-hoc code signing ${APP_DIR}..."
codesign --force --sign - --identifier "${BUNDLE_ID}" "${APP_DIR}"

echo "==> Installing CLI to ${BIN_DIR}/capsswitch..."
install -m 755 "${REPO_DIR}/bin/capsswitch" "${BIN_DIR}/capsswitch"

if [ ! -f "${CONFIG_FILE}" ]; then
  echo "==> Creating starter config at ${CONFIG_FILE}..."
  cp "${REPO_DIR}/config.example.json" "${CONFIG_FILE}"
else
  echo "==> Keeping existing config at ${CONFIG_FILE}"
fi

echo "==> Configuring LaunchAgent (auto-start at login)..."
cat > "${LAUNCH_AGENT_PLIST}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${BUNDLE_ID}</string>
  <key>AssociatedBundleIdentifiers</key>
  <array>
    <string>${BUNDLE_ID}</string>
  </array>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/open</string>
    <string>-gja</string>
    <string>${APP_DIR}</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>LimitLoadToSessionType</key>
  <string>Aqua</string>
</dict>
</plist>
EOF

UID_NUM="$(id -u)"
launchctl bootout "gui/${UID_NUM}" "${LAUNCH_AGENT_PLIST}" 2>/dev/null || true
killall CapsSwitch 2>/dev/null || true
sleep 0.2
launchctl bootstrap "gui/${UID_NUM}" "${LAUNCH_AGENT_PLIST}" 2>/dev/null || open -gja "${APP_DIR}"

echo ""
echo "CapsSwitch v${VERSION} installed successfully!"
echo "  App:    ${APP_DIR}"
echo "  CLI:    ${BIN_DIR}/capsswitch"
echo "  Config: ${CONFIG_FILE}"
echo ""
if [[ ":${PATH}:" != *":${BIN_DIR}:"* ]]; then
  echo "Note: Add ${BIN_DIR} to your PATH (e.g. in ~/.zshrc):"
  echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
  echo ""
fi
echo "Next step: Grant Accessibility permission so CapsSwitch can intercept Caps Lock:"
echo "  capsswitch grant"
echo "  (System Settings -> Privacy & Security -> Accessibility -> toggle CapsSwitch ON)"
