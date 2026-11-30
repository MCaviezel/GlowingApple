#!/bin/bash
# One-time setup: lets your user run exactly the three Apple-logo commands
# with sudo but without a password, so the menu bar app (and its schedule)
# can switch the logo silently. Nothing else is allowed.
#
#   ./install-helper.sh            install the rule (asks for your password once)
#   ./install-helper.sh uninstall  remove it again
set -euo pipefail

RULE_FILE=/etc/sudoers.d/glowing-apple

if [[ $EUID -ne 0 ]]; then
  exec sudo "$0" "$@"
fi

TARGET_USER="${SUDO_USER:-}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
  echo "Bitte als normaler Benutzer starten (nicht als root): ./install-helper.sh" >&2
  exit 1
fi

if [[ "${1:-}" == "uninstall" ]]; then
  rm -f "$RULE_FILE"
  echo "Entfernt: $RULE_FILE"
  exit 0
fi

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
cat > "$TMP" <<EOF
# Glowing Apple menu bar app – switch the illuminated Apple logo without a password.
$TARGET_USER ALL=(root) NOPASSWD: /usr/bin/defaults write com.apple.CoreBrightness LEBacklightMode -int 0
$TARGET_USER ALL=(root) NOPASSWD: /usr/bin/defaults delete com.apple.CoreBrightness LEBacklightMode
$TARGET_USER ALL=(root) NOPASSWD: /usr/bin/defaults read com.apple.CoreBrightness LEBacklightMode
EOF

visudo -cf "$TMP" >/dev/null
install -m 0440 -o root -g wheel "$TMP" "$RULE_FILE"
echo "Installiert für Benutzer '$TARGET_USER': $RULE_FILE"
