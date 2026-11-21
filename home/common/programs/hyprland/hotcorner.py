"""Bottom-right hot corner for Hyprland: rest the pointer there to run a command.

Polls the cursor position over Hyprland's socket. Hyprland didn't deliver
pointer events to a layer-shell corner surface, so this avoids one entirely.
The command runs once the pointer has stayed within SIZE px of a monitor's
bottom-right corner for DWELL_MS, and again only after it leaves.

Usage: hotcorner <size-px> <dwell-ms> <command> [args...]
"""

import glob
import json
import os
import socket
import subprocess
import sys
import time

SIZE = int(sys.argv[1])
DWELL = int(sys.argv[2]) / 1000
COMMAND = sys.argv[3:]
POLL = 0.05
MONITOR_REFRESH = 5


def log(msg):
    print(msg, flush=True)


def socket_path():
    runtime = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if sig:
        return f"{runtime}/hypr/{sig}/.socket.sock"
    # Not imported into the service environment: take the newest instance.
    socks = glob.glob(f"{runtime}/hypr/*/.socket.sock")
    if not socks:
        return None
    return max(socks, key=os.path.getmtime)


def query(path, cmd):
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.settimeout(1)
        s.connect(path)
        s.sendall(f"j/{cmd}".encode())
        chunks = []
        while chunk := s.recv(65536):
            chunks.append(chunk)
    return json.loads(b"".join(chunks))


def corners(path):
    # Bottom-right of each monitor in layout coordinates, as cursorpos reports.
    result = []
    for m in query(path, "monitors"):
        w = m["width"] / m["scale"]
        h = m["height"] / m["scale"]
        if m["transform"] % 2:
            w, h = h, w
        result.append((m["name"], m["x"] + w, m["y"] + h))
    return result


def main():
    entered_at = None
    fired = False
    boxes = []
    boxes_at = 0
    path = None

    while True:
        try:
            if path is None or not os.path.exists(path):
                path = socket_path()
                boxes_at = 0
                if path is None:
                    time.sleep(1)
                    continue
            now = time.monotonic()
            if now - boxes_at > MONITOR_REFRESH:
                new = corners(path)
                if new != boxes:
                    log(f"hot corners on {[b[0] for b in new]}")
                boxes = new
                boxes_at = now
            pos = query(path, "cursorpos")
            x, y = pos["x"], pos["y"]
            inside = any(
                right - SIZE <= x <= right and bottom - SIZE <= y <= bottom
                for _, right, bottom in boxes
            )
        except (OSError, ValueError, KeyError) as e:
            log(f"hyprland query failed: {e}")
            path = None
            time.sleep(1)
            continue

        if not inside:
            entered_at = None
            fired = False
        elif entered_at is None:
            entered_at = now
        elif not fired and now - entered_at >= DWELL:
            fired = True
            log(f"run {COMMAND}")
            subprocess.Popen(COMMAND, start_new_session=True)

        time.sleep(POLL)


if __name__ == "__main__":
    main()
