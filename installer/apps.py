"""The apps in your menu, for the installer's "Apps in the dock": one line each,
"short name<TAB>name<TAB>picture<TAB>y if it's one many people pin". First the ones given as arguments (what's pinned to your old panel), then the usual three, then the rest by name."""
import glob, os, re, shutil, sys

HOME = os.path.expanduser("~")
DATA = [os.environ.get("XDG_DATA_HOME") or HOME + "/.local/share", *(os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":"),
        HOME + "/.local/share/flatpak/exports/share", "/var/lib/flatpak/exports/share", "/var/lib/snapd/desktop"]
DATA = list(dict.fromkeys(d.rstrip("/") for d in DATA if d))
COMMON = re.compile("konsole|ghostty|kitty|alacritty|thunderbird|kmail|discord|vesktop|signal|telegram|slack|spotify|steam|code|kate|zed|obsidian|libreoffice-startcenter|gimp|krita|blender|obs|vlc|mpv|elisa|discover", re.I)
LANG = re.split("[.@]", os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")[0]
OURS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../icons/nothing-dots/apps/")

def entry(path):
    """the [Desktop Entry] part of a menu entry, or None if it isn't shown in KDE's menu"""
    d, here = {}, False
    try:
        for l in open(path, encoding="utf-8", errors="replace"):
            l = l.strip()
            if l.startswith("["): here = l == "[Desktop Entry]"
            elif here and "=" in l: k, v = l.split("=", 1); d.setdefault(k.strip(), v.strip())
    except OSError: return None
    shown = lambda k: d.get(k, "").split(";")
    if d.get("Type") != "Application" or "true" in (d.get("NoDisplay"), d.get("Hidden")): return None
    if d.get("OnlyShowIn") and "KDE" not in shown("OnlyShowIn") or "KDE" in shown("NotShowIn"): return None
    if d.get("TryExec") and not shutil.which(d["TryExec"]): return None
    d["Name"] = d.get("Name[%s]" % LANG) or d.get("Name[%s]" % LANG.split("_")[0]) or d.get("Name", "")
    return d if d["Name"] else None

def picture(name):
    """the file of an icon: ours, then Breeze's, then the app's own"""
    if name.startswith("/"): return name if os.path.exists(name) else ""
    if not re.fullmatch(r"[\w.+@-]+", name): return ""
    look = [OURS + name + ".svg"]
    for d in DATA:
        look += ["%s/icons/breeze-dark/apps/%s/%s.svg" % (d, s, name) for s in ("48", "64", "32")]
    for d in DATA:
        look += ["%s/icons/hicolor/scalable/apps/%s.svg" % (d, name)]
        look += ["%s/icons/hicolor/%sx%s/apps/%s.png" % (d, s, s, name) for s in (128, 96, 256, 64, 48, 512, 32)]
        look += ["%s/pixmaps/%s%s" % (d, name, e) for e in (".svg", ".png")]
    return next((p for p in look if os.path.exists(p)), "")

apps, hidden = {}, set()
for d in DATA:
    for p in sorted(glob.glob(d + "/applications/**/*.desktop", recursive=True)):
        n = os.path.relpath(p, d + "/applications")[:-8].replace("/", "-")
        if n in apps or n in hidden or not re.fullmatch(r"[A-Za-z0-9._@+-]+", n): continue      # (the first folder that has it wins)
        e = entry(p)
        if e: apps[n] = e
        else: hidden.add(n)
usual = {"files": ("Files", "system-file-manager"), "browser": ("Browser", "internet-web-browser")}
known = lambda n: n in usual or n in apps
first = [n for n in dict.fromkeys([*sys.argv[1:], "files", "browser", "systemsettings"]) if known(n)]
rest = sorted((n for n in apps if n not in first and n != "org.kde.dolphin" and not n.startswith("framework.dots.")), key=lambda n: apps[n]["Name"].casefold())
for n in first + rest:
    name, icon = usual.get(n) or (apps[n]["Name"], apps[n].get("Icon", ""))
    print("%s\t%s\t%s\t%s" % (n, "".join(c for c in name if c.isprintable())[:40], picture(icon), "y" if n in first or COMMON.search(n.split(".")[-1]) else ""))
