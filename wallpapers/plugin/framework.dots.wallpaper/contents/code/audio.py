#!/usr/bin/env python3
# Dotware wallpaper: hears the music for the dunes.
#
# Started by the wallpaper only while music plays and the desktop can be seen. Taps the sound going to the speakers
# (the default output's monitor, through parec) at a low sample rate, and 40 times a second sends three numbers to the
# wallpaper over a WebSocket on 127.0.0.1: loudness and bass (0..1), and a hit (0, or 0.3..1 for how hard it was). Only
# those numbers leave this script; no sound is kept or sent anywhere. It quits when the wallpaper disconnects, when
# nobody connects within a few seconds, or when the sound tap stops.
#
# The window glow's "Pulse to music" helper (framework-dots-beat) imports this file for the same sound tap, hit
# detector and WebSocket, so the two always hear the music the same way.
#
# usage: audio.py PORT
import array, base64, hashlib, math, select, socket, subprocess, sys

RATE, CHUNK = 4000, 100                      # 4000 samples a second is plenty for this; 100 = 25 ms


def handshake(conn):
    """Answers a WebSocket upgrade (RFC 6455, just enough for one local client). Returns the path asked for, or None.
    A web page's connection always says which site it's from (Origin); ours never does, so those are turned away."""
    conn.settimeout(3)
    req = b""
    while b"\r\n\r\n" not in req:
        try:
            part = conn.recv(4096)
        except OSError:                      # connected, but said nothing
            return None
        if not part or len(req) > 16384:
            return None
        req += part
    lines = req.decode("latin-1").split("\r\n")
    key = ""
    for line in lines:
        if line.lower().startswith("sec-websocket-key:"):
            key = line.split(":", 1)[1].strip()
        elif line.lower().startswith("origin:"):
            return None
    if not key:
        return None
    accept = base64.b64encode(hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
    conn.sendall(("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                  "Sec-WebSocket-Accept: %s\r\n\r\n" % accept).encode())
    conn.settimeout(None)
    parts = lines[0].split(" ")
    return parts[1] if len(parts) > 1 else "/"


def send(conn, text):
    data = text.encode()
    conn.sendall(bytes([0x81, len(data)]) + data)      # one short text frame (always under 126 bytes)


def close(conn):
    try:
        conn.sendall(bytes([0x88, 0]))                  # close frame
    except OSError:
        pass


def graph_latency_ms():
    # PipeWire runs all audio in one shared buffer size (the "quantum") and resizes it for the stream that asks for the
    # least latency; resizing makes playing music hiccup. So ask for exactly the size it already uses: then nothing
    # changes when listening starts or stops. (1024 samples at 48 kHz, 22 ms, unless the system is set otherwise.)
    try:
        out = subprocess.run(["pw-metadata", "-n", "settings", "0"], capture_output=True, text=True, timeout=2).stdout
        val = {}
        for line in out.splitlines():
            if "key:'" in line and "value:'" in line:
                val[line.split("key:'")[1].split("'")[0]] = line.split("value:'")[1].split("'")[0]
        q = int(val.get("clock.force-quantum", "0")) or int(val.get("clock.quantum", "1024"))
        rate = int(val.get("clock.force-rate", "0")) or int(val.get("clock.rate", "48000"))
        return max(5, min(200, int(q * 1000 / rate) + 1))
    except (OSError, ValueError, subprocess.SubprocessError):
        return 22


def open_tap(name):
    """The sound going to the speakers, mono at RATE, or None without parec."""
    try:
        return subprocess.Popen(["parec", "--device=@DEFAULT_MONITOR@", "--format=s16le", "--rate=%d" % RATE, "--channels=1",
                                 "--latency-msec=%d" % graph_latency_ms(), "--client-name=" + name],
                                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    except OSError:
        return None


def chunks(tap, conn):
    """The sound, CHUNK samples at a time, until the tap stops or the client closes the connection or goes away."""
    while True:
        raw = tap.stdout.read(CHUNK * 2)
        if len(raw) < CHUNK * 2:
            return
        if select.select([conn], [], [], 0)[0]:
            got = conn.recv(1024)
            if not got or got[0] & 0x0F == 0x8:
                return
        yield array.array("h", raw)


def bandpass(f0, q):
    w = 2 * math.pi * f0 / RATE
    al = math.sin(w) / (2 * q)
    a0 = 1 + al
    return (al / a0, -al / a0, -2 * math.cos(w) / a0, (1 - al) / a0)


class Hits:
    # Hits (kicks, snares, anything punchy): a sudden rise of energy in any of three bands, compared with how jumpy the
    # last second has been. Works for sustained, heavy bass too, where "the bass got louder" alone misses most beats.
    def __init__(self):
        self.f = [bandpass(f, q) for f, q in ((70, 1.0), (300, 0.9), (1200, 0.8))]
        self.z = [[0.0] * 4 for _ in self.f]
        self.prev = [0.0] * 3
        self.hist = []
        self.since = 99

    def feed(self, s, loud):
        logs = []
        for k, (b0, b2, a1, a2) in enumerate(self.f):
            x1, x2, y1, y2 = self.z[k]
            acc = 0.0
            for x in s:
                y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
                x2, x1, y2, y1 = x1, x, y1, y
                acc += y * y
            self.z[k] = [x1, x2, y1, y2]
            logs.append(math.log(0.1 + math.sqrt(acc / len(s)) / 327.68))
        o = sum(max(0.0, l - p) * w for l, p, w in zip(logs, self.prev, (1.4, 1.0, 0.8)))   # the kick counts a bit more
        self.prev = logs
        h = self.hist
        mean = sum(h) / len(h) if h else 0.0
        sd = math.sqrt(sum((v - mean) ** 2 for v in h) / len(h)) if h else 0.0
        h.append(o)
        del h[:-RATE // CHUNK]                          # keep the last second
        self.since += 1
        if loud and o > 0.25 and o > mean + 1.3 * sd and self.since * CHUNK > RATE * 0.12:
            self.since = 0
            return 0.3 + 0.7 * min(1.0, (o - mean) / (3 * sd + 1e-6))
        return 0.0


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        srv.bind(("127.0.0.1", int(sys.argv[1])))
    except OSError:
        sys.exit(3)                              # port taken: the wallpaper tries another
    srv.listen(1)
    srv.settimeout(6)
    try:
        conn, _ = srv.accept()
    except socket.timeout:
        sys.exit(0)
    srv.close()
    if handshake(conn) is None:
        sys.exit(0)
    tap = open_tap("Dotware wallpaper")
    if not tap:
        sys.exit(2)                              # no parec: the dunes just don't hear the music

    a = 1 - math.exp(-2 * math.pi * 150 / RATE)        # low-pass at 150 Hz: the bass
    lp = 0.0
    peak_l, peak_b = 0.05, 0.05                        # loudest lately, so quiet and loud songs both fill 0..1
    bass_env = level_env = 0.0
    hits = Hits()
    try:
        for s in chunks(tap, conn):
            sq = sb = 0.0
            for x in s:
                lp += a * (x - lp)
                sq += x * x
                sb += lp * lp
            level = math.sqrt(sq / CHUNK) / 32768
            bass = math.sqrt(sb / CHUNK) / 32768
            peak_l = max(level, peak_l * 0.998, 0.01)
            peak_b = max(bass, peak_b * 0.998, 0.01)
            nl, nb = min(1.0, level / peak_l), min(1.0, bass / peak_b)
            level_env = nl if nl > level_env else level_env * 0.92 + nl * 0.08
            bass_env = nb if nb > bass_env else bass_env * 0.84 + nb * 0.16
            hit = hits.feed(s, nl > 0.12)              # ignore what's much quieter than the music has lately been
            send(conn, "%.3f %.3f %.2f" % (level_env, bass_env, hit))
    except (BrokenPipeError, ConnectionResetError, OSError):
        pass
    finally:
        tap.kill()


if __name__ == "__main__":
    main()
