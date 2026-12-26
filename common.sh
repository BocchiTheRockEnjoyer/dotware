# shellcheck shell=bash
# shellcheck disable=SC2034  # the lists are used by the two scripts that read this file
# What install.sh and uninstall.sh share, so what one puts in and the other takes out is written down once.
# Not run by itself; the installer keeps a copy next to the uninstaller, in ~/.local/share/framework-dots.
S="$HOME/.local/share"; C="$HOME/.config"; state="$S/framework-dots"
D=framework.dots.desktop L=framework.dots.light.desktop      # the Global Themes, dark and light

# ---- lists ----
# our programs in ~/.local/bin
TOOLS="claude-usage framework-dots-mode framework-dots-accent framework-dots-search framework-dots-bookmarks framework-dots-recent
  framework-dots-picks framework-dots-clipboard framework-dots-rates framework-dots-answer framework-dots-battery-report
  framework-dots-slack framework-dots-contacts framework-dots-dictate framework-dots-fan-access framework-dots-settings
  framework-dots-doctor framework-dots-beat framework-dots-touchpad framework-dots-wallaccent"
# our Plasma widgets, without the "local." in front (dotdense: an old one, now a setting of dotboard)
WIDGETS="dotboard dotmedia dotclock dotsysmon dotplaying dottimer dotkeys dotdesktops dotbatterypercent dotcenter dotlauncher dotmenu dotweather
  dotcalendar dotcountdown dotnotes dotphone dotsystem dotvisual dotlyrics dotdense dotnetwork dotdictate claudeusage"
# our window animations, and KDE's own that each stands in for (KDE's default first)
ANIMATIONS="dissolve minimize desktops maximize"
kde_fx() { case "$1" in dissolve) echo "scale glide fade" ;; minimize) echo "squash magiclamp" ;; desktops) echo "slide fadedesktop" ;; maximize) echo maximize ;; esac; }
# the udev rules and kernel option the password extras can add (system-extras.sh writes them)
RULES="/etc/udev/rules.d/70-framework-dots-fan.rules /etc/udev/rules.d/70-framework-dots-uinput.rules /etc/udev/rules.d/70-framework-dots-charge.rules
  /etc/modprobe.d/70-framework-dots-charge.conf /etc/udev/rules.d/70-framework-dots-touchpad.rules"
# KDE settings the theme changes: runs "$1 FILE GROUP KEY VALUE [OTHER VALUES OF OURS]" for each one. The installer
# writes VALUE; the uninstaller puts yours back where it finds any of ours.
each_setting() {
  local x f="Space Mono,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  for x in font menuFont toolBarFont fixed; do "$1" kdeglobals General $x "$f"; done
  "$1" kdeglobals General smallestReadableFont "Space Mono,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  "$1" kdeglobals WM activeFont "$f"
  "$1" kdeglobals KDE frameContrast 0.1
  "$1" breezerc Windeco TitleAlignment AlignCenter
  "$1" breezerc Windeco DrawBackgroundGradient false
  "$1" breezerc Common OutlineIntensity OutlineLow
  "$1" dolphinrc General ShowStatusBar Small
  "$1" dolphinrc General ShowZoomSlider false
  "$1" dolphinrc IconsMode IconSize 80
  "$1" dolphinrc IconsMode PreviewSize 96
  "$1" ksplashrc KSplash Theme $D $L
  "$1" plasmarc Theme name breeze-rounded-dock breeze-rounded-dock-light
  "$1" kdeglobals KDE LookAndFeelPackage $D $L
  "$1" kdeglobals KDE DefaultDarkLookAndFeel $D $L
  "$1" kdeglobals KDE DefaultLightLookAndFeel $L $D
}

# Reads a key from one file only, ignoring system defaults. Fails if it isn't set there.
ini() {
  [ -f "$1" ] || return 1
  awk -v g="[$2]" -v k="$3=" '$0 == g { f = 1; next } /^\[/ { f = 0 } f && index($0, k) == 1 { print substr($0, length(k) + 1); r = 1; exit } END { exit !r }' "$1"
}

# The value in use: yours, or the copy KDE makes when switching light/dark mode
now() { ini "$C/$1" "$2" "$3" || ini "$C/kdedefaults/$1" "$2" "$3"; }

# ---- talking to Plasma and KWin ----
plasma() {   # runs a Plasma script and prints its output on one line
  local q
  for q in qdbus6 qdbus-qt6 /usr/lib/qt6/bin/qdbus; do
    if command -v "$q" >/dev/null; then "$q" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" 2>/dev/null; return; fi
  done
  busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1" 2>/dev/null | sed 's/^s "//; s/"$//; s/\\n/ /g'
}
ga() { busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel "$@" 2>/dev/null; }      # shortcuts
fx() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" >/dev/null 2>&1 || true; }      # loadEffect|unloadEffect NAME

# Restarting the taskbar. systemd allows three starts a minute; clearing its count means an undo right after an install still works.
shell_do() { systemctl --user reset-failed plasma-plasmashell >/dev/null 2>&1 || true; systemctl --user "$1" plasma-plasmashell 2>/dev/null; }
shell_ready() { local _; for _ in $(seq 30); do sleep 1; case "$(plasma 'print("FDOK")' || true)" in *FDOK*) return 0 ;; esac; done; return 1; }

# ---- the panels you had ----
# off ID...: takes these panels out of Plasma's settings and keeps them, exactly as they are, in $state/old-panels.
# back: puts them all back. An id that's been used since gets a new number.
panels_file() { python3 -I - "$1" "$C" "$state" "${@:2}" <<'P'
import glob, json, os, re, shutil, sys
mode, conf, state, ids = sys.argv[1], sys.argv[2], sys.argv[3], set(sys.argv[4:])
FILES = {"applets": conf + "/plasma-org.kde.plasma.desktop-appletsrc", "views": conf + "/plasmashellrc"}
keep = state + "/old-panels"
def load(p):
    """the file as [header, lines] pairs; the first has no header"""
    out = [["", []]]
    if os.path.exists(p):
        for l in open(p, encoding="utf-8", errors="surrogateescape").read().split("\n"):
            if l.startswith("["): out.append([l, []])
            else: out[-1][1].append(l)
    return out
def save(p, secs):
    r = os.path.realpath(p); t = r + ".fdtmp"
    with open(os.open(t, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8", errors="surrogateescape") as f:
        f.write("\n".join("\n".join(([h] if h else []) + ls) for h, ls in secs if h or ls))
    if os.path.exists(r): shutil.copymode(r, t)
    os.replace(t, r)
def box(h): m = re.match(r"\[Containments\]\[(\d+)\]", h); return m and m[1]
def view(h): m = re.match(r"\[PlasmaViews\]\[Panel (\d+)\]", h); return m and m[1]
now = {k: load(p) for k, p in FILES.items()}
if mode == "off":
    ids &= {box(h) for h, _ in now["applets"]}
    if not ids: sys.exit(1)
    # the tray's insides are a container of their own
    tray = {l.split("=", 1)[1] for h, ls in now["applets"] if box(h) in ids for l in ls if l.startswith("SystrayContainmentId=")}
    old = {"applets": [s for s in now["applets"] if box(s[0]) in ids | tray], "views": [s for s in now["views"] if view(s[0]) in ids]}
    os.makedirs(keep, exist_ok=True)
    n = 1
    while os.path.exists("%s/%d.json" % (keep, n)): n += 1
    with open("%s/%d.json" % (keep, n), "w") as f: json.dump(old, f, indent=1)
    for k in FILES: save(FILES[k], [s for s in now[k] if s not in old[k]])
else:
    number = lambda secs: [int(n) for h, _ in secs for n in re.findall(r"\[(?:Containments|Applets)\]\[(\d+)\]", h)]
    moved = {}
    for path in sorted(glob.glob(keep + "/*.json")):
        old = json.load(open(path)); used = set(number(now["applets"])); top = max([0, *used, *number(old["applets"])])
        new = {}
        for i in sorted(set(number(old["applets"]))):
            if i in used: top += 1; new[str(i)] = str(top); moved[str(i)] = str(top)
            else: new[str(i)] = str(i)
        sub = lambda n: new.get(n, n)
        for h, ls in old["applets"]:
            h = re.sub(r"(\[(?:Containments|Applets)\]\[)(\d+)(?=\])", lambda m: m[1] + sub(m[2]), h)
            ls = [re.sub(r"\d+", lambda m: sub(m[0]), l) if l.startswith(("SystrayContainmentId=", "AppletOrder=")) else l for l in ls]
            now["applets"].append([h, ls])
        for h, ls in old["views"]:
            h = re.sub(r"(\[Panel )(\d+)(?=\])", lambda m: m[1] + sub(m[2]), h)
            now["views"] = [s for s in now["views"] if s[0] != h] + [[h, ls]]
    for k in FILES: save(FILES[k], now[k])
    net = state + "/tray-network"        # the uninstaller's list of trays that had KDE's network icon
    if moved and os.path.exists(net):
        t = open(net).read(); open(net, "w").write(re.sub(r"\d+", lambda m: moved.get(m[0], m[0]), t))
    shutil.rmtree(keep)
P
}
# Plasma writes that file itself while it runs, so it's stopped for the moment this takes. Fails, with nothing changed, if it can't be.
panels_do() {
  local ok=1 _
  shell_do stop || true
  up() { busctl --user status org.kde.plasmashell >/dev/null 2>&1; }
  for _ in $(seq 40); do up || break; sleep 0.25; done
  if ! up; then panels_file "$@" && ok=0; fi
  shell_do start || true
  return $ok
}

# ---- the window (installer/Install.qml) ----
# install.sh and uninstall.sh share a folder with it, $gdir; the top of Install.qml says what's in it
gdir="" gpid=""
qml_program() {      # Qt's qml program, if there's a desktop to open a window on. Not over SSH.
  local q
  [ -z "${FD_ANSWERS:-}${FD_TEST:-}${SSH_CONNECTION:-}" ] && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] || return 0
  for q in qml6 /usr/lib/qt6/bin/qml /usr/lib64/qt6/bin/qml /usr/libexec/qt6/qml /usr/lib/x86_64-linux-gnu/qt6/bin/qml /usr/lib/aarch64-linux-gnu/qt6/bin/qml; do
    if command -v "$q" >/dev/null; then echo "$q"; return 0; fi
  done
}
window_open() {      # $1: the qml program. Fails if the window doesn't come up
  local i
  QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 QT_WAYLAND_DISABLED_INTERFACES=xdg_toplevel_icon_manager_v1 \
    setsid "$1" "$here/installer/Install.qml" -- "$gdir" >"$gdir/qml.log" 2>&1 < /dev/null &
  gpid=$!
  for ((i = 0; i < 100; i++)); do [ ! -s "$gdir/open" ] || return 0; kill -0 "$gpid" 2>/dev/null || break; sleep 0.2; done
  kill "$gpid" 2>/dev/null || true; rm -rf "$gdir"; gdir=""; return 1
}
# how far it is (0-100), and what it's doing. FD_STEPS: the same, for an uninstall the installer's window asked for
step() { local f="${FD_STEPS:-${gdir:+$gdir/step}}"; [ -z "$f" ] || printf '%s\t%s\n' "$1" "$2" >> "$f"; }

# ---- other apps' settings files ----
# Both write through a link to the file itself, and leave it as private as it was
# Chromium-based browsers: on = use the system title bar (KWin's dotted one), off = their own again. Skips a browser that's open.
chromium_frame() { local mode="$1"; shift; [ $# -gt 0 ] || return 0; python3 -I - "$mode" "$@" <<'P'
import json, os, shutil, sys
mode, files = sys.argv[1], sys.argv[2:]
for p in files:
    try:
        if os.path.lexists(os.path.join(os.path.dirname(os.path.dirname(p)), "SingletonLock")): print("open\t" + p); continue
        j = json.load(open(p, encoding="utf-8")); b = j.setdefault("browser", {})
        if mode == "on": b["custom_chrome_frame"] = False
        elif b.get("custom_chrome_frame") is False: del b["custom_chrome_frame"]
        else: continue
        r = os.path.realpath(p); t = r + ".fdtmp"
        with open(os.open(t, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f: json.dump(j, f, separators=(",", ":"))
        shutil.copymode(r, t); os.replace(t, r); print("done\t" + p)
    except (OSError, ValueError): print("skip\t" + p)
P
}
# Claude Code's status line, which records the plan limits for the usage widget. check: is there room for ours?
# on: add it, unless there is one. off: take it out if it's still ours.
claude_line() { python3 -I - "$1" 2>/dev/null <<'P'
import json, os, shutil, sys
mode, p = sys.argv[1], os.path.realpath(os.path.expanduser("~/.claude/settings.json"))
ours = {"type": "command", "command": "~/.local/bin/claude-usage --record"}
d = json.load(open(p)) if os.path.exists(p) else {}
if mode == "check": sys.exit("statusLine" in d)
if mode == "on" and "statusLine" not in d: d["statusLine"] = ours
elif mode == "off" and d.get("statusLine") == ours: del d["statusLine"]
else: sys.exit()
t = p + ".fdtmp"
with open(os.open(t, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: json.dump(d, f, indent=2); f.write("\n")
if os.path.exists(p): shutil.copymode(p, t)
os.replace(t, p)
P
}
