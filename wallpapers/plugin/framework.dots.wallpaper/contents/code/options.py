# The settings a web page's or scene's maker gave it (Wallpaper Engine keeps them in its project.json), and what you changed.
# web.py hands them to the page; Dot Settings lists and changes them (framework-dots-settings options).
#
# What you change is kept in ~/.local/share/framework-dots/wallpaper-options, one file for each wallpaper; its own files are never
# written to. Everything in a project.json was written by a stranger, so it's only ever read: names are shown as plain text, and
# the rules for when a setting shows (little pieces of JavaScript) are worked out by the small reader below, never run.
import fcntl, hashlib, html, json, math, os, re

KEPT = (os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")) + "/framework-dots/wallpaper-options"
FILES = ("file", "scenetexture", "directory")
KINDS = ("bool", "slider", "color", "combo", "textinput", *FILES)       # the kinds that can be changed; keyboard shortcuts can't
PICTURES = (".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".avif", ".svg")
FILMS = (".mp4", ".webm", ".m4v", ".mkv", ".mov", ".ogv", ".mp3", ".ogg", ".opus", ".flac", ".wav", ".m4a")


def root(page):
    """a wallpaper's folder: where its project.json is (the page itself can be deeper), or just the page's own"""
    folder = os.path.dirname(page)
    for up in (folder, os.path.dirname(folder), os.path.dirname(os.path.dirname(folder))):
        if os.path.isfile(up + "/project.json") and (up == folder or not private(up)):
            return up
    return folder


def private(folder):
    """your home folder, one it's in, or one of its own (Documents, say): more than a page should get"""
    home, folder = os.path.realpath(os.path.expanduser("~")), os.path.realpath(folder)
    return (home + "/").startswith(folder.rstrip("/") + "/") or os.path.dirname(folder) == home


def number(text):
    n = float(text)
    return n if abs(n) < 1e300 else 0.0


def load(file):
    """a JSON file with a {} in it, or {}. (Not one that leads out of its folder, and no NaN or endless numbers: browsers can't read those)"""
    try:
        if file.endswith("/project.json") and os.path.dirname(os.path.realpath(file)) != os.path.realpath(os.path.dirname(file)):
            return {}
        if os.path.getsize(file) > 8 << 20:       # read whole, it would take twenty times that in memory
            return {}
        with open(file, encoding="utf-8-sig", errors="replace") as f:
            found = json.load(f, parse_float=number, parse_constant=lambda _: 0)
        return found if isinstance(found, dict) else {}
    except (OSError, ValueError, RecursionError):
        return {}


def inner(d, *keys):
    for k in keys:
        d = d.get(k) if isinstance(d, dict) else None
    return d if isinstance(d, dict) else {}


def kept_in(folder):
    """the file with your changes: named after its number in the Workshop, or else its place"""
    folder = os.path.realpath(folder)
    number = re.search(r"/431960/(\d+)$", folder)
    return "%s/%s.json" % (KEPT, number.group(1) if number else hashlib.sha256(os.fsencode(folder)).hexdigest()[:20])


# ---- values ----
def number(v, other=0.0):
    try:
        v = float(v)
        return v if math.isfinite(v) else other
    except (TypeError, ValueError, OverflowError):
        return other


def span(p):
    """a slider's lowest, highest and step"""
    low, high = number(p.get("min")), number(p.get("max"), 100.0)
    if low > high:
        low, high = high, low
    digits = int(min(6, max(0, number(p.get("precision"), 2.0))))
    whole = not p.get("fraction") and all(number(x) == int(number(x)) for x in (p.get("value"), low, high))
    step = number(p.get("step")) or (1.0 if whole else 10.0 ** -max(1, digits))
    return low, high, abs(step)


def choices(p):
    found = p.get("options")
    return [o for o in found if isinstance(o, dict) and "value" in o] if isinstance(found, list) else []


def endings(p):
    """the files that a file or folder setting takes"""
    if p.get("type") == "scenetexture":
        return (".png", ".jpg", ".jpeg", ".webp")
    return FILMS if p.get("fileType") == "video" else PICTURES


def fit(p, v):
    """v as this setting's kind of value; ValueError when it can't be"""
    kind = p.get("type")
    if kind == "bool" and isinstance(v, bool):
        return v
    if kind == "slider" and isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v):
        low, high, _ = span(p)
        v = round(min(high, max(low, v)), 6)
        return int(v) if v == int(v) else v
    if kind == "color" and isinstance(v, str) and re.fullmatch(r"[\d.]+ [\d.]+ [\d.]+", v):
        return v
    if kind == "combo" and any(type(o["value"]) is type(v) and o["value"] == v for o in choices(p)):
        return v
    if kind == "textinput" and isinstance(v, str) and len(v) <= 2000:
        return v
    if kind in FILES and isinstance(v, str) and v.startswith("/"):        # one of yours (it may have gone since)
        if os.path.isdir(v) if kind == "directory" else v.lower().endswith(endings(p)) and os.path.isfile(v):
            return v
    raise ValueError


def typed(p, text):
    """what Dot Settings sends (on/off, a number, #rrggbb, the number of a choice, or text) as this setting's kind of value"""
    kind = p.get("type")
    if kind == "bool" and text in ("on", "off"):
        return text == "on"
    if kind == "slider":
        return fit(p, float(text))
    if kind == "color" and re.fullmatch(r"#[0-9a-fA-F]{6}", text):
        return " ".join("%.5g" % (int(text[i:i + 2], 16) / 255) for i in (1, 3, 5))
    if kind == "combo" and re.fullmatch(r"\d{1,4}", text) and int(text) < len(choices(p)):
        return choices(p)[int(text)]["value"]
    if kind == "textinput" and (text == "" or text.isprintable()):
        return fit(p, text)
    if kind in FILES:
        return fit(p, text) if text else ""
    raise ValueError


def hexed(v):
    parts = [min(1.0, max(0.0, number(x))) for x in (str(v or "").split() + ["0"] * 3)[:3]]
    return "#" + "".join("%02x" % round(x * 255) for x in parts)


def settings(folder):
    """its settings the way Wallpaper Engine hands them over, with your changes in them"""
    found = {k: dict(v) for k, v in inner(load(folder + "/project.json"), "general", "properties").items() if isinstance(v, dict)}
    for k, v in load(kept_in(folder)).items():
        if k in found:
            try:
                found[k]["value"] = fit(found[k], v)
            except ValueError:      # it has been updated, and this doesn't fit any more
                pass
    return found


def own(folder):
    """the files and folders you chose: {setting: path}"""
    kept = load(kept_in(folder))          # and not the maker's own, which it goes back to once yours has gone
    return {k: v["value"] for k, v in settings(folder).items() if v.get("type") in FILES and v.get("value") and v["value"] == kept.get(k)}


def inside(folder, ends):
    """the pictures (or videos) in a folder you chose"""
    try:
        return [folder + "/" + n for n in sorted(os.listdir(folder)) if n[0] != "." and n.lower().endswith(ends) and os.path.isfile(folder + "/" + n)][:2000]
    except OSError:
        return []


# ---- when a setting shows: "clock.value && (style.value == 2 || !small.value)" ----
TOKEN = re.compile(r"""\s*(?:(\d+\.?\d*|\.\d+)|'([^'\\]*)'|"([^"\\]*)"|([^\W\d][\w$]*|\$[\w$]*)|(===|!==|==|!=|>=|<=|&&|\|\||[-!<>().,\[\]]))""")


class Rule:
    """works out such a rule; ValueError for anything but comparisons"""

    def __init__(self, text, values):
        self.values, self.at, self.parts, end = values, 0, [], 0
        text = text.strip().rstrip(";").rstrip()
        if len(text) > 4000:
            raise ValueError
        while end < len(text):
            m = TOKEN.match(text, end)
            if not m:
                raise ValueError
            end = m.end()
            num, one, two, name, sign = m.groups()
            self.parts.append(("is", float(num)) if num else ("is", one if one is not None else two) if one is not None or two is not None
                              else ("name", name) if name else ("sign", sign))

    def next(self, *signs):
        if self.at < len(self.parts) and self.parts[self.at][0] == "sign" and self.parts[self.at][1] in signs:
            self.at += 1
            return self.parts[self.at - 1][1]
        return None

    def need(self, sign):
        if not self.next(sign):
            raise ValueError

    def word(self, kind):
        if self.at >= len(self.parts) or self.parts[self.at][0] != kind:
            raise ValueError
        self.at += 1
        return self.parts[self.at - 1][1]

    def answer(self):
        v = self.either()
        if self.at != len(self.parts):
            raise ValueError
        return truth(v)

    def either(self):
        v = self.both()
        while self.next("||"):
            w = self.both()
            v = v if truth(v) else w
        return v

    def both(self):
        v = self.compare()
        while self.next("&&"):
            w = self.compare()
            v = w if truth(v) else v
        return v

    def compare(self):
        v = self.single()
        while True:
            sign = self.next("===", "!==", "==", "!=", ">=", "<=", ">", "<")
            if not sign:
                return v
            w = self.single()
            if sign in ("===", "!=="):
                v = (sort(v) == sort(w) and v == w) == (sign == "===")
            elif sign in ("==", "!="):
                v = same(v, w) == (sign == "==")
            else:
                a, b = amount(v), amount(w)
                v = {">=": a >= b, "<=": a <= b, ">": a > b, "<": a < b}[sign]

    def single(self):
        if self.next("!"):
            return not truth(self.single())
        if self.next("-"):
            return -amount(self.single())
        if self.next("("):
            v = self.either()
            self.need(")")
        elif self.next("["):
            v = []
            while not self.next("]"):
                v.append(self.either())
                if not self.next(","):
                    self.need("]")
                    break
        elif self.at < len(self.parts) and self.parts[self.at][0] == "is":
            v = self.word("is")
        else:
            name = self.word("name")
            if name in ("true", "false", "null", "undefined"):
                v = {"true": True, "false": False}.get(name)
            else:
                self.need(".")
                if self.word("name") != "value" or name not in self.values:
                    raise ValueError
                v = self.values[name]
        while self.next("."):
            what = self.word("name")
            self.need("(")
            w = self.either()
            self.need(")")
            if what == "includes" and isinstance(v, list):
                v = any(sort(x) == sort(w) and x == w for x in v)
            elif what in ("includes", "startsWith", "endsWith") and isinstance(v, str) and isinstance(w, str):
                v = {"includes": w in v, "startsWith": v.startswith(w), "endsWith": v.endswith(w)}[what]
            else:
                raise ValueError
        return v


def sort(v):
    return "bool" if isinstance(v, bool) else "number" if isinstance(v, (int, float)) else type(v).__name__


def truth(v):
    return isinstance(v, list) or bool(v) and v == v


def amount(v):
    """a value as a number, the way JavaScript does it"""
    if v is None or isinstance(v, str) and not v.strip():
        return 0.0
    return number(v, math.nan) if isinstance(v, (str, int, float)) else math.nan


def same(v, w):
    """JavaScript's =="""
    if v is None or w is None:
        return v is w
    return v == w if sort(v) == sort(w) else amount(v) == amount(w)


def shows(p, values):
    rule = p.get("condition")
    if not isinstance(rule, str) or not rule.strip():
        return True
    try:
        return Rule(rule, values).answer()
    except (ValueError, RecursionError):      # not one we can read: better shown than lost
        return True


# ---- names ----
class Names:
    def __init__(self, folder):
        lang = re.sub(r"[.@].*", "", os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "").lower().replace("_", "-")
        own = {str(k).lower(): v for k, v in inner(load(folder + "/project.json"), "general", "localization").items() if isinstance(v, dict)}
        self.lists = [own[k] for k in (lang, "en-us", *own) if k in own]
        app = folder.split("/steamapps/")[0].replace("%", "%%") + "/steamapps/common/wallpaper_engine/locale/ui_%s.json"
        self.app = [app % k for k in (lang, "en-us") if re.fullmatch(r"[a-z]{2,3}-[a-z]{2,4}", k)]

    def of(self, text, key=""):
        """a name as plain text"""
        text = str(text or "")
        if re.fullmatch(r"ui_\w+", text.strip()):
            text = text.strip()
            if not any(text in l for l in self.lists) and self.app:
                self.lists += [load(p) for p in self.app]       # Wallpaper Engine's own words (a big file: only when needed)
                self.app = []
            text = next((l[text] for l in self.lists if isinstance(l.get(text), str) and l[text].strip()), None) or plainly(text[3:])
        text = re.sub(r"(?is)<(script|style)\b.*?</\1\s*>", " ", text[:5000])
        text = html.unescape(re.sub(r"(?s)<[^>]*>", " ", text)).replace("<", "‹")      # an escaped tag must not become a real one
        text = " ".join("".join(c if c.isprintable() else " " for c in text).split())
        return text or (plainly(key).replace("<", "‹") if key else "")


def plainly(key):
    """clock_showSeconds → Clock show seconds"""
    words = re.sub(r"(?<=[a-z\d])(?=[A-Z])", " ", key.replace("_", " ")).split()
    words = [w if w.isupper() else w.lower() for w in words]
    return " ".join(words)[:1].upper() + " ".join(words)[1:]


def mentions(folder, word):
    """whether the wallpaper's own code has this word in it"""
    left = 400_000_000
    for d, _, files in os.walk(folder):
        for name in files:
            if name.lower().endswith((".js", ".html", ".htm", ".mjs", ".css", "scene.pkg", "scene.json")):
                try:
                    with open(os.path.join(d, name), "rb") as f:
                        tail = b""
                        while left > 0 and (some := f.read(4_000_000)):
                            left -= len(some)
                            if word in tail + some:
                                return True
                            tail = some[-len(word):]
                except OSError:
                    pass
    return False


# ---- for Dot Settings ----
def rows(folder):
    """the settings that show now, in the maker's order, and whether you changed any"""
    first = inner(load(folder + "/project.json"), "general", "properties")
    now, changed, names, found = settings(folder), load(kept_in(folder)), Names(folder), []
    values = {k: v.get("value") for k, v in now.items()}
    if "schemecolor" in now and not mentions(folder, b"schemecolor"):
        del now["schemecolor"]        # nearly every wallpaper has this one, and most do nothing with it
    for key, p in sorted(now.items(), key=lambda kv: (number(kv[1].get("order")), number(kv[1].get("index")))):
        kind, name = p.get("type"), names.of(p.get("text"), key if p.get("type") in KINDS else "")
        if not shows(p, values):
            continue
        if kind not in KINDS:
            if kind in ("text", "group", None) and name and len(name) <= 90:
                if found and found[-1]["kind"] == "title":
                    found.pop()       # (nothing under it)
                found.append({"key": key, "kind": "title", "name": name})
            continue
        row = {"key": key, "kind": kind, "name": name[:160], "value": p.get("value"), "changed": key in changed and values[key] != first[key].get("value")}
        if kind == "bool":
            row["value"] = truth(row["value"])
        elif kind == "slider":
            row["low"], row["high"], row["step"] = span(p)
            row["value"] = min(row["high"], max(row["low"], number(row["value"])))
            if row["low"] == row["high"]:
                continue
        elif kind == "color":
            row["value"] = hexed(row["value"])
        elif kind in FILES:
            row["kind"], row["ends"] = "folder" if kind == "directory" else "file", endings(p)
            row["value"] = str(row["value"]) if row["changed"] else ""
        elif kind == "combo":
            row["labels"] = [names.of(o.get("label"), str(o["value"])) for o in choices(p)]
            row["value"] = next((i for i, o in enumerate(choices(p)) if same(o["value"], p.get("value"))), -1)
            if not row["labels"]:
                continue
        else:
            row["value"] = " ".join(str(row["value"] or "").split("\n"))
        found.append(row)
    if found and found[-1]["kind"] == "title":
        found.pop()
    return {"rows": found, "changed": any(k in now and values[k] != first[k].get("value") for k in changed)}


def change(folder, key=None, text=""):
    """keeps one change; no key: forgets them all"""
    file = kept_in(folder)
    os.makedirs(KEPT, exist_ok=True)
    with open(KEPT + "/.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        mine = load(file) if key is not None else {}
        if key is not None:
            p = inner(load(folder + "/project.json"), "general", "properties").get(key)
            if not isinstance(p, dict):
                raise ValueError
            mine[key], was = typed(p, text), p.get("value")
            if p["type"] in FILES and mine[key] == "":
                del mine[key]
            elif type(mine[key]) is type(was) and (hexed(was) == text.lower() if p["type"] == "color" else mine[key] == was):
                del mine[key]         # back to how it came
        if mine:
            with open(file + ".new", "w", encoding="utf-8") as f:
                json.dump(mine, f, ensure_ascii=False, indent=1)
            os.replace(file + ".new", file)
        elif os.path.exists(file):
            os.remove(file)
