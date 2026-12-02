# lxmf-webchat-app

A small LXMF chat client for [Reticulum](https://github.com/markqvist/Reticulum) that you use in a browser. It is light enough for a Raspberry Pi Zero 2W. It runs headless next to `rnsd` and serves its pages over HTTP and WebSocket.

This is the LXMF client that runs on **raspi20** (Pi Zero 2W + RAK4631 RNode). The full raspi20 build, with the SDR waterfall, node map and landing page, is in [pi-mesh-node-full](https://github.com/fotografm/pi-mesh-node-full). This repo holds only the chat module.

Thanks to Mark Qvist and the Reticulum/LXMF contributors.

## What it does

- **LXMF identity:** created on first run in `~/lxmf-storage/identity`. This file *is* the node's address. Back it up.
- **Announces:** the node announces itself as `DISPLAY_NAME` every 15 minutes. The **Announce Now** button sends one straight away.
- **Announce list:** nodes heard, with hop count and time since last heard. Chat partners from the message database are merged in, so the list survives a restart.
- **Messages:** send and receive LXMF messages, with delivery receipts. The history is kept in SQLite (`~/messages.db`).
- **Dedup:** MeshChat nodes that show up under several addresses are merged into one conversation, matched by display name. After a rename, an old name can stay until that node announces again.
- **Names:** LXMF announces carry a msgpack list `[name, stamp_cost, ...]` (LXMF ≥ 1.3 adds more items and trailing data); NomadNet nodes and old LXMF send plain UTF-8. The name is read as msgpack only when the first byte is a list marker (0x90–0x9f), and only the first object is used, so LXMF 1.3 names don't fall back to the hash and plain-text names aren't misread as numbers. Propagation nodes announce `[enabled, timebase, ..., {1: name}]`: the name is in the metadata map under integer key 1, and msgpack refuses integer map keys unless `strict_map_key=False` (otherwise the raw bytes were shown, e.g. garbage before "Ding loramesh.org propagation"). Conversations whose sender wasn't in the announce list when a message arrived (e.g. right after an rns-web restart) take the name from Reticulum's stored announce data (`known_name()`); message times stay the sender's own, so a node with a wrong clock shows up as such.
- **Noise floor:** the RNode's noise floor is read from `rnstatus` once a second and pushed to the page.
- **Terminal:** a browser terminal (xterm.js, PTY), one session at a time.
- **Page size control:** A− 100% A+ in the bottom right corner (`textsize.js`), remembered per port.

## Ports

| Port | What |
|------|------|
| 8082 | Chat + announces page (`rns-index.html`) |
| 8083 | WebSocket: live events and commands |
| 8084 | Combined page. Its iframes expect a waterfall on :8080 and a node map on :8086, as in pi-mesh-node-full |
| 8085 | WebSocket: terminal PTY |
| 8087 | Full-page terminal |

## Requirements

- Debian/Raspbian 12, Python 3.11, user `user`. The paths `/home/user/...` are fixed in `rns-web.py` and the service file.
- **rnsd running as a shared instance**, which owns the radio. rns-web connects to it and does not open the radio itself. Radio settings live in `~/.reticulum/config`.
- Internet during install only, for pip and the xterm.js download. After that it runs offline.

## Install

```
git clone https://github.com/fotografm/lxmf-webchat-app.git
cd lxmf-webchat-app
bash install.sh
```

The installer creates the venv `~/rns-web-venv` with rns 1.5.7 and LXMF 1.2.1, the versions running on raspi20. It copies the files to `~/`, downloads xterm.js and enables `rns-web.service`.

## Settings

Edit the top of `~/rns-web.py`, then run `sudo systemctl restart rns-web`:

- `DISPLAY_NAME` is the name you announce (default `raspi20`)
- `ANNOUNCE_INTERVAL` is in seconds (default 900)
- the ports

The docstring at the top of `rns-web.py` still lists the older rns 1.1.3 / LXMF 0.9.3 pins. The file is kept byte-identical to the copy running on raspi20. The code works unchanged on 1.5.7 / 1.2.1.

## Files

| File | Purpose |
|------|---------|
| `rns-web.py` | The server (HTTP, WebSocket, LXMF, terminal) |
| `rns-index.html` | Chat page |
| `textsize.js` | Page size control |
| `systemd/rns-web.service` | Service unit |
| `install.sh` | Installer |

## Troubleshooting

- `journalctl -u rns-web -f`
- No announces or messages: run `~/rns-web-venv/bin/rnstatus` and check that the RNode interface is up. Restart `rnsd`, then `rns-web`.

## License

MIT
