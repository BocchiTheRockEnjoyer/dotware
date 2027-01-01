#!/usr/bin/env python3
"""Writes guy.png, the little battery guy's pictures for guy.frag: python3 guy.py OUT.png [a bigger copy to look at]
guy.js draws them; Qt's own "qml" program runs it."""
import os, re, struct, subprocess, sys, tempfile, zlib
here = os.path.dirname(os.path.abspath(__file__))
qml = next(p for p in ("/usr/lib/qt6/bin/qml", "/usr/lib64/qt6/bin/qml", "/usr/bin/qml6", "/usr/bin/qml") if os.path.exists(p))
with tempfile.TemporaryDirectory() as d:
    f = os.path.join(d, "run.qml")
    open(f, "w").write('import QtQuick\nimport "file://%s/guy.js" as Guy\nItem { Timer { running: true; interval: 1; onTriggered: { try { Guy.all(s => console.log(s)) } catch (e) { console.log("BROKEN", e, e.stack) } Qt.exit(0) } } }' % here)
    r = subprocess.run([qml, f], capture_output=True, text=True, timeout=120, env={**os.environ, "QT_QPA_PLATFORM": "offscreen", "QT_FORCE_STDERR_LOGGING": "1"})
SHEETS = {"chest": (96, 60, 0, 8), "pump": (40, 40, 480, 16)}        # one frame's size, where they start, how many in a row
W, H = 768, 680
im, n = bytearray(W * H * 3), 0
for name, i, data in re.findall(r"FRAME (\w+) (\d+) ([0-9a-f]+)", r.stderr + r.stdout):
    w, h, top, row = SHEETS[name]; i = int(i); n += 1; data = bytes.fromhex(data)
    for y in range(h):
        at = ((top + i // row * h + y) * W + i % row * w) * 3; im[at:at + w * 3] = data[y * w * 3:(y + 1) * w * 3]
if n != 64 + 77: sys.exit("only %d pictures: %s" % (n, (r.stderr + r.stdout)[-800:]))
def png(path, w, h, rgb):
    part = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    rows = b"".join(b"\0" + bytes(rgb[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows, 9)) + part(b"IEND", b""))
png(sys.argv[1], W, H, im)
if len(sys.argv) > 2:       # as it looks half charged
    big = bytearray()
    for y in range(H):
        row = bytearray()
        for x in range(W):
            a, b, k = im[(y * W + x) * 3:(y * W + x) * 3 + 3]; v = b if 0 < k < 125 else a
            row += bytes((30, 30, 46) if not k else (v, v // 2, v // 3)) * 2
        big += row * 2
    png(sys.argv[2], W * 2, H * 2, big)
