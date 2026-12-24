#!/usr/bin/env bash
# Dotware installer for KDE Plasma 6. Installs for the current user; no root needed.
#   ./install.sh                 asks a few questions first
#   ./install.sh --yes           no questions: theme only, unless you add the options below
#   --layout / --no-layout       add (or don't add) the top bar, dock and desktop widgets
#   --wallpaper dots|still|none   (dots: the moving dot wallpaper)
#   --kitty / --no-kitty         use (or don't use) the kitty terminal colours
#   --terminal / --no-terminal   add (or don't add) the looks for fastfetch, fish, btop, cava, bat, delta, lazygit, fzf, eza, micro and nvim
#   --fastfetch dots|compact|minimal   the fastfetch design (dots: big dotted logo and the full list)
#   --desktop-search / --no-desktop-search   typing on the desktop opens Dot Search instead of KRunner
#   --glow / --no-glow           a dotted glow around the window you're using
#   --chromium / --no-chromium   Chrome, Chromium, Brave and Edge use the dotted title bar instead of their own
#   --floorp / --no-floorp       the theme for Firefox-based browsers: Floorp, Firefox, LibreWolf, Waterfox (if installed)
#   --claude-usage / --no-claude-usage   plan limits in the Claude Code usage widget (sets Claude Code's statusLine)
#   --speakers / --no-speakers   an EasyEffects sound preset for the Framework Laptop 13 Pro's speakers (only on that laptop)
#   --extras / --no-extras       the extras that need your password once: dictation's packages, letting it type and start
#                                a Framework fan, Kvantum for the glass Dolphin, Aurorae for the title bars, EasyEffects
#                                for the speaker preset (only what's missing)
set -euo pipefail

yes=0 layout="" wall="" kitty="" term="" ff="" dsearch="" glow="" floorp="" chromium="" claude="" speakers="" extras=""
usage() { sed -n '2,18s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) yes=1 ;;
    --layout) layout=y ;; --no-layout) layout=n ;;
    --terminal) term=y ;; --no-terminal) term=n ;;
    --fastfetch) ff="${2:-}"; case "$ff" in dots|compact|minimal) shift ;; *) echo "--fastfetch needs dots, compact or minimal."; exit 2 ;; esac ;;
    --kitty) kitty=y ;; --no-kitty) kitty=n ;;
    --desktop-search) dsearch=y ;; --no-desktop-search) dsearch=n ;;
    --glow) glow=y ;; --no-glow) glow=n ;;
    --floorp) floorp=y ;; --no-floorp) floorp=n ;;
    --chromium) chromium=y ;; --no-chromium) chromium=n ;;
    --claude-usage) claude=y ;; --no-claude-usage) claude=n ;;
    --speakers) speakers=y ;; --no-speakers) speakers=n ;;
    --extras) extras=y ;; --no-extras) extras=n ;;
    --wallpaper) wall="${2:-}"; case "$wall" in moving) wall=dots; shift ;; dots|still|none) shift ;; *) echo "--wallpaper needs dots, still or none."; exit 2 ;; esac ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 2 ;;
  esac
  shift
done

# ---- checks: nothing is changed before these pass ----
[ "$(id -u)" -ne 0 ] || { echo "Run this as yourself, not with sudo."; exit 1; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S="$HOME/.local/share"; C="$HOME/.config"; state="$S/framework-dots"
v="${KDE_SESSION_VERSION:-}"
[ -n "$v" ] || v="$(QT_QPA_PLATFORM=offscreen plasmashell --version 2>/dev/null | sed -n 's/[^0-9]*\([0-9]*\).*/\1/p' | head -1 || true)"
if [ -z "${FD_TEST:-}" ] && [ "$v" != 6 ]; then
  echo "This needs KDE Plasma 6${v:+, and this looks like Plasma $v}. Nothing was changed."; exit 1
fi
for c in kwriteconfig6 plasma-apply-colorscheme awk; do
  command -v "$c" >/dev/null || { echo "Missing '$c', which comes with Plasma 6. Nothing was changed."; exit 1; }
done

# Runs a Plasma script and prints its output on one line
plasma() {
  local q
  for q in qdbus6 qdbus-qt6 /usr/lib/qt6/bin/qdbus; do
    if command -v "$q" >/dev/null; then "$q" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" 2>/dev/null; return; fi
  done
  busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1" 2>/dev/null | sed 's/^s "//; s/"$//; s/\\n/ /g'
}
ask() {  # question, default y or n
  local a
  if [ "$yes" = 1 ]; then [ "$2" = y ]; return; fi
  while :; do
    if [ "$2" = y ]; then printf '%s [Y/n] ' "$1"; else printf '%s [y/N] ' "$1"; fi
    read -r a || { echo; echo "No answer, so nothing more was done."; exit 1; }
    case "${a:-$2}" in [Yy]*) return 0 ;; [Nn]*) return 1 ;; *) echo "Please type y or n." ;; esac
  done
}
if [ "$yes" = 0 ] && [ ! -t 0 ] && [ -z "${FD_ANSWERS:-}" ]; then
  echo "There's no keyboard to answer questions with. Run it in a terminal, or add --yes."; exit 1
fi

# ---- choices ----
cat <<'T'

  Dotware

  This changes your KDE colours, icons, pointer, fonts, splash screen, panel style, volume
  pop-up and a few Dolphin settings. Your current settings are saved first, and
  the uninstaller can put them back. Only the extras marked below need your password.

T
has_layout=0
if [ -z "${FD_TEST:-}" ]; then
  case "$(plasma 'var n = 0; panels().forEach(function(p) { n += p.widgets("local.dotdesktops").length }); print("FDN" + n)' || true)" in *FDN0*|"") ;; *FDN*) has_layout=1 ;; esac
fi
if [ "$has_layout" = 1 ]; then
  [ "$layout" != y ] || echo "The bar and dock are already there, so they won't be added again."
  layout=n
fi
# Firefox-based browsers (Floorp, Firefox, LibreWolf, Waterfox): the profile each install starts with (profiles.ini's
# Install sections, or the one marked Default). Zen is left out: it draws most of its own look, and the theme fights it.
floorp_profiles() {
  local b
  for b in "$C/floorp" "$HOME/.floorp" "$C/mozilla/firefox" "$HOME/.mozilla/firefox" "$C/librewolf/librewolf" "$HOME/.librewolf" "$C/waterfox" "$HOME/.waterfox"; do
    [ -f "$b/profiles.ini" ] || continue
    awk -F= -v b="$b" '
      /^\[/ { sec = $0; next }
      sec ~ /^\[Install/ && $1 == "Default" { print ($2 ~ /^\//) ? $2 : b "/" $2; found = 1 }
      sec ~ /^\[Profile/ && $1 == "Path" { path = $2 } sec ~ /^\[Profile/ && $1 == "IsRelative" { rel = $2 }
      sec ~ /^\[Profile/ && $1 == "Default" && $2 == 1 { dpath = path; drel = rel }
      END { if (!found && dpath != "") print (drel == 0) ? dpath : b "/" dpath }' "$b/profiles.ini"
  done | while read -r d; do [ -d "$d" ] && echo "$d"; done | sort -u
}
fprofiles="$(floorp_profiles)"
browsers="$(printf '%s\n' "$fprofiles" | while read -r d; do [ -n "$d" ] || continue; case "$d" in *floorp*) echo Floorp ;; *librewolf*) echo LibreWolf ;; *waterfox*) echo Waterfox ;; *) echo Firefox ;; esac; done | sort -u | paste -sd, - | sed 's/,/, /g')"
# Chromium-based browsers (Chrome, Chromium, Brave, Edge): each profile's settings file. Vivaldi is left out: it has its own.
chromium_profiles() { local b p; for b in chromium google-chrome google-chrome-beta google-chrome-unstable BraveSoftware/Brave-Browser microsoft-edge microsoft-edge-beta; do
  for p in "$C/$b/Default/Preferences" "$C/$b/Profile "*/Preferences; do [ ! -f "$p" ] || echo "$p"; done; done; }
cprofiles="$(chromium_profiles)"
cbrowsers="$(printf '%s\n' "$cprofiles" | while read -r d; do case "$d" in */chromium/*) echo Chromium ;; */google-chrome*) echo Chrome ;; */Brave-Browser/*) echo Brave ;; */microsoft-edge*) echo Edge ;; esac; done | sort -u | paste -sd, - | sed 's/,/, /g')"
# Chromium-based browsers: on = use the system title bar (KWin's dotted one), off = their own again. Skips a browser that's open.
chromium_frame() { local mode="$1"; shift; [ $# -gt 0 ] && command -v python3 >/dev/null || return 0; python3 -I - "$mode" "$@" <<'PYEOF'
import json, os, shutil, sys
mode, files = sys.argv[1], sys.argv[2:]
for p in files:
    try:
        if os.path.lexists(os.path.join(os.path.dirname(os.path.dirname(p)), "SingletonLock")): print("open\t" + p); continue
        j = json.load(open(p, encoding="utf-8")); b = j.setdefault("browser", {})
        if mode == "on": b["custom_chrome_frame"] = False
        elif b.get("custom_chrome_frame") is False: del b["custom_chrome_frame"]
        else: continue
        r = os.path.realpath(p); t = r + ".fdtmp"        # the file itself if it's a link, and as private as it was
        with open(os.open(t, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f: json.dump(j, f, separators=(",", ":"))
        shutil.copymode(r, t); os.replace(t, r); print("done\t" + p)
    except (OSError, ValueError) as e: print("skip\t" + p)
PYEOF
}
# Claude Code: only if it's here and has no status line of its own yet
claude_ok=0
if [ -d "$HOME/.claude" ] && command -v python3 >/dev/null && python3 -I -c '
import json, os, sys
p = os.path.expanduser("~/.claude/settings.json")
d = json.load(open(p)) if os.path.exists(p) else {}
sys.exit(1 if "statusLine" in d else 0)' 2>/dev/null; then claude_ok=1; fi
missing="$(bash "$here/system-extras.sh" --check 2>/dev/null || true)"
# Framework Laptop 13 Pro: a tuned EasyEffects preset for its side-firing speakers (audio/README.md)
fwpro=0
case "${FD_PRODUCT-$(cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null | tr '\n' ' ')}" in Framework*"Laptop 13 Pro"*) fwpro=1 ;; esac
ee_dir() {  # where EasyEffects keeps its presets: its own folder (version 8, or 7's), or the Flatpak's
  [ -z "${FD_NO_EE:-}" ] || return 0
  if command -v easyeffects >/dev/null; then
    case "$(easyeffects --version 2>/dev/null)" in *" "[1-7].*) echo "$C/easyeffects" ;; *) echo "$S/easyeffects" ;; esac
  elif command -v flatpak >/dev/null && flatpak info com.github.wwmm.easyeffects >/dev/null 2>&1; then
    echo "$HOME/.var/app/com.github.wwmm.easyeffects/data/easyeffects"
  fi
}
ee="$(ee_dir)"

# defaults; an option on the command line wins. An update keeps the browser theme up to date if you had it.
[ -n "$floorp" ] || [ ! -s "$state/floorp" ] || floorp=y
[ -n "$chromium" ] || [ ! -s "$state/chromium" ] || chromium=y
if [ "$yes" = 1 ]; then    # no questions: the theme only, plus what the options ask for
  [ -n "$layout" ] || layout=n; [ -n "$term" ] || term=n; [ -n "$wall" ] || wall=none; [ -n "$kitty" ] || kitty=n
  [ -n "$floorp" ] || floorp=n; [ -n "$chromium" ] || chromium=n; [ -n "$claude" ] || claude=n; [ -n "$speakers" ] || speakers=n
fi
[ -n "$layout" ] || layout=y
[ -n "$term" ] || term=y
[ -n "$ff" ] || ff=dots
[ -n "$wall" ] || wall=dots
[ -n "$dsearch" ] || dsearch=n
if [ -z "$glow" ]; then glow=n; [ "$(kreadconfig6 --file kwinrc --group Plugins --key framework_dots_glowEnabled 2>/dev/null)" != true ] || glow=y; fi   # an update keeps what you had
if [ -z "$kitty" ]; then kitty=n; if command -v kitty >/dev/null && [ ! -e "$C/kitty/kitty.conf" ]; then kitty=y; fi; fi
[ -n "$floorp" ] || floorp=y; [ -n "$fprofiles" ] || floorp=n
[ -n "$chromium" ] || chromium=y; [ -n "$cprofiles" ] || chromium=n
[ -n "$claude" ] || claude=y; [ "$claude_ok" = 1 ] || claude=n
[ -n "$speakers" ] || speakers=y; [ "$fwpro" = 1 ] || speakers=n
x_dictation=n x_typing=n x_fan=n x_glass=n x_titlebars=n x_charge=n x_speakers=n x_touchpad=n
for x in $missing; do if [ "$extras" != n ]; then eval "x_$x=y"; fi; done
# without EasyEffects, the speaker preset moves to the password list (it installs EasyEffects first)
if [ "$speakers" = y ] && [ -z "$ee" ]; then speakers=n; [ "$extras" = n ] || x_speakers=y; fi
if [ "$yes" = 1 ] && [ "$extras" != y ]; then x_dictation=n x_typing=n x_fan=n x_glass=n x_titlebars=n x_charge=n x_speakers=n x_touchpad=n; fi

# One page with every choice as a numbered line: type numbers to change them, Enter on its own to install
if [ "$yes" = 0 ]; then
  while :; do
    n=0; keys=()
    line() {  # key, label, value ("y"/"n", or a word for the ones that switch between several)
      n=$((n + 1)); keys+=("$1")
      case "$3" in y) printf '  %3d  [x]  %s\n' "$n" "$2" ;; n) printf '  %3d  [ ]  %s\n' "$n" "$2" ;; *) printf '  %3d       %s: %s\n' "$n" "$2" "$3" ;; esac
    }
    echo "  The theme itself: always"
    echo
    echo "  DESKTOP"
    if [ "$has_layout" = 1 ]; then echo "            Top bar, dock and desktop widgets: already there"
    else line layout "Top bar, dock and desktop widgets (your own panels stay)" "$layout"; fi
    case "$wall" in dots) w="moving dots" ;; still) w="black hole picture" ;; *) w="keep mine" ;; esac
    line wall "Wallpaper" "$w"
    line glow "Window glow: dots that follow the window you're using (about half a watt)" "$glow"
    line dsearch "Dot Search opens when you type on the desktop (instead of KRunner)" "$dsearch"
    echo
    echo "  TERMINAL"
    line term "Terminal looks: fastfetch, fish, btop and 8 more (yours are never replaced)" "$term"
    [ "$term" = n ] || line ff "  Fastfetch design" "$ff"
    ! command -v kitty >/dev/null || line kitty "kitty colours (replaces kitty.conf)" "$kitty"
    if [ -n "$fprofiles" ] || [ -n "$cprofiles" ] || [ "$claude_ok" = 1 ] || { [ "$fwpro" = 1 ] && [ -n "$ee" ]; }; then echo; echo "  APPS"; fi
    [ -z "$fprofiles" ] || line floorp "Browser theme and dotted window buttons: $browsers" "$floorp"
    [ -z "$cprofiles" ] || line chromium "Dotted title bar in $cbrowsers (instead of their own)" "$chromium"
    [ "$claude_ok" = 0 ] || line claude "Claude Code widget: show plan limits too (sets its status line)" "$claude"
    if [ "$fwpro" = 1 ] && [ -n "$ee" ]; then line speakers "Framework 13 Pro speakers: an EasyEffects preset with clearer voices" "$speakers"; fi
    if [ -n "$missing" ] || { [ "$fwpro" = 1 ] && [ -z "$ee" ]; }; then
      echo; echo "  NEEDS YOUR PASSWORD ONCE"
      if [ "$fwpro" = 1 ] && [ -z "$ee" ]; then line x_speakers "Framework 13 Pro speakers: install EasyEffects, and a preset with clearer voices" "$x_speakers"; fi
      for x in $missing; do
        case $x in
          dictation) line x_dictation "Dictation (Super+H): install whisper-cpp, ydotool and wl-clipboard" "$x_dictation" ;;
          typing) line x_typing "Let dictation type the words (a udev rule for /dev/uinput)" "$x_typing" ;;
          fan) line x_fan "Let dictation start this Framework laptop's fan (a udev rule)" "$x_fan" ;;
          glass) line x_glass "Glass Dolphin: install Kvantum" "$x_glass" ;;
          titlebars) line x_titlebars "Dotted title bars: install KDE's Aurorae engine" "$x_titlebars" ;;
          charge) line x_charge "Battery charge limit: stop charging at 80% from the battery pop-up (a udev rule)" "$x_charge" ;;
          touchpad) line x_touchpad "Haptic touchpad: set its click force and haptic strength in Dot Settings (a udev rule)" "$x_touchpad" ;;
        esac
      done
    fi
    echo
    printf '  Type numbers to change them (like 3 5), or q to quit. [Enter to install] '
    read -r a || { echo; echo "No answer, so nothing more was done."; exit 1; }
    case "$a" in q|Q) echo "Nothing was changed."; exit 0 ;; "") break ;; esac
    for i in $a; do
      case "$i" in ''|*[!0-9]*) echo "  \"$i\" isn't one of the numbers."; continue ;; esac
      [ "$i" -ge 1 ] && [ "$i" -le "$n" ] || { echo "  There's no $i."; continue; }
      k="${keys[$((i - 1))]}"
      case "$k" in
        wall) case "$wall" in dots) wall=still ;; still) wall=none ;; *) wall=dots ;; esac ;;
        ff) case "$ff" in dots) ff=compact ;; compact) ff=minimal ;; *) ff=dots ;; esac ;;
        *) if [ "${!k}" = y ]; then printf -v "$k" n; else printf -v "$k" y; fi ;;
      esac
    done
    echo
  done
fi
# Dot Search on the desktop needs the bar's launcher
[ "$layout" = y ] || [ "$has_layout" = 1 ] || dsearch=n

# ---- the extras that need a password: before the files, so the checks below find what they installed ----
xtra=""; for x in dictation typing fan glass titlebars charge speakers touchpad; do v="x_$x"; [ "${!v}" != y ] || xtra="$xtra $x"; done
if [ -n "$xtra" ]; then
  echo "Setting up the extras you picked ($(echo $xtra | sed 's/ /, /g')). This asks for your password once."
  read -r -a sudo_cmd <<< "${FD_SUDO:-sudo}"
  mkdir -p "$state"; xlog="$(mktemp)"
  if "${sudo_cmd[@]}" bash "$here/system-extras.sh" --user "$(id -un)" $xtra 2>&1 | tee "$xlog"; then
    # packages it installed, so the uninstaller can mention them (it leaves them: other apps may use them)
    sed -n 's/^FDX installed //p' "$xlog" | tr ' ' '\n' | grep . >> "$state/extras-installed" || true
  else echo "The extras weren't set up (no password, or something failed). Dot Settings → Updates can do it later."; fi
  rm -f "$xlog"
  if [ "$x_speakers" = y ]; then ee="$(ee_dir)"; if [ -n "$ee" ]; then speakers=y; else echo "EasyEffects isn't there, so the speaker preset was skipped."; fi; fi
fi

# ---- save the original settings (only the first time, so a reinstall can't replace them) ----
trap 'echo; echo "Something failed, so the install stopped partway. To go back, run:  bash $state/uninstall.sh"' ERR
conf="kdeglobals kwinrc breezerc dolphinrc ksplashrc plasmarc kcminputrc kitty/kitty.conf plasmashellrc plasma-org.kde.plasma.desktop-appletsrc kdedefaults"
save() { local f; for f in $conf; do if [ -e "$C/$f" ]; then mkdir -p "$1/$(dirname "$f")"; cp -a "$C/$f" "$1/$f"; fi; done; }
bak="$S/framework-dots-backup-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$bak" "$state"; save "$bak"
cp "$here/uninstall.sh" "$state/uninstall.sh"
# for Dot Settings: the password extras, and what the glass Dolphin needs once Kvantum is there
cp "$here/system-extras.sh" "$state/system-extras.sh"; mkdir -p "$state/extras"; cp "$here/kvantum/dolphin" "$here/kvantum/plasma-dolphin-kvantum.conf" "$state/extras/"
if [ ! -d "$state/original" ]; then
  # Installed earlier with the old installer? Then its oldest backup has the real originals.
  old=""; if [ -d "$S/icons/nothing-dots" ]; then old="$(find "$S" -maxdepth 1 -type d -name 'framework-dots-backup-*' ! -path "$bak" | sort | head -1)"; fi
  rm -rf "$state/original.new"; mkdir -p "$state/original.new"; cp -a "${old:-$bak}/." "$state/original.new/"
  # Fonts that were already here are not ours to remove
  if [ -z "$old" ] && [ -d "$S/fonts/space-mono" ]; then touch "$state/keep-space-mono"; fi
  mv "$state/original.new" "$state/original"
fi

# Installed before the pointer was added? Then keep a note of the one in use now.
if [ ! -e "$state/original/kcminputrc" ] && [ -e "$C/kcminputrc" ] && ! grep -qs '^cursorTheme=framework-dots$' "$C/kcminputrc"; then cp -a "$C/kcminputrc" "$state/original/kcminputrc"; fi

# A changed accent colour goes back to orange while files are compared and copied, and is put back after
accent="$HOME/.local/bin/framework-dots-accent"
if [ -e "$C/framework-dots/accent" ] && [ -x "$accent" ]; then "$accent" reset --files-only --keep-choice --quiet || true; fi

# ---- files ----
echo "Copying files ..."
put() { mkdir -p "$2"; rm -rf "${2:?}/$(basename "$1")"; cp -a "$1" "$2/"; }
put "$here/icons/nothing-dots" "$S/icons"; put "$here/icons/nothing-dots-light" "$S/icons"
put "$here/cursors/framework-dots" "$S/icons"
# KDE looks for pointers in ~/.icons
if [ ! -e "$HOME/.icons/framework-dots" ]; then mkdir -p "$HOME/.icons"; rm -f "$HOME/.icons/framework-dots"; ln -s "$S/icons/framework-dots" "$HOME/.icons/framework-dots"; fi
mkdir -p "$S/icons/hicolor/scalable/apps"; cp "$here"/icons/hicolor/*.svg "$S/icons/hicolor/scalable/apps/"
for p in "$here"/plasmoids/*; do put "$p" "$S/plasma/plasmoids"; done
# The Dense Dot Clock is now the Dot Board Clock's "Dense dots" setting: swap any on the desktop for one in the same
# place with the same settings, then drop the old widget (kept if Plasma isn't running to swap them)
if [ -d "$S/plasma/plasmoids/local.dotdense" ]; then
  case "$(plasma 'var n = 0; desktops().forEach(function(d) { d.widgets("local.dotdense").forEach(function(w) {
      var g = w.geometry, keys = ["use24", "seconds", "grid", "backOpacity"], v = {}
      w.currentConfigGroup = ["General"]; keys.forEach(function(k) { v[k] = w.readConfig(k) })
      var c = d.addWidget("local.dotboard", g.x, g.y, g.width, g.height); c.currentConfigGroup = ["General"]
      keys.forEach(function(k) { if (v[k] !== undefined && v[k] !== null && v[k] !== "") c.writeConfig(k, v[k]) })
      c.writeConfig("dense", true); c.reloadConfig(); w.remove(); n++ }) }); print("FDM" + n)' || true)" in
    *FDM*) rm -rf "${S:?}/plasma/plasmoids/local.dotdense" ;; esac
fi
put "$here/wallpapers/plugin/framework.dots.wallpaper" "$S/plasma/wallpapers"
for x in "" -light; do put "$here/theme/breeze-rounded-dock$x" "$S/plasma/desktoptheme"; done
for x in "" light.; do put "$here/splash/framework.dots.${x}desktop" "$S/plasma/look-and-feel"; done
for x in "" Light; do put "$here/colors/FrameworkGraphite$x.colors" "$S/color-schemes"; done
[ -e "$state/keep-space-mono" ] || put "$here/fonts/space-mono" "$S/fonts"
put "$here/fonts/fd-dots" "$S/fonts"
put "$here/fonts/newsreader" "$S/fonts"
mkdir -p "$HOME/Pictures/Wallpapers"
for f in "$here"/wallpapers/still/*; do
  t="$HOME/Pictures/Wallpapers/$(basename "$f")"
  if [ ! -e "$t" ]; then cp "$f" "$t"; fi
  ! cmp -s "$f" "$t" || (cd "$HOME" && sha256sum "Pictures/Wallpapers/$(basename "$f")")
done > "$state/pictures.sha256"
for f in claude-usage framework-dots-mode framework-dots-accent framework-dots-search framework-dots-bookmarks framework-dots-recent framework-dots-picks framework-dots-clipboard framework-dots-rates framework-dots-answer framework-dots-battery-report framework-dots-slack framework-dots-contacts framework-dots-dictate framework-dots-fan-access framework-dots-settings framework-dots-doctor framework-dots-beat framework-dots-touchpad framework-dots-wallaccent; do put "$here/bin/$f" "$HOME/.local/bin"; done
rm -f "$HOME/.local/bin/framework-dots-symbols" "${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/symbols.json"   # Dot Search emoji, since taken out
# Glass Dolphin: our Kvantum style, used by Dolphin only (needs the kvantum package; other apps keep their look)
put "$here/kvantum/FrameworkDots" "$C/Kvantum"; put "$here/kvantum/FrameworkDotsLight" "$C/Kvantum"
kvp=""; for d in /usr/lib/qt6/plugins /usr/lib64/qt6/plugins /usr/lib/*-linux-gnu/qt6/plugins; do [ -e "$d/styles/libkvantum.so" ] && kvp=1; done
if [ -n "$kvp" ]; then
  if [ ! -e "$HOME/.local/bin/dolphin" ] || grep -qs 'Framework Dots: Dolphin opens in the glass' "$HOME/.local/bin/dolphin"; then
    cp "$here/kvantum/dolphin" "$HOME/.local/bin/dolphin"; chmod +x "$HOME/.local/bin/dolphin"
    mkdir -p "$C/systemd/user/plasma-dolphin.service.d"; cp "$here/kvantum/plasma-dolphin-kvantum.conf" "$C/systemd/user/plasma-dolphin.service.d/framework-dots-kvantum.conf"
  else echo "Kept your own: ~/.local/bin/dolphin (so Dolphin keeps its usual look)"; fi
  k="$C/Kvantum/kvantum.kvconfig"
  if [ ! -e "$k" ] || grep -qsx 'theme=FrameworkDots\(Light\)\?' "$k"; then printf '[General]\ntheme=FrameworkDots\n' > "$k"; touch "$state/kvantum"; fi
fi
 rm -f "$S/applications/framework-dots-accent.desktop"     # the accent colour is in Dot Settings now
# Dot Settings (the window that framework-dots-settings opens), and the fastfetch designs it can switch between
put "$here/applications/framework-dots-settings.desktop" "$S/applications"; put "$here/settings" "$state"
mkdir -p "$state/fastfetch-styles"; cp "$here"/terminal/fastfetch/styles/*.jsonc "$state/fastfetch-styles/"
mkdir -p "$C/systemd/user"; cp "$here"/systemd/* "$C/systemd/user/"
if [ "$kitty" = y ]; then mkdir -p "$C/kitty"; rm -f "$C/kitty/kitty.conf"; cp "$here/kitty/kitty.conf" "$C/kitty/kitty.conf"; cp "$here/kitty/kitty.conf" "$state/kitty.conf.ours"
  # kitty switches between these by itself
  for f in "$here"/kitty/*-theme.auto.conf; do
    t="$C/kitty/$(basename "$f")"; if [ ! -e "$t" ] || cmp -s "$t" "$state/$(basename "$f")"; then cp "$f" "$t"; cp "$f" "$state/"; else echo "Kept your own: $t"; fi
  done
fi
# Terminal looks: only where nothing exists yet, or where it's an unedited copy from an earlier run
if [ "$term" = y ]; then
  skipped=""; new="$state/terminal.new"; : > "$new"
  while IFS= read -r f; do
    case "$f" in bin/*) t=".local/$f" ;; konsole/*) t=".local/share/$f" ;; *) t=".config/$f" ;; esac
    # Settings for a terminal you don't have would only be clutter
    case "$f" in alacritty/*) command -v alacritty >/dev/null || continue ;; ghostty/*) command -v ghostty >/dev/null || continue ;; esac
    src="$here/terminal/$f"; [ "$f" != fastfetch/config.jsonc ] || src="$here/terminal/fastfetch/styles/${ff:-dots}.jsonc"
    if [ -e "$HOME/$t" ] && ! cmp -s "$src" "$HOME/$t"; then
      h="$(sha256sum < "$HOME/$t" | cut -d' ' -f1)"
      if ! grep -qsF "$h  $t" "$state/terminal.sha256"; then skipped="$skipped ~/$t"; continue; fi
    fi
    # A second Neovim config would clash with the first
    if [ "$f" = nvim/init.lua ] && [ -e "$C/nvim/init.vim" ]; then skipped="$skipped ~/.config/nvim/init.vim"; continue; fi
    if [ ! -e "$HOME/$t" ] || grep -qsF "  $t" "$state/terminal.sha256"; then
      mkdir -p "$(dirname "$HOME/$t")"; cp "$src" "$HOME/$t"; (cd "$HOME" && sha256sum "$t") >> "$new"
    fi
  done < <(cd "$here/terminal" && find . -type f ! -path '*/__pycache__/*' | sed 's#^\./##' | sort)
  mv "$new" "$state/terminal.sha256"
  [ -z "$skipped" ] || echo "Kept your own:$skipped"
  if command -v bat >/dev/null; then bat cache --build >/dev/null 2>&1 || true; fi
  # Only a pointer to our colours is added to your git settings
  # shellcheck disable=SC2088  # git expands the ~ itself
  if command -v delta >/dev/null && command -v git >/dev/null && ! grep -qx '~/.config/delta/framework-dots.gitconfig' <<< "$(git config --global --get-all include.path 2>/dev/null)"; then
    # shellcheck disable=SC2088  # git expands the ~ itself
    git config --global --add include.path '~/.config/delta/framework-dots.gitconfig' || true
  fi
  # Alacritty: one import line in your own alacritty.toml points to our colours, which follow light/dark mode
  if command -v alacritty >/dev/null; then
    a="$C/alacritty/alacritty.toml"; line='import = ["~/.config/alacritty/framework-dots.toml"]'
    cp "$here/terminal/alacritty/framework-dots-dark.toml" "$C/alacritty/framework-dots.toml" 2>/dev/null || { mkdir -p "$C/alacritty"; cp "$here/terminal/alacritty/framework-dots-dark.toml" "$C/alacritty/framework-dots.toml"; }
    if [ ! -e "$a" ]; then printf '[general]\n%s\n' "$line" > "$a"; echo "created" > "$state/alacritty"
    elif ! grep -qF 'framework-dots.toml' "$a"; then
      cp "$a" "$state/alacritty.toml.before"
      # goes last in your own import list if you have one, so its colours win; otherwise it gets a line of its own
      if python3 -I - "$a" <<'P'
import os, re, shutil, sys
p, ours = os.path.realpath(sys.argv[1]), '"~/.config/alacritty/framework-dots.toml"'
s = open(p, encoding="utf-8").read()
def end_of_list(s, i):
    """where the list opened just before i closes, and the last character in it that isn't a space or a comment"""
    last = "["
    while i < len(s):
        c = s[i]
        if c == "]": return i, last
        if c == "#": i = (s.find("\n", i) + 1) or len(s); continue
        if c in "\"'":
            i += 1
            while i < len(s) and s[i] != c: i += 2 if c == '"' and s[i] == "\\" else 1
        if not c.isspace(): last = c
        i += 1
    sys.exit(1)
m = re.search(r"^[ \t]*(?:general\.)?import[ \t]*=[ \t]*\[", s, re.M)
g = re.search(r"^[ \t]*\[general\].*$", s, re.M)
if m:
    e, last = end_of_list(s, m.end())
    n = s[:e] + ("" if last in "[," else ", ") + ours + s[e:]
elif g: n = s[:g.end()] + "\nimport = [" + ours + "] #framework-dots" + s[g.end():]
else: n = s + ("\n" if s and not s.endswith("\n") else "") + "\n[general]\nimport = [" + ours + "] #framework-dots\n"
try:
    import tomllib
    try: tomllib.loads(n)
    except ValueError: sys.exit(1)
except ImportError: pass        # Python before 3.11
t = p + ".fdtmp"
with open(t, "w", encoding="utf-8") as f: f.write(n)
shutil.copymode(p, t); os.replace(t, p)
P
      then echo "added" > "$state/alacritty"
      else echo "Left your alacritty.toml alone. For Dotware's colours, add \"~/.config/alacritty/framework-dots.toml\" to its import list."; fi
    fi
  fi
  # Ghostty: one include line at the end of your own config points to our settings and colours
  if command -v ghostty >/dev/null; then
    g="$C/ghostty/config.ghostty"; [ -e "$g" ] || [ ! -e "$C/ghostty/config" ] || g="$C/ghostty/config"
    line='config-file = ?framework-dots.ghostty'
    if [ ! -e "$g" ]; then mkdir -p "$C/ghostty"; printf '%s\n' "$line" > "$g"; echo "created $g" > "$state/ghostty"
    elif ! grep -qF 'framework-dots.ghostty' "$g"; then
      cp "$g" "$state/ghostty.before"; printf '\n# Framework Dots (the uninstaller takes these two lines out)\n%s\n' "$line" >> "$g"; echo "added $g" > "$state/ghostty"
    fi
  fi
  # Konsole: our profile becomes the default only if you haven't picked one
  if command -v konsole >/dev/null && [ -z "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" ]; then
    kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile 'Framework Dots.profile'; touch "$state/konsole-default"
  fi
fi
for x in dissolve minimize desktops maximize focusdim; do put "$here/effects/framework_dots_$x" "$S/kwin/effects"; done
for x in glow gaps; do put "$here/kwin-scripts/framework_dots_$x" "$S/kwin/scripts"; done
put "$here/tabbox/framework_dots" "$S/kwin/tabbox"
mkdir -p "$S/org.kde.syntax-highlighting/themes"; cp "$here"/kate/*.theme "$S/org.kde.syntax-highlighting/themes/"
# Title bars: need KDE's Aurorae engine, which some systems don't install
for x in "" -light; do put "$here/aurorae/framework-dots$x" "$S/aurorae/themes"; done
deco=y; if [ -z "$(find /usr/lib /usr/lib64 -name 'org.kde.kwin.aurorae.so' 2>/dev/null | head -1)" ]; then
  deco=n; echo "Skipping the dotted title bars: KDE's Aurorae engine isn't installed."
  for x in "" light.; do sed -i 's/^library=org.kde.kwin.aurorae$/library=org.kde.breeze/; s/^theme=__aurorae__svg__framework-dots.*$/theme=Breeze/' "$S/plasma/look-and-feel/framework.dots.${x}desktop/contents/defaults"; done
fi
# Dotted volume/brightness pop-up: overrides one QML module for plasmashell only
# (Arch keeps it in /usr/lib, Fedora and openSUSE in /usr/lib64, Debian and Ubuntu in /usr/lib/<arch>-linux-gnu)
sys=""
for q in "$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null || true)" /usr/lib/qt6/qml /usr/lib64/qt6/qml /usr/lib/*-linux-gnu/qt6/qml; do
  if [ -n "$q" ] && [ -f "$q/org/kde/plasma/workspace/osd/Osd.qml" ]; then sys="$q/org/kde/plasma/workspace/osd"; break; fi
done
if [ -n "$sys" ]; then
  o="$S/plasma-qml/org/kde/plasma/workspace/osd"; mkdir -p "$o" "$C/systemd/user/plasma-plasmashell.service.d"
  grep -v '^prefer' "$sys/qmldir" > "$o/qmldir"; cp "$sys/Osd.qml" "$sys/plasmashell_osd.qmltypes" "$o/"; cp "$here/osd/OsdItem.qml" "$o/"; ln -sf "$sys/libplasmashell_osd.so" "$o/"
  printf '[Service]\nEnvironment=QML_IMPORT_PATH=%%h/.local/share/plasma-qml\n' > "$C/systemd/user/plasma-plasmashell.service.d/dot-osd.conf"
else
  echo "Skipping the dotted volume pop-up: KDE keeps its files somewhere else on this system."
fi
fc-cache -f "$S/fonts" 2>/dev/null || true

# Firefox-based browsers: the theme's two files in each profile's chrome folder, and the setting that lets the browser
# read them (user.js)
if [ "$floorp" = y ] && [ -n "$fprofiles" ]; then
  { while read -r d; do
    mkdir -p "$d/chrome"
    for f in userChrome.css userContent.css; do
      if [ -e "$d/chrome/$f" ] && ! grep -qs 'Graphite / orange dot theme' "$d/chrome/$f"; then   # your own: kept for the uninstaller
        b="$state/floorp-before/$(basename "$d")"; mkdir -p "$b"; [ -e "$b/$f" ] || cp -a "$d/chrome/$f" "$b/$f"
      fi
      cp "$here/floorp/$f" "$d/chrome/$f"
    done
    if ! grep -qs '"toolkit.legacyUserProfileCustomizations.stylesheets", true' "$d/user.js"; then
      printf '// Dotware: lets Floorp read the theme in chrome/ (the uninstaller takes these two lines out)\nuser_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);\n' >> "$d/user.js"
    fi
    echo "$d"
  done <<< "$fprofiles"; cat "$state/floorp" 2>/dev/null || true; } | sort -u > "$state/floorp.new"
  mv "$state/floorp.new" "$state/floorp"
  echo "Added the browser theme to $browsers (restart the browser to see it)."
fi
# Chromium-based browsers: their "Use system title bar and borders" setting, so KWin draws the dotted title bar
if [ "$chromium" = y ] && [ -n "$cprofiles" ]; then
  r="$(printf '%s\n' "$cprofiles" | { mapfile -t a; chromium_frame on "${a[@]}"; })"
  { printf '%s\n' "$r" | sed -n 's/^done\t//p'; cat "$state/chromium" 2>/dev/null || true; } | sort -u | sed '/^$/d' > "$state/chromium.new"; mv "$state/chromium.new" "$state/chromium"
  if grep -q '^open' <<< "$r"; then echo "$cbrowsers: one is open, so it keeps its own title bar. Close it and run this again, or turn on Settings > Appearance > Use system title bar and borders."
  else echo "$cbrowsers now use the dotted title bar."; fi
fi
# Claude Code: its status line records the plan limits for the usage widget (only if it had none)
if [ "$claude" = y ]; then
  if python3 -I - <<'P'
import json, os, shutil
p = os.path.realpath(os.path.expanduser("~/.claude/settings.json"))        # the file itself, if it's a link
d = json.load(open(p)) if os.path.exists(p) else {}
if "statusLine" not in d:
    d["statusLine"] = {"type": "command", "command": "~/.local/bin/claude-usage --record"}
    t = p + ".fdtmp"
    with open(os.open(t, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f: json.dump(d, f, indent=2); f.write("\n")
    if os.path.exists(p): shutil.copymode(p, t)        # it can hold keys, so it stays as private as it was
    os.replace(t, p)
P
  then touch "$state/claude-statusline"; echo "Claude Code now records your plan limits for the usage widget."
  else echo "Couldn't change Claude Code's settings, so the widget shows tokens only."; fi
fi

# Framework 13 Pro speakers: the preset, loaded for the speakers unless they already have a preset of their own
if [ "$speakers" = y ] && [ -n "$ee" ]; then
  pname="Dotware FW13 Pro Speakers"; mkdir -p "$ee/output" "$ee/autoload/output" "$state"
  # EasyEffects watches its folder and can crash on a half-written file, so write under another name and rename
  cp "$here/audio/$pname.json" "$ee/output/.fd-preset.tmp" && mv -f "$ee/output/.fd-preset.tmp" "$ee/output/$pname.json"
  rec="preset $ee/output/$pname.json"
  # EasyEffects names an autoload file after the sound card and port, like "alsa_output...analog-stereo:Speakers.json"
  al="$(command -v pactl >/dev/null && pactl -f json list sinks 2>/dev/null | EE="$ee" PN="$pname" python3 -I -c '
import json, os, sys
try: sinks = json.load(sys.stdin)
except Exception: sys.exit()
for s in sinks:
    for p in s.get("ports", []):
        if "speaker" not in p.get("name", ""): continue
        f = os.path.join(os.environ["EE"], "autoload/output", s["name"] + ":" + p["description"] + ".json")
        if os.path.exists(f): print("kept"); sys.exit()
        json.dump({"device": s["name"], "device-description": s.get("description", ""), "device-profile": p["description"],
                   "preset-name": os.environ["PN"]}, open(f, "w"), indent=4)
        print(f); sys.exit()' || true)"
  case "$al" in
    kept) echo "Added the speaker preset \"$pname\". Your speakers already load a preset of their own, so pick it in EasyEffects → Presets to try it." ;;
    "") echo "Added the speaker preset \"$pname\". Pick it in EasyEffects → Presets." ;;
    *) rec="$rec
autoload $al"; echo "Added the speaker preset \"$pname\", and the speakers now load it (EasyEffects → Presets switches it)." ;;
  esac
  # EasyEffects has to run in the background for the preset to play: start it with the desktop, unless something does already
  if [ -z "$(grep -ls -i 'easyeffects' "$C"/autostart/*.desktop 2>/dev/null | head -1)" ]; then
    x="easyeffects"; case "$ee" in */.var/app/*) x="flatpak run com.github.wwmm.easyeffects" ;; esac
    mkdir -p "$C/autostart"
    printf '[Desktop Entry]\nType=Application\nName=Easy Effects\nExec=%s --service-mode --hide-window\nIcon=com.github.wwmm.easyeffects\nX-KDE-autostart-phase=2\nX-Dotware=speakers\n' "$x" > "$C/autostart/easyeffects-service.desktop"
    rec="$rec
autostart $C/autostart/easyeffects-service.desktop"
  fi
  { cat "$state/speakers" 2>/dev/null || true; echo "$rec"; } | sort -u > "$state/speakers.new"; mv "$state/speakers.new" "$state/speakers"
  if [ -z "${FD_TEST:-}" ] && [ "$al" != kept ] && [ -n "$al" ]; then
    if pgrep -u "$(id -u)" -x easyeffects >/dev/null; then easyeffects -l "$pname" >/dev/null 2>&1 || true
    else case "$ee" in */.var/app/*) setsid flatpak run com.github.wwmm.easyeffects --service-mode --hide-window >/dev/null 2>&1 & ;; *) setsid easyeffects --service-mode --hide-window >/dev/null 2>&1 & ;; esac; fi
  fi
fi

if [ -e "$C/framework-dots/accent" ]; then "$accent" reapply --files-only --quiet || echo "Couldn't put your accent colour back. Run: framework-dots-accent reapply"; fi

# ---- settings (uninstall.sh has the same list) ----
echo "Changing settings ..."
k() { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }
F="Space Mono,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; for x in font menuFont toolBarFont fixed; do k kdeglobals General $x "$F"; done
k kdeglobals General smallestReadableFont "Space Mono,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; k kdeglobals WM activeFont "$F"
k kdeglobals KDE frameContrast 0.1; k breezerc Windeco TitleAlignment AlignCenter; k breezerc Windeco DrawBackgroundGradient false; k breezerc Common OutlineIntensity OutlineLow
k dolphinrc General ShowStatusBar Small; k dolphinrc General ShowZoomSlider false; k dolphinrc IconsMode IconSize 80; k dolphinrc IconsMode PreviewSize 96
k ksplashrc KSplash Engine KSplashQML; k ksplashrc KSplash Theme framework.dots.desktop; k plasmarc Theme name breeze-rounded-dock
k kdeglobals KDE LookAndFeelPackage framework.dots.desktop; k kdeglobals KDE DefaultDarkLookAndFeel framework.dots.desktop; k kdeglobals KDE DefaultLightLookAndFeel framework.dots.light.desktop
# What you switched off in Dot Settings stays off when you update
off() { [ -e "$state/off.$1" ]; }
kde_fx() { case "$1" in dissolve) echo "scale glide fade" ;; minimize) echo "squash magiclamp" ;; desktops) echo "slide fadedesktop" ;; maximize) echo maximize ;; esac; }
off alttab || k kwinrc TabBox LayoutName framework_dots
for x in dissolve minimize desktops maximize; do
  off fx.$x && continue
  k kwinrc Plugins framework_dots_${x}Enabled true; for y in $(kde_fx $x); do k kwinrc Plugins ${y}Enabled false; done
done
# focus dimming: idle until the Focus Timer runs a round (and only if Dot Settings has it on)
k kwinrc Plugins framework_dots_focusdimEnabled true
# the window glow, and small gaps for windows tiled with Super+arrows so it has room
if [ "$glow" = y ]; then k kwinrc Plugins framework_dots_glowEnabled true; k kwinrc Plugins framework_dots_gapsEnabled true
else k kwinrc Plugins framework_dots_glowEnabled false; k kwinrc Plugins framework_dots_gapsEnabled false; fi
# GTK 4 apps that draw their own title bar (libadwaita ones) get the same dotted buttons; KDE only does this for GTK 3
mkdir -p "$C/gtk-4.0"; cp -R "$here/gtk4/." "$C/gtk-4.0/"
gtk4buttons() { local f="$C/gtk-4.0/gtk.css"; mkdir -p "$C/gtk-4.0"; touch "$f" 2>/dev/null || true; [ -w "$f" ] || { echo "Left $f alone: it can't be written to." >&2; return 0; }; sed -i --follow-symlinks "/@import .dotware-buttons\.css.;/d" "$f"; [ "$1" = off ] || { awk -v i="@import 'dotware-buttons.css';" 'BEGIN{d=0} !d && !/^[[:space:]]*(@import|\/\*|$)/ {print i; d=1} {print} END{if(!d) print i}' "$f" > "$f.fdtmp" && cat "$f.fdtmp" > "$f"; rm -f "$f.fdtmp"; }; }
if [ "$deco" = y ] && ! off titlebars; then gtk4buttons on; else gtk4buttons off; fi
if [ "$deco" = y ] && ! off titlebars; then g=org.kde.kdecoration2; k kwinrc $g library org.kde.kwin.aurorae; k kwinrc $g theme __aurorae__svg__framework-dots; k kwinrc $g BorderSize Tiny; k kwinrc $g BorderSizeAuto false; fi
if [ -n "${FD_TEST:-}" ]; then k kdeglobals General ColorScheme FrameworkGraphite; k kdeglobals Icons Theme nothing-dots; k kcminputrc Mouse cursorTheme framework-dots; echo "Done (test mode)."; exit 0; fi

plasma-apply-colorscheme FrameworkGraphite >/dev/null || true
ci="$(find /usr/lib /usr/lib64 /usr/libexec -name plasma-changeicons 2>/dev/null | head -1 || true)"
if [ -n "$ci" ]; then "$ci" nothing-dots >/dev/null 2>&1 || k kdeglobals Icons Theme nothing-dots; else k kdeglobals Icons Theme nothing-dots; fi
plasma-apply-cursortheme framework-dots >/dev/null 2>&1 || k kcminputrc Mouse cursorTheme framework-dots
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1 || true
# Super+T opens a terminal, and Edit Tiles moves to Super+Shift+T. Only if they're still KDE's defaults and the key is free.
ga() { busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel "$@" 2>/dev/null; }
tiles='4 kwin "Edit Tiles" KWin "Toggle Tiles Editor"'
if [ "$(eval ga shortcutKeys as $tiles)" = "a(ai) 1 4 268435540 0 0 0" ]; then
  eval ga setForeignShortcutKeys "'asa(ai)'" $tiles 1 4 301989972 0 0 0 >/dev/null && touch "$state/edit-tiles-moved"
fi
if [ "$(ga actionList '(ai)' 4 268435540 0 0 0)" = "as 0" ]; then
  term=""; for t in com.mitchellh.ghostty kitty org.kde.konsole; do for d in "$S/applications" /usr/share/applications /usr/local/share/applications; do [ -z "$term" ] && [ -f "$d/$t.desktop" ] && term="$t.desktop"; done; done
  if [ -n "$term" ]; then
    ga doRegister as 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" >/dev/null
    ga setForeignShortcutKeys 'asa(ai)' 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" 1 4 268435540 0 0 0 >/dev/null && echo "$term" > "$state/terminal-shortcut"
    # switch it on now; otherwise KDE only starts listening for it at the next login
    ga setShortcut 'asaiu' 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" 1 268435540 2 >/dev/null
  fi
fi
fx() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" >/dev/null 2>&1 || true; }
# Our animations take over now (an update's new code too: each is unloaded first), and the glow scripts reload, so
# nothing needs a logout. The glow loads its code fresh each start (see its main.qml), so KWin can't keep an old copy.
for x in dissolve minimize desktops maximize; do
  off fx.$x && continue
  for y in $(kde_fx $x); do fx unloadEffect $y; done; fx unloadEffect framework_dots_$x; fx loadEffect framework_dots_$x
done
fx unloadEffect framework_dots_focusdim; fx loadEffect framework_dots_focusdim
for x in glow gaps; do busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s framework_dots_$x >/dev/null 2>&1 || true; done
busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting start >/dev/null 2>&1 || true
rm -f "$HOME"/.cache/plasma_theme_breeze-rounded-dock* "$HOME/.cache/ksvg-elements"
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable --now framework-dots-mode.path framework-dots-mode.service >/dev/null 2>&1 || true
systemctl --user enable --now framework-dots-wallaccent.path >/dev/null 2>&1 || true     # does nothing unless "Match my wallpaper" is on
# dictation (Super+H); it tells you to install whisper-cpp the first time if it's missing
systemctl --user enable framework-dots-dictate.service >/dev/null 2>&1 || true
systemctl --user restart framework-dots-dictate.service >/dev/null 2>&1 || true
# the glow's Pulse to music: systemd starts the listener only when the glow asks (and only if that's switched on)
systemctl --user enable --now framework-dots-beat.socket >/dev/null 2>&1 || true
echo "Restarting the taskbar ..."
systemctl --user restart plasma-plasmashell 2>/dev/null || echo "Couldn't restart the taskbar. Logging out and back in will do it."
ready=0; for _ in $(seq 30); do sleep 1; case "$(plasma 'print("FDOK")' || true)" in *FDOK*) ready=1; break ;; esac; done

if [ "$ready" = 1 ]; then
  sleep 4
  if [ "$layout" = y ]; then
    ids="$(plasma "$(cat "$here/layout.js")" | sed -n 's/.*FDIDS \([0-9]* [0-9]*\).*/\1/p' || true)"
    case "$ids" in *[0-9]*) echo "$ids" >> "$state/panels"; echo "Added the bar, dock and widgets." ;; *) echo "The bar and dock may not have been added. Run this installer again to retry." ;; esac
  fi
  # Once: the lyrics moved into the moving wallpaper, which takes no room on the desktop. The board the installer used
  # to place is taken off (anyone can add it back from Add Widgets, and the wallpaper's own lyrics then step aside).
  if [ ! -e "$state/lyrics-in-wallpaper" ]; then
    grep -q FDLY <<< "$(plasma 'desktops().forEach(function(d) { d.widgets("local.dotlyrics").forEach(function(w) { w.remove() }) }); print("FDLY")')" && touch "$state/lyrics-in-wallpaper"
  fi
  # Alt+Space opens Dot Search (the Dot Launcher's shortcut). KRunner keeps Alt+F2 and the Search key.
  if [ ! -e "$state/alt-space" ] && grep -q 'FDL[1-9]' <<< "$(plasma 'var n = 0; panels().forEach(function(p) { n += p.widgets("local.dotlauncher").length }); print("FDL" + n)')"; then
    kr="4 org.kde.krunner.desktop _launch KRunner KRunner"
    k0="$(eval ga shortcutKeys as $kr || true)"
    case "$k0" in *" 4 134217760 0 0 0"*)
      rest="$(echo "${k0#a(ai) }" | cut -d' ' -f2- | sed 's/\(^\| \)4 134217760 0 0 0\( \|$\)/ /; s/^ *//; s/ *$//')"
      eval ga setForeignShortcutKeys "'asa(ai)'" $kr $(( $(echo $rest | wc -w) / 5 )) $rest >/dev/null && echo "$k0" > "$state/krunner-keys" ;;
    esac
    if [ "$(ga actionList '(ai)' 4 134217760 0 0 0)" = "as 0" ]; then
      plasma 'var done = false; panels().forEach(function(p) { p.widgets("local.dotlauncher").forEach(function(w) { if (!done) { w.globalShortcut = "Alt+Space"; done = true } }) })' >/dev/null && touch "$state/alt-space"
    else echo "Alt+Space is used by something else, so Dot Search has no shortcut. Set one: right-click the launcher button, Configure, Keyboard Shortcuts."; fi
  fi
  # Super on its own opens the app menu: that's KDE's default (Super and Alt+F1 on "Activate Application Launcher"), but it
  # can go missing. Put Super back if nothing else uses it, keeping the action's other keys.
  if [ "$(ga actionList '(ai)' 4 16777250 0 0 0)" = "as 0" ]; then
    al='4 plasmashell "activate application launcher" plasmashell "Activate Application Launcher"'
    k0="$(eval ga shortcutKeys as $al || true)"
    case "$k0" in "a(ai) "*) case "${k0#a(ai) }" in *[!0-9\ ]*) ;; *)
      n="${k0#a(ai) }"; rest="${n#"${n%% *}"}"
      eval ga setShortcutKeys "'asa(ai)u'" $al $(( ${n%% *} + 1 )) 4 16777250 0 0 0 $rest 6 >/dev/null && echo "Super opens the app menu again." ;; esac ;; esac
  fi
  # Dot Network takes the network icon's place. KDE's own shows "no network" while a VPN kill switch is on.
  if [ ! -e "$state/tray-network" ]; then
    plasma 'var out = "FDT"; panels().forEach(function(p) { p.widgets("org.kde.plasma.systemtray").forEach(function(t) {
      t.currentConfigGroup = ["General"]; var e = t.readConfig("extraItems") || []; if (typeof e === "string") e = e ? e.split(",") : [];
      if (e.indexOf("org.kde.plasma.networkmanagement") >= 0) out += " " + t.id;
      e = e.filter(function(x) { return x !== "org.kde.plasma.networkmanagement" });
      t.writeConfig("extraItems", e); t.reloadConfig() }) }); print(out)' | grep -o 'FDT[0-9 ]*' > "$state/tray-network" || true
  fi
  # The right end of the bar: the tray's arrow, the rest of ours, Dot Dictate, the bell, Bluetooth, Wi-Fi and the battery
  # (see taskbar.js). Once per bar layout version; the bar shows it after it restarts at the end.
  if [ ! -e "$state/taskbar-2" ]; then
    sni="$(busctl --user get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems 2>/dev/null | { grep -o '"[^"]*"' || true; } | tr -d '"' | while read -r it; do
      svc="${it%%/*}"; obj="/${it#*/}"; [ "$obj" != "/$it" ] || obj=/StatusNotifierItem
      busctl --user get-property "$svc" "$obj" org.kde.StatusNotifierItem Id 2>/dev/null | sed -n 's/^s "\(.*\)"$/\1/p'
    done | sed 's/["\\]//g; s/.*/"&"/' | paste -sd, - || true)"
    # twice: Plasma rewrites a bar's order just after a widget is added, so the second run (which adds nothing) sets it
    plasma "var sni = [$sni];
$(cat "$here/taskbar.js")" >/dev/null 2>&1 || true; sleep 2
    case "$(plasma "var sni = [$sni];
$(cat "$here/taskbar.js")" || true)" in
      *FDTB[1-9]*) touch "$state/taskbar-2"; trayrestart=1 ;; *FDTB0*) touch "$state/taskbar-2" ;;
    esac
  fi
  case "$wall" in still*|dots)
    # Remember the old wallpaper, unless it's already ours
    if [ ! -e "$state/wallpaper" ]; then
      plasma 'desktops().forEach(function(d) { d.currentConfigGroup = ["Wallpaper", d.wallpaperPlugin, "General"]; print("FDW|" + d.id + "|" + d.wallpaperPlugin + "|" + (d.readConfig("Image") || "") + "|\n") })' | grep '^FDW' > "$state/wallpaper" || true
    fi
    if [ "$wall" = dots ]; then
      plasma 'desktops().forEach(function(d) { d.wallpaperPlugin = "framework.dots.wallpaper" })' >/dev/null || echo "Couldn't set the wallpaper. Right-click the desktop to choose it."
    else
      plasma-apply-wallpaperimage "$HOME/Pictures/Wallpapers/dot-matrix-blackhole.png" >/dev/null 2>&1 || echo "Couldn't set the wallpaper. Right-click the desktop to choose it."
    fi ;;
  esac
elif [ "$layout" = y ]; then
  echo "The taskbar took too long to come back, so the bar and dock weren't added. Log in again and rerun this."
fi
# Typing on the desktop: Plasma sends it to whatever answers as KRunner; with this, that's our helper
if [ "$dsearch" = y ]; then
  # KRunner is started on demand as plasma-krunner.service; this makes that service run our helper instead
  d="$C/systemd/user/plasma-krunner.service.d"; mkdir -p "$d"
  printf '# Dotware: Dot Search stands in for KRunner. Delete this file to get KRunner back.\n[Service]\nExecStart=\nExecStart=/usr/bin/env python3 %%h/.local/bin/framework-dots-search\n' > "$d/framework-dots-search.conf"
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user stop plasma-krunner.service 2>/dev/null || true
  pkill -x krunner 2>/dev/null || true             # one started some other way still holds the name
  sleep 1
  systemctl --user start plasma-krunner.service 2>/dev/null && touch "$state/desktop-search" || echo "Dot Search couldn't take over typing on the desktop (KRunner still does it)."
elif [ -e "$state/desktop-search" ]; then      # chosen before, not this time: KRunner again
  rm -f "$C/systemd/user/plasma-krunner.service.d/framework-dots-search.conf" "$state/desktop-search"; rmdir "$C/systemd/user/plasma-krunner.service.d" 2>/dev/null || true
  systemctl --user daemon-reload 2>/dev/null || true; systemctl --user stop plasma-krunner.service 2>/dev/null || true
fi
trap - ERR
# which version this is, for Dot Settings' update check (from the download, or from git)
if [ -n "${FD_COMMIT:-}" ]; then echo "$FD_COMMIT" > "$state/commit"
elif command -v git >/dev/null && git -C "$here" rev-parse HEAD >/dev/null 2>&1; then git -C "$here" rev-parse HEAD > "$state/commit"
else rm -f "$state/commit"; fi
# the tray moved: the bar shows the new order once it restarts
if [ -n "${trayrestart:-}" ]; then systemctl --user restart plasma-plasmashell 2>/dev/null || true; fi
echo
echo "Done. Everything is reloaded; reopen any apps that are open to see the new fonts and colours in them."
[ "$layout" != y ] || echo "To remove your old panel: right-click it, choose Show Panel Configuration, then Remove."
echo "To undo everything:  bash ~/.local/share/framework-dots/uninstall.sh"
echo "A copy of your settings from before this run is in ~/.local/share/$(basename "$bak")"
