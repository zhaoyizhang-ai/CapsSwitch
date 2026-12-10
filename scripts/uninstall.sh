#!/usr/bin/env bash
set -euo pipefail

BUNDLE_ID="io.github.zhaoyizhang-ai.capsswitch"
APP_DIR="${HOME}/Applications/CapsSwitch.app"
CLI_PATH="${HOME}/.local/bin/capsswitch"
DATA_DIR="${HOME}/.local/share/capsswitch"
CONFIG_FILE="${HOME}/.config/capsswitch/config.json"
LAUNCH_AGENT_PLIST="${HOME}/Library/LaunchAgents/${BUNDLE_ID}.plist"
UID_NUM="$(id -u)"

echo "==> Stopping CapsSwitch..."
launchctl bootout "gui/${UID_NUM}" "${LAUNCH_AGENT_PLIST}" 2>/dev/null || true
killall CapsSwitch 2>/dev/null || true

echo "==> Removing app, CLI, and LaunchAgent..."
rm -f "${LAUNCH_AGENT_PLIST}"
rm -rf "${APP_DIR}"
rm -f "${CLI_PATH}"
rm -rf "${DATA_DIR}"

echo "==> Restoring default macOS Caps Lock mapping via hidutil..."
/usr/bin/hidutil property --set '{"UserKeyMapping":[]}' >/dev/null 2>&1 || true

echo ""
echo "CapsSwitch has been uninstalled and Caps Lock has been restored."
if [ -f "${CONFIG_FILE}" ]; then
  echo "Your config file was kept at: ${CONFIG_FILE}"
  echo "To remove it too: rm -rf ~/.config/capsswitch"
fi
