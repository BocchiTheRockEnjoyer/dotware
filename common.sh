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
