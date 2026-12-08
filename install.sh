#!/bin/sh
# Install hyprdial for the current user, or remove it with --uninstall.
set -eu
cd "$(dirname "$0")"
data=$HOME/.local/share/hyprdial
bin=$HOME/.local/bin/hyprdial
conf=$HOME/.config/hyprdial/config.json
unit=$HOME/.config/systemd/user/hyprdial.service
rule=/etc/udev/rules.d/70-hyprdial.rules

if [ "${1:-}" = --uninstall ]; then
    systemctl --user disable --now hyprdial.service 2>/dev/null || true
    rm -f "$data/shell.qml" "$data/hidpp_button.py" "$bin" "$unit"
    rmdir "$data" 2>/dev/null || true
    systemctl --user daemon-reload
    echo "Removed. Your settings are still in $conf."
    [ ! -e "$rule" ] || echo "To remove the udev rule: sudo rm $rule"
    exit 0
fi

for cmd in qs hyprctl python3; do
    command -v "$cmd" >/dev/null || { echo "Missing: $cmd" >&2; exit 1; }
done
fc-list : family | grep -q 'Material Symbols Rounded' ||
    echo "Warning: the Material Symbols Rounded font is missing, icons will show as text." >&2

install -Dm644 shell/shell.qml "$data/shell.qml"
install -Dm644 shell/hidpp_button.py "$data/hidpp_button.py"
install -Dm755 hyprdial "$bin"
install -Dm644 hyprdial.service "$unit"
[ -e "$conf" ] || install -Dm644 config.example.json "$conf"

systemctl --user daemon-reload
systemctl --user enable hyprdial.service
systemctl --user restart hyprdial.service

echo "Installed. Try: hyprdial toggle"
if ! cmp -s 70-hyprdial.rules "$rule"; then
    cat <<EOF

To use the button of a Logitech LIFT B, allow access to the mouse once:

  sudo install -m644 "$PWD/70-hyprdial.rules" $rule && sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=hidraw
EOF
fi
