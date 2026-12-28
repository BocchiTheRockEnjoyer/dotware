#!/usr/bin/env python3
# Dotware wallpaper: hands a web page wallpaper its own files, and nothing else.
#
# A page opened straight from the disk could read your other files. So the page is served from here instead, on 127.0.0.1
# under a random name: it can only ask for what's in its own folder. Unless you allow it, every answer also tells the
# browser engine to refuse anything from anywhere else (a Content-Security-Policy), so the page can't use the internet.
# (Two gaps. The rule doesn't cover opening a connection without asking for anything (preconnect), or video calls, WebRTC. page.js takes those away, but a page made to get round it could still
# send a few bytes out. It has nothing of yours to send: only its own files, how loud the music is, and where the pointer is over the desktop.)
# It also gives pages that move to music the loudness of 64 notes, low to high, 30 times a second (Wallpaper Engine's own
# way), only while the wallpaper asks for it; no sound is kept or sent anywhere.
# A Wallpaper Engine scene (scene.pkg, or scene.json) works the same way: the page is then scene.html, which plays it, and it can
# also get Wallpaper Engine's shared files. Scenes never get the internet.
# The pictures, videos and folders you chose in its settings are handed over too, under made-up names: the page never learns where
# they are, and can't ask for any others.
# It quits with Plasma, or when the wallpaper stops saying it's still there.
#
# usage: FD_NAME=NAME web.py PORT PAGE.html|scene.pkg|scene.json online|offline       (the name is a secret, which others could see in the command)
import array, cmath, hashlib, http.server, json, math, mimetypes, os, re, struct, subprocess, sys, threading, time, urllib.parse

import options

PORT, NAME, PAGE, ONLINE = int(sys.argv[1]), os.environ.pop("FD_NAME", ""), os.path.realpath(sys.argv[2]), sys.argv[3] == "online"
DEAF = os.environ.pop("FD_DEAF", "") == "1"       # "move with the beat" is off: a page mustn't get the music by asking for it itself
SCENE = PAGE.lower().endswith((".pkg", ".json"))
ONLINE = ONLINE and not SCENE
HERE = os.path.dirname(os.path.realpath(__file__))
PARENT = os.getppid()
POLICY = ("default-src 'self' data: blob: 'unsafe-inline' 'unsafe-eval'; form-action 'self'; base-uri 'self'; "
          "object-src 'none'")
for ext, kind in ((".js", "text/javascript"), (".mjs", "text/javascript"), (".wasm", "application/wasm"), (".json", "application/json"),
                  (".woff2", "font/woff2"), (".webm", "video/webm"), (".mp4", "video/mp4"), (".ogg", "audio/ogg")):
    mimetypes.add_type(kind, ext)

# the wallpaper's folder: where its project.json is (the page itself can be deeper), or just the page's own
ROOT = os.path.dirname(PAGE) if SCENE else options.root(PAGE)
if options.private(ROOT) or len(NAME) < 20:
    sys.exit(2)
seen = time.monotonic()


def shared():
    """Wallpaper Engine's shared files, in the Steam library the scene is in, or else the usual one"""
    for lib in (ROOT.split("/steamapps/")[0], os.path.expanduser("~/.local/share/Steam"), os.path.expanduser("~/.steam/steam"),
                os.path.expanduser("~/.var/app/com.valvesoftware.Steam/.local/share/Steam")):
        there = os.path.realpath(lib + "/steamapps/common/wallpaper_engine/assets")
        if there.endswith("/wallpaper_engine/assets") and os.path.isdir(there):       # a scene's own folder could hold a link to anywhere
            return there
    return None


ASSETS = shared() if SCENE else None


# ---- how much processor time the browser engine's processes are using ----
def engine_time():
    """seconds used so far by every QtWebEngine process under this Plasma"""
    stat = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            with open("/proc/%s/stat" % pid) as f:
                line = f.read()
        except OSError:
            continue
        rest = line[line.rindex(")") + 2:].split()
        stat[int(pid)] = (line[line.index("(") + 1:line.rindex(")")], int(rest[1]), int(rest[11]) + int(rest[12]))
    total = 0
    for pid, (name, up, used) in stat.items():
        if not name.startswith("QtWebEngine"):
            continue
        while up in stat and up != PARENT:
            up = stat[up][1]
        if up == PARENT:
            total += used
    return total / os.sysconf("SC_CLK_TCK")


# ---- the music ----
RATE, SIZE, NOTES = 16000, 512, 64


def fft(x):
    n = len(x)
    if n == 1:
        return x
    even, odd = fft(x[::2]), fft(x[1::2])
    turned = [TURN[n][k] * odd[k] for k in range(n // 2)]
    return [e + o for e, o in zip(even, turned)] + [e - o for e, o in zip(even, turned)]


TURN = {n: [cmath.exp(-2j * math.pi * k / n) for k in range(n // 2)] for n in (2 ** i for i in range(1, 10))}
SOFT = [0.5 - 0.5 * math.cos(2 * math.pi * i / SIZE) for i in range(SIZE)]
EDGES = [40 * (7600 / 40) ** (i / NOTES) * SIZE / RATE for i in range(NOTES + 1)]


HALF = [cmath.exp(-2j * math.pi * k / SIZE) for k in range(SIZE // 2)]


def spectrum(x):
    """how strong each pitch is: the sound is plain numbers, so two samples share each complex one, for half the work"""
    z = fft([complex(a, b) for a, b in zip(x[::2], x[1::2])])
    return [abs(a + z[-k].conjugate() - 1j * HALF[k] * (a - z[-k].conjugate())) / 2 for k, a in enumerate(z)]


def notes(tap):
    """the loudness of each note, 0 to 1, for every thirtieth of a second of sound"""
    hop, last, peak = RATE // 30, array.array("h", bytes(SIZE * 2)), 200.0
    while True:
        raw = tap.stdout.read(hop * 2)
        if len(raw) < hop * 2:
            return
        last = (last + array.array("h", raw))[-SIZE:]
        if not any(raw):
            yield [0.0] * NOTES
            continue
        f = spectrum([a * b for a, b in zip(last, SOFT)])
        out = []
        for i in range(NOTES):
            a, b = EDGES[i], EDGES[i + 1]
            if b - a < 1:       # low notes are closer together than what can be told apart: in between two of them
                k = int(a)
                v = f[k] + (f[k + 1] - f[k]) * (a - k)
            else:
                v = max(f[int(a):int(b) + 1])
            out.append(v * (1 + i / NOTES * 2))        # high notes are always quieter
        peak = max(peak * 0.995, max(out), 200.0)
        yield [min(1.0, (v / peak) ** 0.7) for v in out]


class Page(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def head(self, code, kind="text/plain; charset=utf-8", size=0, **more):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        if size is not None:
            self.send_header("Content-Length", str(size))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-DNS-Prefetch-Control", "off")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Cache-Control", "no-cache")
        for k, v in more.items():
            self.send_header(k.replace("_", "-"), v)
        self.end_headers()

    def end_headers(self):             # (here, so the server's own error pages have it too: a page could frame one and go online from it)
        if not ONLINE:
            self.send_header("Content-Security-Policy", POLICY)
        super().end_headers()

    def text(self, body, kind="text/plain; charset=utf-8"):
        body = body.encode()
        self.head(200, kind, len(body))
        if self.command != "HEAD":
            self.wfile.write(body)

    def do_HEAD(self):
        self.do_GET()

    def do_GET(self):
        global seen
        path = urllib.parse.unquote(urllib.parse.urlsplit(self.path).path)
        # only our own page knows the name, and only this address (not a website pointed at it)
        if self.headers.get("Host") != "127.0.0.1:%d" % PORT or not path.startswith("/" + NAME + "/"):
            return self.head(404)
        path = path[len(NAME) + 2:]
        if path == ".dotware/ready":
            seen = time.monotonic()
            with open(HERE + "/page.js", encoding="utf-8") as f:
                code = f.read()          # (QML may not read files itself)
            return self.text(json.dumps({"page": ".dotware/scene.html" if SCENE else urllib.parse.quote(os.path.relpath(PAGE, ROOT)), "settings": given(), "code": code}))
        if path == ".dotware/settings":
            return self.text(json.dumps(given()), "application/json")
        if path == "project.json" and os.path.isfile(ROOT + "/project.json"):
            whole = options.load(ROOT + "/project.json")
            if options.inner(whole, "general", "properties"):
                whole["general"]["properties"] = {**whole["general"]["properties"], **given()}
            return self.text(json.dumps(whole), "application/json")      # with your changes: a scene reads them there
        if path == ".dotware/here":
            seen = time.monotonic()
            return self.text("%.2f" % engine_time())
        if path == ".dotware/music" and not DEAF:
            return self.music()
        if SCENE and path.startswith(".dotware/"):
            return self.scene(path[len(".dotware/"):])
        if "dotware-own/" in path:
            file = OWN.get(path.split("dotware-own/")[-1], "")
            return self.file(file) if file else self.head(404)
        self.inside(ROOT, path)

    def inside(self, folder, path):
        """a file, if it's really in that folder"""
        file = os.path.realpath(anycase(folder, path)) if "\0" not in path else ""
        if not file.startswith(folder.rstrip("/") + "/") or not os.path.isfile(file):
            return self.head(404)
        self.file(file)

    def scene(self, path):
        """what scene.html needs: the player, and Wallpaper Engine's shared files the way the player asks for them"""
        if path == "scene.html":
            return self.file(HERE + "/scene.html")
        if path == "webwallgl.js":
            with open(os.path.dirname(HERE) + "/webwallgl/webwallgl.global.min.js", encoding="utf-8") as f:
                return self.text(f.read().replace('"/api/local-assets"', '"/%s/.dotware/shared"' % NAME), "text/javascript; charset=utf-8")
        if path == "shared":
            return self.text(json.dumps({"ok": bool(ASSETS), "roots": [{"id": "we"}] if ASSETS else []}), "application/json")
        if ASSETS and path == "shared/we/materials/index.json":
            top = ASSETS + "/materials/"
            return self.text(json.dumps({"names": [os.path.join(d, f)[len(top):-4] for d, _, files in os.walk(top) for f in files if f.endswith(".tex")]}),
                             "application/json")
        if ASSETS and path.startswith("shared/we/"):
            return self.inside(ASSETS, path[len("shared/we/"):])
        self.head(404)

    def file(self, file):
        kind = mimetypes.guess_type(file)[0] or "application/octet-stream"
        if kind.startswith("text/") and kind != "text/javascript" and "charset" not in kind:
            kind += "; charset=utf-8" if utf8(file) else ""
        try:
            f = open(file, "rb")
        except OSError:
            return self.head(404)
        with f:
            size = os.fstat(f.fileno()).st_size
            # a part of it, which is how videos and sounds are played
            part = re.fullmatch(r"bytes=(\d*)-(\d*)", self.headers.get("Range", ""))
            if part and any(part.groups()):
                a, b = part.groups()
                start, end = (int(a), min(int(b or size - 1), size - 1)) if a else (max(0, size - int(b)), size - 1)
                if start > end:
                    return self.head(416, Content_Range="bytes */%d" % size)
                self.head(206, kind, end - start + 1, Content_Range="bytes %d-%d/%d" % (start, end, size), Accept_Ranges="bytes")
            else:
                start, end = 0, size - 1
                self.head(200, kind, size, Accept_Ranges="bytes")
            if self.command == "HEAD":
                return
            f.seek(start)
            left = end - start + 1
            while left > 0:
                some = f.read(min(left, 262144))
                if not some:
                    self.close_connection = True
                    return
                self.wfile.write(some)
                left -= len(some)

    def music(self):
        self.close_connection = True
        try:
            from audio import graph_latency_ms       # (asks for the buffer size already in use, so the music doesn't hiccup)
            tap = subprocess.Popen(["parec", "--device=@DEFAULT_MONITOR@", "--format=s16le", "--rate=%d" % RATE, "--channels=1",
                                    "--latency-msec=%d" % graph_latency_ms(), "--client-name=Dotware wallpaper"],
                                   stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        except (OSError, ImportError):
            return self.head(404)
        try:
            self.head(200, "text/event-stream", None, Connection="close")
            for n in notes(tap):
                self.wfile.write(("data:" + ",".join("%d" % (v * 100) for v in n) + "\n\n").encode())
        finally:
            tap.kill()
            tap.wait()


def anycase(folder, path):
    """the file's place. Capitals don't matter on Windows, where these were made, so "song.MP3" will do for "Song.mp3"."""
    if os.path.exists(os.path.join(folder, path)):
        return os.path.join(folder, path)
    for part in path.split("/"):
        if part in ("", "."):
            continue
        if part != ".." and not os.path.exists(os.path.join(folder, part)):
            try:
                part = next((n for n in sorted(os.listdir(folder)) if n.lower() == part.lower()), part)
            except OSError:
                pass
        folder = os.path.join(folder, part)
    return folder


def given():
    """the page's settings, with the one Wallpaper Engine adds itself for pages that move to music (some draw nothing without it)"""
    music = options.inner(options.load(ROOT + "/project.json"), "general").get("supportsaudioprocessing") is True
    now = options.settings(ROOT)
    for key, path in options.own(ROOT).items():
        if now[key]["type"] == "directory":
            now[key]["files"], now[key]["value"] = [lend(f) for f in options.inside(path, options.endings(now[key]))], "dotware-own"
        else:
            now[key]["value"] = lend(path)
    return {**({"audioprocessing": {"type": "bool", "value": True}} if music else {}), **now}


OWN = {}


def lend(path):
    """a made-up name for a file of yours, which the page can ask for from now on"""
    name = hashlib.sha256((NAME + path).encode("utf-8", "surrogateescape")).hexdigest()[:20] + os.path.splitext(path)[1].lower()
    OWN[name] = path
    return "dotware-own/" + name


def utf8(file):
    """whether a page is in UTF-8 (older ones say for themselves what they're in)"""
    try:
        with open(file, "rb") as f:
            f.read(200000).decode("utf-8")
        return True
    except UnicodeDecodeError as e:
        return e.start > 199990
    except OSError:
        return False


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, *_):         # the page went away in the middle of an answer
        pass


def broken():
    """a file that's plainly not what it says: a scene.pkg cut short (which would play as a blank), or a page full of zeros"""
    try:
        with open(PAGE, "rb") as f:
            if not SCENE:
                start = f.read(4096)
                return b"\0" in start and start[:2] not in (b"\xff\xfe", b"\xfe\xff")     # (UTF-16 has them)
            if not PAGE.lower().endswith(".pkg"):
                return False
            word = lambda: struct.unpack("<I", f.read(4))[0]
            if not f.read(min(word(), 64)).startswith(b"PKGV"):
                return True
            end = 0
            for _ in range(word()):     # each thing in it: its name, where it starts and how long it is
                f.seek(word(), 1)
                end = max(end, word() + word())
            return f.tell() + end > os.fstat(f.fileno()).st_size
    except (OSError, OverflowError, ValueError, struct.error):
        return True


def main():
    if not os.path.isfile(PAGE) or broken():
        sys.exit(2)
    try:
        server = Server(("127.0.0.1", PORT), Page)
    except OSError:
        sys.exit(3)                     # port taken: the wallpaper tries another
    threading.Thread(target=server.serve_forever, args=(None,), daemon=True).start()      # (no checking twice a second for a stop that never comes)
    while os.getppid() == PARENT and time.monotonic() - seen < 100:
        time.sleep(5)


if __name__ == "__main__":
    main()
