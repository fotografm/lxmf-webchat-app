#!/bin/bash
# install.sh — installs lxmf-webchat-app (rns-web.py) for user "user"
# Tested on Raspberry Pi Zero 2W, Raspbian 12 (bookworm).
# Run from the repo folder:  bash install.sh

set -e
cd "$(dirname "$0")"
DEST="$HOME"
VENV="$DEST/rns-web-venv"

echo "=== lxmf-webchat-app install ==="

echo "[1/5] System packages..."
sudo apt-get update -q
sudo apt-get install -y python3 python3-venv python3-pip libffi-dev curl

echo "[2/5] Python venv at $VENV..."
[ -d "$VENV" ] || python3 -m venv "$VENV"

# Versions as running on raspi20 since 2026-10-15
echo "[3/5] Python packages..."
"$VENV/bin/pip" install --upgrade pip --quiet
"$VENV/bin/pip" install --quiet \
    "rns==1.5.7" "LXMF==1.2.1" "peewee==3.19.0" \
    "msgpack==1.1.2" "websockets==16.0"
"$VENV/bin/pip" show rns LXMF websockets | grep -E "^(Name|Version):"

echo "[4/5] Program files + xterm.js (for the offline terminal)..."
cp rns-web.py rns-index.html textsize.js "$DEST/"
chmod +x "$DEST/rns-web.py"

get() {  # get <dest> <url> <min bytes>
    if [ -f "$1" ] && [ "$(stat -c%s "$1")" -gt "$3" ]; then
        echo "    $1 present, skipping"; return
    fi
    curl -fsSL -o "$1" "$2"
    [ "$(stat -c%s "$1")" -gt "$3" ] || { echo "ERROR: $1 too small"; exit 1; }
    echo "    $1 OK"
}
J=https://cdn.jsdelivr.net/npm
get "$DEST/xterm.min.js"     "$J/xterm@5.3.0/lib/xterm.js" 100000
get "$DEST/xterm.min.css"    "$J/xterm@5.3.0/css/xterm.css" 1000
get "$DEST/addon-fit.min.js" "$J/xterm-addon-fit@0.8.0/lib/xterm-addon-fit.js" 1000

echo "[5/5] systemd service..."
sudo cp systemd/rns-web.service /etc/systemd/system/rns-web.service
sudo systemctl daemon-reload
sudo systemctl enable --now rns-web

IP=$(hostname -I | awk '{print $1}')
echo ""
echo "=== Done ==="
echo "Chat page:   http://$IP:8082"
echo "Terminal:    http://$IP:8087"
echo "Status:      sudo systemctl status rns-web"
echo "Logs:        journalctl -u rns-web -f"
