#!/bin/sh
# Install hyprdial for the current user, or remove it with --uninstall.
set -eu
cd "$(dirname "$0")"
data=$HOME/.local/share/hyprdial
bin=$HOME/.local/bin/hyprdial
conf=$HOME/.config/hyprdial/config.json
app=$HOME/.local/share/applications/hyprdial.desktop
unit=$HOME/.config/systemd/user/hyprdial.service
rule=/etc/udev/rules.d/70-hyprdial.rules

if [ "${1:-}" = --uninstall ]; then
    systemctl --user disable --now hyprdial.service 2>/dev/null || true
    for f in shell/*; do rm -f "$data/${f##*/}"; done
    rm -f "$bin" "$unit" "$app"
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

# A running copy would try to reload half-copied files.
systemctl --user stop hyprdial.service 2>/dev/null || true
for f in shell/*.qml shell/*.py; do install -Dm644 "$f" "$data/${f##*/}"; done
install -Dm755 hyprdial "$bin"
install -Dm644 hyprdial.service "$unit"
install -Dm644 hyprdial.desktop "$app"
sed -i "s|^Exec=hyprdial|Exec=\"$bin\"|" "$app"
[ -e "$conf" ] || install -Dm644 config.example.json "$conf"

systemctl --user daemon-reload
systemctl --user enable hyprdial.service
systemctl --user restart hyprdial.service

echo "Installed. Try: hyprdial toggle, or hyprdial settings"
if ! cmp -s 70-hyprdial.rules "$rule"; then
    cat <<EOF

To use the button of a Logitech LIFT B, allow access to the mouse once:

  sudo install -m644 "$PWD/70-hyprdial.rules" $rule && sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=hidraw
EOF
fi
