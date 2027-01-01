#!/usr/bin/env bash
# Dotware installer for KDE Plasma 6. Installs for the current user; no root needed.
#   ./install.sh                 shows the choices in a window first (or in the terminal, if it can't open one)
#   --text                       shows the choices in the terminal
#   ./install.sh --yes           no questions: theme only, unless you add the options below
#   --bar, --dock, --widgets     add the top bar, the dock or the desktop widgets (--no-bar and so on: don't)
#   --widgets=clock,weather      only these widgets: clock music weather calendar notes system countdown phone
#   --layout / --no-layout       all three, or none of them
#   --bar-at top|bottom          where the new bar goes, if no panel of yours is there (the new dock takes the first free edge: bottom, left or right)
#   --screen 1|2|...             which screen the new bar, dock and widgets go on
#   --clear-widgets              takes off the desktop widgets you have now; uninstalling puts them back
#   --in-bar=LIST                what the new bar has besides the menu, workspaces and clock: shortcuts meters music timer claude battery, or none
#   --dock-apps=LIST             the apps pinned to the new dock: files, browser, or a menu entry's name like org.kde.kate
#   --replace-panel              takes off the panels on the bar's screen; uninstalling puts them back. --replace-panel=top,left: only those
#   --wallpaper blackhole|swirl|dunes|dive|life|rain|stars|waves|houses|riverwalk|reef|deepsea|lake|train|still|none   (all but the last two move; dots is the black hole)
#   --look Dotware|Phosphor|Quiet|Tide   a ready-made look: accent colour, wallpaper and glow
#   --mode dark|light|sun|07:00-19:00   light or dark windows (sun: light by day, dark by night; or light between two times)
#   --accent COLOUR              #rrggbb, or orange red pink purple blue cyan green lime yellow white, or wallpaper (match yours)
#   --menu rail|search|index|lists|small|kde   the app menu in the bar
#   --keep=icons,fonts,pointer   leaves these as you have them
#   --size smaller|normal|large|larger   the size of everything on screen (KDE's display scaling)
#   --animations=LIST            only these: dissolve minimize maximize desktops, or none
#   --wallpaper-speed 25-200, --wallpaper-brightness 40-250   in percent, for the moving ones
#   --no-lyrics, --no-wallpaper-music   no song lyrics on the wallpaper; it doesn't move to music
#   --board-style card|bare|paper|round   the look of the desktop widgets
#   --city NAME, --temps c|f|both   for the weather (your city is sent to open-meteo.com)
#   --clock 12|24                a 12 or 24-hour clock (otherwise as KDE has it)
#   --gaps PIXELS                space around windows tiled with Super+arrows (0: none)
#   --power laptop|pc|auto       easy on the battery, smoothest, or whichever fits the charger
#   --kitty / --no-kitty         use (or don't use) the kitty terminal colours
#   --ghostty / --no-ghostty     the same for Ghostty (otherwise it goes with --terminal)
#   --terminal / --no-terminal   add (or don't add) the looks for fastfetch, fish, btop, cava, bat, delta, lazygit, fzf, eza, micro and nvim
#   --fastfetch dots|minimal   the fastfetch design (dots: big dotted logo and the full list)
#   --logo os|framework|tuxedo|system76|thinkpad   the logo fastfetch shows (without it: os, your system's own)
#   --desktop-search / --no-desktop-search   typing on the desktop opens Dot Search instead of KRunner
#   --glow / --no-glow           a dotted glow around the window you're using
#   --chromium / --no-chromium   Chrome, Chromium, Brave and Edge use the dotted title bar instead of their own
#   --floorp / --no-floorp       the theme for Firefox-based browsers: Floorp, Firefox, LibreWolf, Waterfox (if installed)
#   --claude-usage / --no-claude-usage   plan limits in the Claude Code usage widget (sets Claude Code's statusLine)
#   --speakers / --no-speakers   an EasyEffects sound preset for the Framework Laptop 13 Pro's speakers (only on that laptop)
#   --extras / --no-extras       the extras that need your password once: dictation's packages, letting it type and start
#                                a Framework fan, Kvantum for the glass Dolphin, Aurorae for the title bars, EasyEffects
#                                for the speaker preset, fastfetch for the terminal (only what's missing)
set -euo pipefail

yes=0 bar="" dock="" boards="" wall="" kitty="" ghostty="" term="" ff="" logo="" dsearch="" glow="" floorp="" chromium="" claude="" speakers="" extras="" look="" mode="" color="" menu="" bstyle="" city="" temps="" gap="" power="" inbar="" oldpanel="" own="" barat="" screen="" anims="" lyrics="" hear="" speed="" bright="" size="" oldwidgets="" dockapps="" clock="" day="" night="" nscreens=9 text="${FD_TEXT:-}"
usage() { sed -n '2,43s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }
# ---- the choices with more than two answers: what each can be ----
usual="clock,music,weather"      # the widgets --layout and --widgets add; without them, a new desktop starts empty
options() { case "$1" in
  look) echo "Dotware Phosphor Quiet Tide" ;; mode) echo "dark light sun times" ;; wall) echo "blackhole swirl dunes dive life rain stars waves houses riverwalk reef deepsea lake train still none" ;; ff) echo "dots minimal" ;; logo) echo "os framework tuxedo system76 thinkpad" ;;
  menu) echo "rail search index lists small kde" ;; bstyle) echo "card bare paper round" ;; temps) echo "c f both" ;; clock) echo "12 24" ;; oldpanel) echo "top bottom left right" ;; gap) echo "0 6 10 16" ;; power) echo "laptop pc auto" ;;
  color) echo "#f3531a #ff3b3b #ff4fa3 #a970ff #4c8dff #22d3ee #39d353 #39ff14 #ffd60a #f2f2f2 wallpaper" ;;
  barat) echo "top bottom" ;; screen) seq -s ' ' "$nscreens" ;; size) echo "smaller normal large larger" ;; speed) echo "50 100 150" ;; bright) echo "70 100 140" ;;
  own) echo "icons fonts pointer" ;; anims) echo "dissolve minimize maximize desktops" ;;
  boards) echo "clock music weather calendar notes system countdown phone" ;; inbar) echo "shortcuts meters music timer claude battery" ;; *) echo "y n" ;; esac; }
dmi() { cat "${FD_DMI:-/sys/class/dmi/id}/$1" 2>/dev/null || true; }
hex() { case "$1" in orange) echo "#f3531a" ;; red) echo "#ff3b3b" ;; pink) echo "#ff4fa3" ;; purple) echo "#a970ff" ;; blue) echo "#4c8dff" ;; cyan) echo "#22d3ee" ;;
  green) echo "#39d353" ;; lime) echo "#39ff14" ;; yellow) echo "#ffd60a" ;; white) echo "#f2f2f2" ;; *) printf '%s\n' "${1,,}" ;; esac; }
fits() {      # can choice $1 be $2?
  local x
  case "$1" in
    color) [[ "$2" =~ ^#[0-9a-f]{6}$ || "$2" = wallpaper ]] ;;
    city) [ "${#2}" -le 80 ] && [[ ! "$2" =~ [[:cntrl:]] ]] ;;
    speed) [[ "$2" =~ ^[0-9]{2,3}$ ]] && [ "$2" -ge 25 ] && [ "$2" -le 200 ] ;; bright) [[ "$2" =~ ^[0-9]{2,3}$ ]] && [ "$2" -ge 40 ] && [ "$2" -le 250 ] ;;
    day|night) [[ "$2" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]] ;;
    dockapps) [ "${#2}" -le 900 ] && [[ "$2" =~ ^[A-Za-z0-9._@+-]+(,[A-Za-z0-9._@+-]+)*$ ]] ;;
    boards|inbar|own|anims|oldpanel) [ "$2" != none ] || return 0; [ -n "$2" ] || return 1; for x in ${2//,/ }; do case " $(options "$1") " in *" $x "*) ;; *) return 1 ;; esac; done ;;
    *) case " $(options "$1") " in *" $2 "*) [ -n "$2" ] ;; *) return 1 ;; esac ;;
  esac
}
bad() { echo "$1 needs $2."; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) yes=1 ;;
    --text) text=y ;;
    --layout) bar=y dock=y boards="$usual" ;; --no-layout) bar=n dock=n boards=none ;;
    --bar) bar=y ;; --no-bar) bar=n ;; --dock) dock=y ;; --no-dock) dock=n ;; --widgets) boards="$usual" ;; --widgets=*) boards="${1#*=}"; fits boards "$boards" || bad --widgets "names like clock,weather (see --help)" ;; --no-widgets) boards=none ;;
    --in-bar=*) inbar="${1#*=}"; fits inbar "$inbar" || bad --in-bar "names like meters,music (see --help)" ;; --replace-panel) oldpanel="top,bottom,left,right" ;;
    --replace-panel=*) oldpanel="${1#*=}"; fits oldpanel "$oldpanel" || bad --replace-panel "names from: $(options oldpanel)" ;;
    --dock-apps=*) dockapps="${1#*=}"; fits dockapps "$dockapps" || bad --dock-apps "names like files,browser,org.kde.kate" ;;
    --bar-at) barat="${2:-}"; fits barat "$barat" || bad "$1" "$(options barat)"; shift ;;
    --screen) screen="${2:-}"; fits screen "$screen" || bad "$1" "the number of a screen, like 2"; shift ;;
    --clear-widgets) oldwidgets=y ;; --keep-widgets) oldwidgets=n ;;
    --keep=*) own="${1#*=}"; fits own "$own" || bad --keep "names from: $(options own)" ;;
    --size) size="${2:-}"; fits size "$size" || bad "$1" "$(options size)"; shift ;;
    --animations=*) anims="${1#*=}"; fits anims "$anims" || bad --animations "names from: $(options anims), or none" ;;
    --wallpaper-speed) speed="${2:-}"; fits speed "$speed" || bad "$1" "a number from 25 to 200"; shift ;;
    --wallpaper-brightness) bright="${2:-}"; fits bright "$bright" || bad "$1" "a number from 40 to 250"; shift ;;
    --lyrics) lyrics=y ;; --no-lyrics) lyrics=n ;; --wallpaper-music) hear=y ;; --no-wallpaper-music) hear=n ;;
    --ghostty) ghostty=y ;; --no-ghostty) ghostty=n ;;
    --terminal) term=y ;; --no-terminal) term=n ;;
    --fastfetch) ff="${2:-}"; case "$ff" in dots|minimal) shift ;; compact) ff=dots; shift ;; *) echo "--fastfetch needs dots or minimal."; exit 2 ;; esac ;;
    --logo) logo="${2:-}"; case "$logo" in os|framework|tuxedo|system76|thinkpad) shift ;; *) echo "--logo needs os (your system's own), framework, tuxedo, system76 or thinkpad."; exit 2 ;; esac ;;
    --kitty) kitty=y ;; --no-kitty) kitty=n ;;
    --desktop-search) dsearch=y ;; --no-desktop-search) dsearch=n ;;
    --glow) glow=y ;; --no-glow) glow=n ;;
    --floorp) floorp=y ;; --no-floorp) floorp=n ;;
    --chromium) chromium=y ;; --no-chromium) chromium=n ;;
    --claude-usage) claude=y ;; --no-claude-usage) claude=n ;;
    --speakers) speakers=y ;; --no-speakers) speakers=n ;;
    --extras) extras=y ;; --no-extras) extras=n ;;
    --wallpaper) wall="${2:-}"; case "$wall" in moving|dots) wall=blackhole ;; esac; [ "$wall" = jet ] || fits wall "$wall" || bad "$1" "$(options wall)"; shift ;;
    --look) look="${2:-}"; look="${look^}"; fits look "$look" || bad "$1" "$(options look)"; shift ;;
    --mode) mode="${2:-}"; case "$mode" in *-*) day="${mode%-*}" night="${mode#*-}" mode=times; fits day "$day" && fits night "$night" && [[ "$day" < "$night" ]] || bad "$1" "two times, like 07:00-19:00" ;; esac
      fits mode "$mode" || bad "$1" "dark, light, sun, or two times like 07:00-19:00"; shift ;;
    --accent) color="$(hex "${2:-}")"; fits color "$color" || bad "$1" "a colour like blue or #39ff14"; shift ;;
    --menu) menu="${2:-}"; fits menu "$menu" || bad "$1" "$(options menu)"; shift ;;
    --board-style) bstyle="${2:-}"; fits bstyle "$bstyle" || bad "$1" "$(options bstyle)"; shift ;;
    --city) city="${2:-}"; [ -n "$city" ] && fits city "$city" || bad "$1" "the name of a city"; shift ;;
    --temps) temps="${2:-}"; fits temps "$temps" || bad "$1" "$(options temps)"; shift ;;
    --clock) clock="${2:-}"; fits clock "$clock" || bad "$1" "$(options clock)"; shift ;;
    --gaps) gap="${2:-}"; case "$gap" in [0-9]|[123][0-9]|40) ;; *) bad "$1" "a number from 0 to 40" ;; esac; shift ;;
    --power) power="${2:-}"; fits power "$power" || bad "$1" "$(options power)"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 2 ;;
  esac
  shift
done

# ---- checks: nothing is changed before these pass ----
[ "$(id -u)" -ne 0 ] || { echo "Run this as yourself, not with sudo."; exit 1; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/common.sh"      # what this shares with uninstall.sh
v="${KDE_SESSION_VERSION:-}"
[ -n "$v" ] || v="$(plasma_version || true)"; v="${v%%.*}"
if [ -z "${FD_TEST:-}" ] && [ "$v" != 6 ]; then
  echo "This needs KDE Plasma 6${v:+, and this looks like Plasma $v}. Nothing was changed."; exit 1
fi
xcfg="${XDG_CONFIG_HOME:-$C}" xdat="${XDG_DATA_HOME:-$S}"
if [ "$(realpath -m "$xcfg")" != "$(realpath -m "$C")" ] || [ "$(realpath -m "$xdat")" != "$(realpath -m "$S")" ]; then
  echo "Your settings aren't in ~/.config and ~/.local/share (XDG_CONFIG_HOME or XDG_DATA_HOME says otherwise), and Dotware can't back them up from anywhere else yet. Nothing was changed."; exit 1
fi
for c in kwriteconfig6 plasma-apply-colorscheme awk; do
  command -v "$c" >/dev/null || { echo "Missing '$c', which comes with Plasma 6. Nothing was changed."; exit 1; }
done
command -v python3 >/dev/null || { echo "Missing 'python3', which Dot Settings, Dot Search and the accent colours need. Install it and run this again. Nothing was changed."; exit 1; }

# The window with the choices (installer/Install.qml): needs a desktop to open on and Qt's qml program. Not over SSH.
qml=""; [ "$yes" = 1 ] || [ -n "$text" ] || qml="$(qml_program)"
no_keyboard() {
  echo "There's no keyboard to answer questions with. Run it in a terminal, or add --yes."
  if [ ! -t 1 ] && command -v kdialog >/dev/null; then kdialog --title Dotware --error "The installer's window can't open here: it needs Qt's qml program (qt6-declarative, or qml-qt6 on Debian and Ubuntu). You can install Dotware from a terminal instead; the README says how." 2>/dev/null || true; fi
  exit 1
}
if [ "$yes" = 0 ] && [ -z "$qml" ] && [ ! -t 0 ] && [ -z "${FD_ANSWERS:-}" ]; then no_keyboard; fi

# ---- choices ----
cat <<'T'

  Dotware

  This changes your KDE colours, icons, pointer, fonts, splash screen, panel style, volume
  pop-up and a few Dolphin settings. Your current settings are saved first, and
  the uninstaller can put them back. Only the extras marked below need your password.

T
# what's there already isn't added again
has_bar=0 has_dock=0 has_boards="" was_city="" others=0 screens="" nold=0 edges="" shapes="" pins="" barscreen=""
foreign="var mine = [$(printf '"local.%s",' $WIDGETS)]; function theirs(d) { return d.widgets().filter(function(w) { return mine.indexOf(w.type) < 0 }) }"      # the desktop widgets that aren't ours
if [ -z "${FD_TEST:-}" ]; then
  there="$(plasma "$(cat "$here/installer/panels.js" "$here/installer/pins.js"); $foreign"' var o = "FDN"; function has(cs, t) { return cs.some(function(c) { return c.widgets("local." + t).length > 0 }) }
    if (has(panels(), "dotdesktops")) o += " bar"; if (has(panels(), "dotlauncher")) o += " dock";
    [["dotkeys", "shortcuts"], ["dotsysmon", "meters"], ["dotplaying", "music"], ["dottimer", "timer"], ["claudeusage", "claude"], ["dotbatterypercent", "battery"]].forEach(function(b) { if (has(panels(), b[0])) o += " b-" + b[1] });
    if (panels().some(function(p) { return !p.widgets("local.dotdesktops").length && !p.widgets("local.dotlauncher").length })) o += " others";
    [["dotboard", "clock"], ["dotmedia", "music"], ["dotweather", "weather"], ["dotcalendar", "calendar"], ["dotnotes", "notes"], ["dotsystem", "system"], ["dotcountdown", "countdown"], ["dotphone", "phone"]]
      .forEach(function(b) { if (has(desktops(), b[0])) o += " w-" + b[1] });
    var old = 0; desktops().forEach(function(d) { old += theirs(d).length }); o += " old:" + old; for (var i = 0; i < screenCount; i++) { var g = screenGeometry(i); o += " scr:" + g.x + "," + g.y }
    panels().forEach(function(p) { var bar = p.widgets("local.dotdesktops").length, dock = p.widgets("local.dotlauncher").length;
      if (bar && p.location == "bottom") o += " barbottom"; if (bar) o += " barscreen:" + (p.screen + 1); if (dock) o += " dockat:" + p.location; if (bar || dock || p.screen < 0) return;
      o += " pan:" + shape(p); p.widgets().forEach(function(w) { if (/icontasks|taskmanager/.test(w.type)) { w.currentConfigGroup = ["General"]; o += " pins:" + pinned(w).join(",") } }) });
    var city = ""; panels().concat(desktops()).forEach(function(c) { ["local.dotclock", "local.dotweather"].forEach(function(t) { c.widgets(t).forEach(function(w) {
      w.currentConfigGroup = ["General"]; city = city || String(w.readConfig("city") || "").replace(/[|\n]/g, " ") }) }) }); print(o + " |" + city + "|")' || true)"
  case "$there" in *FDN*"|"*"|"*) was_city="${there#*|}"; was_city="${was_city%%|*}"; there="${there%%|*}" ;; *) there="" ;; esac
  case "$there" in *" others"*) others=1 ;; esac
  nold="$(sed -n 's/.* old:\([0-9]*\).*/\1/p' <<< "$there")"; nold="${nold:-0}"; shapes="$(grep -o 'pan:[^ ]*' <<< "$there" | sed 's/pan://' | paste -sd';' - || true)"
  pins="$(grep -o 'pins:[^ ]*' <<< "$there" | sed 's/pins://; /^$/d' | paste -sd, - || true)"; barscreen="$(sed -n 's/.* barscreen:\([0-9]*\).*/\1/p' <<< "$there")"
  edges="$(tr ';' '\n' <<< "$shapes" | cut -d/ -f1,2 | paste -sd, -)"      # like 1/bottom,2/left
  # what each screen is called: "Laptop", or the socket it's plugged into
  screens="$(python3 -I - "$(grep -o 'scr:[0-9,-]*' <<< "$there" | sed 's/scr://' | tr '\n' ' ' || true)" "$(kscreen-doctor -j 2>/dev/null || true)" <<'P'
import json, re, sys
names = {}
try:
    for o in json.loads(sys.argv[2])["outputs"]:
        if o.get("enabled"): names["%d,%d" % (o["pos"]["x"], o["pos"]["y"])] = "Laptop" if o.get("type") == 7 else re.sub(r"[^\w.-]", "", o["name"])[:16]
except (ValueError, KeyError, TypeError): pass
print("|".join(names.get(g) or "Screen %d" % (i + 1) for i, g in enumerate(sys.argv[1].split())))
P
)" || screens=""
  has_boards="$(grep -o 'w-[a-z]*' <<< "$there" | sed 's/w-//' | paste -sd, - || true)"
  case "$there" in *" bar "*) has_bar=1; [ "$bar" != y ] || echo "The bar is already there, so it won't be added again."; bar=n ;; esac
  case "$there" in *" dock "*) has_dock=1; [ "$dock" != y ] || echo "The dock is already there, so it won't be added again."; dock=n ;; esac
  if [ -n "$has_boards" ]; then [ "${boards:-none}" = none ] || echo "The desktop widgets are already there, so they won't be added again."; boards=none; fi
fi
nscreens="$(tr '|' '\n' <<< "${screens:-1}" | wc -l)"
if [ -n "$screen" ] && [ "$screen" -gt "$nscreens" ]; then echo "There's no screen $screen, so the first one is used."; screen=1; fi
[ -n "$screen" ] || screen="${barscreen:-1}"
[ "$screen" != 0 ] || screen=1
# What's set now, for an update, so it keeps what you had: only what you change is set. A new install starts from the defaults.
now=""; [ ! -d "$state/original" ] || now="$("$HOME/.local/bin/framework-dots-settings" get 2>/dev/null || true)"
cur() { sed -n "s/^$1=//p" <<< "$now" | head -1; }
was_clock=auto was_day=07:00 was_night=19:00 was_mode=dark was_color="#f3531a" was_wall=none was_menu=rail was_bstyle=card was_temps=f was_gap=0 was_power=none was_size=normal was_speed=100 was_bright=100 was_lyrics=y was_hear=y was_anims="dissolve,minimize,maximize,desktops"
if [ -n "$now" ]; then
  case "$(cur fastfetch)" in dots|minimal) [ -n "$ff" ] || ff="$(cur fastfetch)" ;; esac
  case "$(cur fastfetch)" in none|"") ;; *) [ -n "$logo" ] || logo="$(cur fastfetch.logo)" ;; esac
  was_mode="$(cur mode)"; case "$(cur mode.auto)" in sun) was_mode=sun ;; off|none|"") ;; *) was_mode="times" was_day="$(cur mode.auto)"; was_night="${was_day#*-}" was_day="${was_day%-*}" ;; esac
  was_color="$(cur accent)"; was_color="${was_color,,}"; [ "$(cur accent.wallpaper)" != on ] || was_color=wallpaper
  case "$(cur wallpaper)" in dots) was_wall="$(cur wp.Pattern)" ;; video|web|scene) was_wall="$(cur wallpaper)" ;; picture) was_wall=still ;; esac
  was_menu="$(cur w.dotmenu.layout)"; [ "$(cur appmenu)" != kde ] || was_menu=kde
  was_bstyle="$(cur boards)"; was_temps="$(cur temps)" was_clock="$(cur clock)"; was_power="$(cur power)"; [ "$(cur power.auto)" != on ] || was_power=auto
  [ "$(cur gaps)" != on ] || was_gap="$(cur gap)"
  was_size="$(cur size)" was_speed="$(cur wp.Speed)" was_bright="$(cur wp.Brightness)"
  [ "$(cur wp.Lyrics)" != off ] || was_lyrics=n; [ "$(cur wp.HearMusic)" != off ] || was_hear=n
  was_anims="$(for x in $(options anims); do [ "$(cur "fx.$x")" != on ] || echo "$x"; done | paste -sd, -)"; was_anims="${was_anims:-none}"
  was_size="${was_size:-normal}" was_speed="${was_speed:-100}" was_bright="${was_bright:-100}"
  was_mode="${was_mode:-dark}" was_color="${was_color:-#f3531a}" was_menu="${was_menu:-rail}"      # an older version doesn't say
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
# Claude Code: only if it's here and has no status line of its own yet
claude_ok=0
if [ -d "$HOME/.claude" ] && claude_line check; then claude_ok=1; fi
# the terminal programs there are looks for, and which of them are here
programs="fastfetch fish btop cava bat delta lazygit fzf eza micro nvim"
here_now="$(for x in $programs; do if command -v "$x" >/dev/null || { [ "$x" = bat ] && command -v batcat >/dev/null; }; then echo "$x"; fi; done | paste -sd' ' -)"
# the apps in the menu, for the new dock
apps=""; [ "$has_dock$dock" != 0n ] && [ "$has_dock" = 0 ] && apps="$(python3 -I "$here/installer/apps.py" ${pins//,/ } 2>/dev/null || true)"
missing="$(bash "$here/system-extras.sh" --check 2>/dev/null || true)"; missing=" $missing "; missing="${missing/ speech / }"; missing="${missing# }"; missing="${missing% }"      # (building takes minutes: that one is in Dot Settings)
nixos=""; if [ -e "${FD_NIXOS:-/etc/NIXOS}" ]; then nixos="$missing" missing="" extras=n; fi      # Dot Settings writes a file for your configuration instead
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
# (Taken out by hand since, or Chrome's own title bar turned back on? Then that's how you want it.)
any() { local f; while read -r f; do ! grep -qsE "$2" "$f$3" || return 0; done < "$1"; return 1; }
matches floorp || floorp="${floorp:-y}"      # (switched off in Dot Settings: still kept up to date, as is kitty's below)
kc="$C/kitty/kitty.conf"; matches kitty || kc="$state/match/ours/.config/kitty/kitty.conf"
[ -n "$floorp" ] || [ ! -s "$state/floorp" ] || ! any "$state/floorp" 'Graphite / orange dot theme' /chrome/userChrome.css || floorp=y
[ -n "$chromium" ] || [ ! -s "$state/chromium" ] || ! any "$state/chromium" '"custom_chrome_frame": ?false' "" || chromium=y
if [ "$yes" = 1 ]; then    # no questions: the theme only, plus what the options ask for. An update keeps the terminal looks you have up to date too (below).
  [ -n "$bar" ] || bar=n; [ -n "$dock" ] || dock=n; [ -n "$boards" ] || boards=none; [ -n "$now$term" ] || term=n; [ -n "$ghostty" ] || ghostty="$term"; [ -n "$wall" ] || wall="$was_wall"; [ -n "$power" ] || power="$was_power"; [ -n "$now$kitty" ] || kitty=n
  [ -n "$floorp" ] || floorp=n; [ -n "$chromium" ] || chromium=n; [ -n "$claude" ] || claude=n; [ -n "$speakers" ] || speakers=n
fi
# An update from the page or the window suggests what you have and nothing else; what's new or was left out is there to tick
if [ -n "$now" ]; then
  had() { if "$@" >/dev/null 2>&1; then echo y; else echo n; fi; }
  [ -n "$term" ] || term="$(had grep -v '  \.config/ghostty/' "$state/terminal.sha256")"
  [ -n "$ghostty" ] || ghostty="$(had grep -sF framework-dots.ghostty "$C/ghostty/config.ghostty" "$C/ghostty/config")"
  [ -n "$kitty" ] || kitty="$(plain() { sed 's/#[0-9a-fA-F]\{6\}//g' "$1" 2>/dev/null; }; had [ -n "$(plain "$kc")" -a "$(plain "$state/kitty.conf.ours")" = "$(plain "$kc")" ])"      # (an accent colour changes only its colours)
  [ -n "$floorp" ] || floorp=n; [ -n "$chromium" ] || chromium=n; [ -n "$claude" ] || claude=n; [ -n "$extras" ] || extras=n
  [ -n "$speakers" ] || speakers="$(had [ -s "$state/speakers" ])"
  [ -n "$dsearch" ] || dsearch="$(had [ -e "$state/desktop-search" ])"
fi
[ -n "$oldpanel" ] || oldpanel=none
# the new dock starts with what's pinned to your taskbar, if you've made it your own; otherwise with these three
if [ -z "$dockapps" ]; then dockapps="files,browser,systemsettings"; if [ "$yes" = 0 ] && grep -qvxE 'files|browser|systemsettings|org\.kde\.discover' <<< "$(tr ',' '\n' <<< "${pins:-files}")"; then dockapps="$(tr ',' '\n' <<< "$pins" | awk '!seen[$0]++' | head -12 | paste -sd, -)"; fi; fi
[ -n "$day" ] || day="$was_day"; [ -n "$night" ] || night="$was_night"
case "$(locale t_fmt 2>/dev/null)" in *%[rIlp]*) kdeclock=12 ;; *) kdeclock=24 ;; esac
case "$was_clock" in 12|24) ;; *) was_clock=$kdeclock ;; esac; [ -n "$clock" ] || clock="$was_clock"
# a new install starts with an empty desktop, unless you'd rather keep the widgets you have. An update, or one without questions, leaves them.
if [ -z "$oldwidgets" ]; then oldwidgets=n; if [ -z "$now" ] && [ "$yes" = 0 ]; then oldwidgets=y; fi; fi
[ "$nold" != 0 ] || oldwidgets=n
[ -n "$own" ] || own=none; [ -n "$barat" ] || barat=top; [ -n "$size" ] || size="$was_size"; [ -n "$anims" ] || anims="$was_anims"; [ -n "$lyrics" ] || lyrics="$was_lyrics"
[ -n "$inbar" ] || { inbar="shortcuts,meters,music,timer,claude,battery"; [ -d "$HOME/.claude" ] || [ -d "$HOME/.codex" ] || inbar="${inbar/claude,/}"; }
# added once before and gone now means you took it off, so an update doesn't suggest it again
add=y; [ ! -s "$state/panels" ] || add=n
[ -n "$bar" ] || bar=$add; [ -n "$dock" ] || dock=$add; [ -n "$boards" ] || boards=none
[ -z "$has_boards" ] || boards=none
[ -n "$term" ] || term=y
[ -n "$ghostty" ] || ghostty=y; command -v ghostty >/dev/null || ghostty=n
[ -n "$ff" ] || ff=dots
[ -n "$logo" ] || logo=os
# a new install: the black hole, your part of the world's degrees, and on a laptop whichever mode fits the charger
if [ -z "$now" ] || [ "$was_temps" = none ]; then [ -n "$temps" ] || { temps=c; [ "$(locale measurement 2>/dev/null | head -1)" != 2 ] || temps=f; }; fi
if [ -z "$now" ]; then
  [ -n "$wall" ] || wall=blackhole
  [ -n "$power" ] || { power=pc; ! ls -d /sys/class/power_supply/BAT* >/dev/null 2>&1 || power=auto; }
fi
[ -n "$wall" ] || wall="$was_wall"; [ -n "$mode" ] || mode="$was_mode"; [ -n "$menu" ] || menu="$was_menu"; [ -n "$bstyle" ] || bstyle="$was_bstyle"
[ -n "$temps" ] || temps="$was_temps"; [ -n "$power" ] || power="$was_power"; [ -n "$city" ] || city="$was_city"
# a look sets these, unless an option says otherwise
v() { sed -n "s/^ \"$1\": \"\(.*\)\",\{0,1\}$/\1/p" "$here/looks/$look.json"; }
use_look() {
  if [ "$1" = all ] || [ -z "$speed" ]; then speed="$(v wp.Speed)"; fi; if [ "$1" = all ] || [ -z "$bright" ]; then bright="$(v wp.Brightness)"; fi
  if [ "$1" = all ] || [ -z "$hear" ]; then hear=y; if [ "$(v wp.HearMusic)" = off ]; then hear=n; fi; fi
  if [ "$1" = all ] || [ -z "$color" ]; then color="$(v accent)"; fi; if [ "$1" = all ] || [ "$wall" = "$was_wall" ] || [ -z "$now" ]; then wall="$(v wp.Pattern)"; fi; if [ "$(v glow)" = off ]; then glow=n; fi; }
if [ -n "$look" ]; then use_look some; elif [ -z "$now" ] && [ -z "$color" ] && [ "$wall" = blackhole ]; then look=Dotware; else look=none; fi
[ -n "$color" ] || color="$was_color"; [ -n "$speed" ] || speed="$was_speed"; [ -n "$bright" ] || bright="$was_bright"; [ -n "$hear" ] || hear="$was_hear"
[ -n "$dsearch" ] || dsearch=n
if [ -z "$glow" ]; then glow=n; [ "$(kreadconfig6 --file kwinrc --group Plugins --key framework_dots_glowEnabled 2>/dev/null)" != true ] || glow=y; fi   # an update keeps what you had
if [ -z "$gap" ]; then gap="$was_gap"; if [ "$glow" = y ] && [ -z "$now" ]; then gap=10; fi; fi      # so the glow has room
if [ -z "$kitty" ]; then kitty=n; if command -v kitty >/dev/null && [ ! -e "$C/kitty/kitty.conf" ]; then kitty=y; fi; fi
[ -n "$floorp" ] || floorp=y; [ -n "$fprofiles" ] || floorp=n
[ -n "$chromium" ] || chromium=y; [ -n "$cprofiles" ] || chromium=n
[ -n "$claude" ] || claude=y; [ "$claude_ok" = 1 ] || claude=n
[ -n "$speakers" ] || speakers=y; [ "$fwpro" = 1 ] || speakers=n
x_dictation=n x_typing=n x_fan=n x_glass=n x_titlebars=n x_charge=n x_speakers=n x_touchpad=n x_fastfetch=n x_mp4=n x_qml=n x_beat=n
for x in $missing; do if [ "$extras" != n ]; then eval "x_$x=y"; else eval "x_$x=n"; fi; done
[ "$extras" = y ] || ! command -v dnf >/dev/null || x_beat=n      # Fedora has it only with a lot of developer files
# without EasyEffects, the speaker preset moves to the password list (it installs EasyEffects first)
if [ "$speakers" = y ] && [ -z "$ee" ]; then speakers=n; [ "$extras" = n ] || x_speakers=y; fi
if [ "$yes" = 1 ] && [ "$extras" != y ]; then x_dictation=n x_typing=n x_fan=n x_glass=n x_titlebars=n x_charge=n x_speakers=n x_touchpad=n x_fastfetch=n x_mp4=n x_qml=n x_beat=n; fi

# The new bar can't go where a panel you're keeping is: it takes the other edge, or stays off if both are taken. Says so in $moved.
barwant="$barat" moved=""
held() { local e; for e in $(options oldpanel); do ! at "$e" || echo "$e"; done; }      # the edges your panels are on, on this screen
at() { case ",$edges," in *",$screen/$1,"*) return 0 ;; esac; return 1; }
taken() { at "$1" || return 1; case ",$oldpanel," in *",$1,"*) return 1 ;; esac; }
settle_bar() {
  local other=bottom x asked="$oldpanel"; [ "$barwant" = top ] || other=top
  oldpanel="$(for x in $(held); do case ",$oldpanel," in *",$x,"*) echo "$x" ;; esac; done | paste -sd, -)"; oldpanel="${oldpanel:-none}"
  moved=""; barat="$barwant"
  if [ "$asked" != none ] && [ "$oldpanel" = none ]; then echo "Note: there's no panel of yours to take off there$([ "$nscreens" = 1 ] || echo ", on the screen the new parts go on")."; fi
  if [ "$bar" = y ] && taken "$barwant"; then
    if ! taken "$other"; then barat="$other"; moved="Your old panel is at the $barwant of the screen, so the new bar goes at the $other. To have it at the $barwant, take off the old panel"
    else bar=n; moved="You have panels at the top and the bottom of the screen already, so the new bar is left out. To have it, take off one of them"; fi
  fi
  if [ "$has_bar$bar" = 0n ] && [ "$oldpanel" != none ] && [ "$oldpanel" = "$(held | paste -sd, -)" ]; then
    oldpanel=none; moved="${moved:+$moved. }Without the bar you'd have no clock or tray left, so your old panels stay"; fi
}

# ---- keyboard shortcuts ----
# Each key Dotware uses, what for, and what has it now if that's something else (it keeps it: none is ever taken over). "dock": only with the dock.
shorts=""
if [ -z "${FD_TEST:-}" ]; then
  short() {      # KEYCODE KEYS WHAT-FOR WHOSE-IT-MAY-BE [PART]
    local h app what
    h="$(ga actionList '(ai)' 4 "$1" 0 0 0 | sed -n 's/^as [0-9]* "\([^"]*\)" "\([^"]*\)" "\([^"]*\)" "\([^"]*\)".*/\1|\2|\3|\4/p' || true)"
    if [ -z "$h" ] || [[ "$h" =~ ^($4)\| ]]; then h=""; else what="${h##*|}"; h="${h%|*}"; app="${h##*|}"; if [ "$app" = "$what" ]; then h="$app"; else h="$app: $what"; fi; fi
    printf '%s\t%s\t%s\t%s\n' "$2" "$3" "${5:-}" "$h"
  }
  terminal=""; for t in com.mitchellh.ghostty kitty org.kde.konsole; do for d in "$S/applications" /usr/share/applications /usr/local/share/applications; do [ -z "$terminal" ] && [ -f "$d/$t.desktop" ] && terminal="$t.desktop"; done; done
  shorts="$(
    short 16777250 Super "Opens the app menu" 'plasmashell\|activate application launcher'
    short 134217760 Alt+Space "Dot Search" "org.kde.krunner.desktop\|_launch$([ ! -e "$state/alt-space" ] || echo '|plasmashell\|activate widget [0-9]*')" dock
    [ -z "$terminal" ] || short 268435540 Super+T "Opens a terminal" "kwin\|Edit Tiles|$terminal\|_launch"
    short 301989972 Super+Shift+T "Edits KDE's window tiles" 'kwin\|Edit Tiles'
    short 268435528 Super+H "Dictation" 'framework-dots-dictate\|dictate'
    short 285212690 Super+arrows "Puts the window on one half" 'kwin\|Window Quick Tile Left'
    short 150994945 Alt+Tab "Switches windows" 'kwin\|Walk Through Windows'
  )"
fi

# icons on the desktop: the boards go under them
d="$(xdg-user-dir DESKTOP 2>/dev/null || true)"; [ -n "$d" ] && [ "$d" != "$HOME" ] || d="$HOME/Desktop"
deskicons=n; [ -z "$(ls "$d" 2>/dev/null | head -1)" ] || deskicons=y

# ---- a look at the computer first ----
# what could get in the way: "ok", "warn" or "stop" (it can't be installed like this), what it is, and what that means
free="${FD_FREE:-$(df -Pk "$HOME" 2>/dev/null | awk 'NR == 2 { print int($4 / 1024) }')}"
pv="$(plasma_version || true)"
online() { [ -z "${FD_OFFLINE:-}" ] && { [ -n "${FD_COMMIT:-}" ] || curl -fsS --max-time 4 -o /dev/null https://github.com 2>/dev/null; }; }
check() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }
checks="$(
  case "$pv" in 6.[0-4]|6.[0-4].*) check warn "Plasma $pv is an older one" "Dotware is made on Plasma 6.8. It should work, but windows can't switch between light and dark by themselves before 6.5." ;; *) check ok "Plasma ${pv:-6}" "" ;; esac
  [ "${XDG_SESSION_TYPE:-}" != x11 ] || check warn "You're using X11" "Dotware is only tested on Wayland, so some window effects may not work. You can pick Wayland on the login screen."
  if [ "${free:-1000}" -lt 100 ]; then check stop "Only $free MB free" "Dotware needs about 100 MB in your home folder. Make some room, then start this again."; else check ok "Enough space" ""; fi
  if online; then check ok Online ""; else check warn "You're offline" "The weather, song lyrics and most extras need the internet. The rest works without it."; fi
)"
stop="$(sed -n 's/^stop\t\(.*\)\t\(.*\)/\1. \2/p' <<< "$checks")"
# what's new since the version that's here: the titles of the changes on GitHub, newest first ("same" if there are none)
news=""
if [ "$yes" = 0 ] && [ -d "$state/original" ] && [ -z "${FD_OFFLINE:-}" ]; then
  a="$(cat "$state/commit" 2>/dev/null || true)" b="${FD_COMMIT:-$(git -C "$here" rev-parse HEAD 2>/dev/null || true)}"
  if [[ "$a $b" =~ ^[0-9a-f]{40}\ [0-9a-f]{40}$ ]]; then
    if [ "$a" = "$b" ]; then news=same
    else news="$(curl -fsSL --max-time 8 "https://api.github.com/repos/BocchiTheRockEnjoyer/dotware/compare/$a...$b" 2>/dev/null | python3 -I -c 'import json, sys
d = json.load(sys.stdin); t = [" ".join(c["commit"]["message"].split("\n")[0].split()) for c in d["commits"] if len(c["parents"]) < 2][::-1]
t = ["".join(x for x in l if x.isprintable())[:120] for l in t if l]; more = d["total_commits"] - len(t[:7])
print("\n".join(t[:7] + (["And %d more" % more] if more > 0 else [])))' 2>/dev/null || true)"; fi
  fi
fi

# Every choice this computer has. line, section and note print them for the terminal; for the window, line writes them to a file.
n=0; keys=()
choices() {
    n=0; keys=()
    section "STYLE"
    line look "Ready-made look (sets the accent colour, wallpaper and glow)" "$look"
    line mode "Windows: dark, light, by the sun (light by day), or light between two times" "$mode"
    if [ "$mode" = times ] || [ -n "$gdir" ]; then line day "  Light from" "$day"; line night "  Dark from" "$night"; fi
    line color "Accent colour" "$color"
    line wall "Wallpaper (all but still move; none keeps yours)" "$wall"
    if [ "$wall" != none ] && [ "$wall" != still ] || [ -n "$gdir" ]; then
      line speed "  How fast it moves, in percent" "$speed"; line bright "  How bright it is, in percent" "$bright"
      line lyrics "  Song lyrics on it" "$lyrics"; line hear "  Moves to your music" "$hear"; fi
    if [ -z "$now" ]; then line own "Leave as you have them (icons, fonts, pointer)" "$own"; fi
    line size "Size of everything on screen" "$size"
    section DESKTOP
    if [ "$has_bar" = 1 ]; then note "Top bar: already there"; else line bar "Top bar" "$bar"; if [ "$bar" = y ] || [ -n "$gdir" ]; then line barat "  Where it goes" "$barat"; line inbar "  In it, besides the menu, workspaces and clock" "$inbar"; fi; fi
    if [ "$has_bar$bar" != 0n ] || [ -n "$gdir" ]; then line menu "App menu in the bar" "$menu"; fi
    if [ "$has_dock" = 1 ]; then note "Dock: already there"; else line dock "Dock, with the app launcher" "$dock"; if [ "$dock" = y ] || [ -n "$gdir" ]; then line dockapps "  Apps in it" "$dockapps"; fi; fi
    x="$(held | paste -sd' ' -)"
    if [ -n "$gdir" ]; then [ "$others" = 0 ] || line oldpanel "" "$oldpanel"
    elif [[ "$x" = *" "* ]]; then line oldpanel "Take off panels you have now (${x// /, }; uninstalling puts them back)" "$oldpanel"
    elif [ -n "$x" ] && [ "$has_bar$bar" != 0n ]; then line oldpanel "Take off the panel you have now (uninstalling puts it back)" "$([ "$oldpanel" = none ] && echo n || echo y)"; fi
    if [ "$nscreens" -gt 1 ] && { [ "$has_bar$has_dock" != 11 ] || [ -z "$has_boards" ]; }; then line screen "Screen for the new parts ($(tr '|' '\n' <<< "$screens" | cat -n | awk '{ printf "%s%s is %s", (NR > 1 ? ", " : ""), $1, $2 }'))" "$screen"; fi
    line dsearch "Dot Search opens when you type on the desktop (instead of KRunner)" "$dsearch"
    line glow "Window glow: dots that follow the window you're using (about half a watt)" "$glow"
    line gap "Space around tiled windows, in pixels" "$gap"
    line anims "Window animations" "$anims"
    line power "Animations: laptop (easy on the battery), pc (smoothest) or auto" "$power"
    section WIDGETS
    [ "$nold" = 0 ] || line oldwidgets "Take off the desktop widgets you have now (uninstalling puts them back)" "$oldwidgets"
    if [ -n "$has_boards" ]; then note "Desktop widgets: already there"; else line boards "Desktop widgets" "$boards"; fi
    if [ "$boards" != none ] || [ -n "$has_boards$gdir" ]; then line bstyle "Widget style" "$bstyle"; fi
    line city "City for the weather (sent to open-meteo.com)" "$city"
    line temps "Degrees" "$temps"
    line clock "Clock, in hours" "$clock"
    section TERMINAL
    line term "Terminal looks: fastfetch, fish, btop and 8 more (yours are never replaced)" "$term"
    note "Here now: ${here_now:-none of them}"
    if [ "$term" = y ] || [ -n "$gdir" ]; then line ff "  Fastfetch design" "$ff"; line logo "  Fastfetch logo" "$logo"; fi
    ! command -v ghostty >/dev/null || line ghostty "Ghostty colours (one line added to your config)" "$ghostty"
    ! command -v kitty >/dev/null || line kitty "kitty colours (replaces kitty.conf)" "$kitty"
    if [ -n "$fprofiles" ] || [ -n "$cprofiles" ] || [ "$claude_ok" = 1 ] || { [ "$fwpro" = 1 ] && [ -n "$ee" ]; }; then section APPS; fi
    [ -z "$fprofiles" ] || line floorp "Browser theme and dotted window buttons: $browsers" "$floorp"
    [ -z "$cprofiles" ] || line chromium "Dotted title bar in $cbrowsers (instead of their own)" "$chromium"
    [ "$claude_ok" = 0 ] || line claude "Claude Code widget: show plan limits too (sets its status line)" "$claude"
    if [ "$fwpro" = 1 ] && [ -n "$ee" ]; then line speakers "Framework 13 Pro speakers: an EasyEffects preset with clearer voices" "$speakers"; fi
    if [ -n "$missing" ] || { [ "$fwpro" = 1 ] && [ -z "$ee" ]; }; then
      section "NEEDS YOUR PASSWORD ONCE"
      if [ "$fwpro" = 1 ] && [ -z "$ee" ]; then line x_speakers "Framework 13 Pro speakers: install EasyEffects, and a preset with clearer voices" "$x_speakers"; fi
      for x in $missing; do
        case $x in
          dictation) line x_dictation "Dictation (Super+H): install whisper-cpp, ydotool and wl-clipboard" "$x_dictation" ;;
          typing) line x_typing "Let dictation type the words (a udev rule for /dev/uinput)" "$x_typing" ;;
          fan) line x_fan "Let dictation start this Framework laptop's fan (a udev rule)" "$x_fan" ;;
          glass) line x_glass "Glass Dolphin: install Kvantum" "$x_glass" ;;
          titlebars) line x_titlebars "Dotted title bars: install KDE's Aurorae engine" "$x_titlebars" ;;
          charge) line x_charge "Battery charge limit: stop charging at 80% from the battery pop-up (a udev rule)" "$x_charge" ;;
          fastfetch) if [ "$term" = y ] || [ -n "$gdir" ]; then line x_fastfetch "fastfetch: install it, to show your computer's details in the terminal" "$x_fastfetch"; fi ;;
          beat) line x_beat "Moves to your music: install Qt WebSockets, which the wallpaper and glow hear it through" "$x_beat" ;;
          qml) line x_qml "Dot Settings: install Qt's qml program, which opens its window" "$x_qml" ;;
          mp4) line x_mp4 "MP4 videos as wallpapers: the decoder your distro leaves out" "$x_mp4" ;;
          touchpad) line x_touchpad "Haptic touchpad: set its click force and haptic strength in Dot Settings (a udev rule)" "$x_touchpad" ;;
        esac
      done
    fi
}

# ---- the window ----
finish() {      # however this ends, the window hears about it; then wait until it's closed, as its files are here
  local code=$?
  [ -z "${apps_off:-}" ] || match_back
  trap - EXIT; [ -n "$gdir" ] || exit "$code"
  if [ "$code" = 0 ]; then step "done" ""; else step failed ""; fi
  while kill -0 "$gpid" 2>/dev/null; do
    case "$(head -n 1 "$gdir/answer" 2>/dev/null)" in
      tour*|close*) break ;;
      undo*)      # changed your mind: the uninstaller, in the same window
        : > "$gdir/answer"
        if [ ! -f "$state/uninstall.sh" ]; then echo "Nothing had been changed yet."; step "done" ""
        elif FD_STEPS="$gdir/step" bash "$state/uninstall.sh" --yes --rules; then step "done" ""; else step failed ""; fi ;;
    esac
    sleep 0.3
  done
  wait "$gpid" 2>/dev/null || true
  if grep -qs '^tour' "$gdir/answer"; then setsid "$HOME/.local/bin/framework-dots-settings" tour >/dev/null 2>&1 < /dev/null &
  elif [ "$code" = 0 ] && [ -n "${newsdue:-}" ] && [ -d "$state/original" ]; then news_open; fi      # (not after "undo")
  window_gone; exit "$code"
}
window() {      # shows the choices and reads the answer into them; fails if the window can't open
  local kv k v ok
  gdir="$(mktemp -d)"
  line() { printf '%s\t%s\t%s\n' "$1" "$3" "$2" >> "$gdir/choices"; keys+=("$1"); }
  section() { :; }; note() { :; }
  choices
  # your system's logo, for the picture: its lines end in \037
  printf 'info.%s\t%s\n' icons "$deskicons" osname "$(. /etc/os-release 2>/dev/null; echo "${NAME:-Linux}")" oslogo "$(fastfetch -c none -s none --logo-type builtin --pipe 2>/dev/null | head -40 | tr '\n\t' '\037 ' || true)" browsers "$browsers" chromium "$cbrowsers" bar "$has_bar" dock "$has_dock" boards "$has_boards" autosun "$(ls -d /usr/lib/qt6/plugins/kf6/kded/lookandfeelautoswitcher.so /usr/lib64/qt6/plugins/kf6/kded/lookandfeelautoswitcher.so /usr/lib/*-linux-gnu/qt6/plugins/kf6/kded/lookandfeelautoswitcher.so 2>/dev/null | wc -l)" inbar "$(grep -o 'b-[a-z]*' <<< "$there" | sed 's/b-//' | paste -sd, - || true)" others "$others" oldwidgets "$nold" screens "$screens" panels "$shapes" barbottom "$(grep -c ' barbottom' <<< "$there" || true)" dockat "$(grep -o 'dockat:[a-z]*' <<< "$there" | head -1 | cut -d: -f2 || true)" programs "$here_now" fresh "$([ -d "$state/original" ] && echo n || echo y)" >> "$gdir/choices"
  { sed 's/^/app\t/' <<< "$apps"; sed 's/^/key\t/' <<< "$shorts"; } | grep -P '^\w+\t.' >> "$gdir/choices" || true
  { sed 's/^/check\t/' <<< "$checks"; [ -z "$news" ] || sed 's/^/news\t/' <<< "$news"; } >> "$gdir/choices"
  window_open "$qml" || return 1
  echo "  The choices are in the window that just opened. To have them here instead, press Ctrl+C and run this again with --text."
  trap 'kill "$gpid" 2>/dev/null || true; window_gone' EXIT
  . "$here/installer/city.sh"
  while [ ! -s "$gdir/answer" ]; do kill -0 "$gpid" 2>/dev/null || break; city_answer "$gdir"; sleep 0.2; done
  read -r -a ok < "$gdir/answer" 2>/dev/null || true
  if [ "${ok[0]:-quit}" != go ] || [ -n "$stop" ]; then echo "Nothing was changed."; exit 0; fi
  for kv in "${ok[@]:1}"; do      # only the choices that were offered, and only values they can have
    k="${kv%%=*}" v="${kv#*=}"
    case " ${keys[*]} " in *" $k "*) ;; *) continue ;; esac
    case "$k" in city) v="$(printf '%b' "${v//%/\\x}")" ;; esac      # the window writes it as in a web address
    if ! fits "$k" "$v"; then continue; fi
    printf -v "$k" '%s' "$v"
  done
  trap '' HUP                         # closing the terminal now doesn't stop it halfway
  : > "$gdir/log"; exec > >(tee -a "$gdir/log") 2>&1
  trap finish EXIT
}

if [ -n "$stop" ] && [ -z "$qml" ]; then echo "$stop Nothing was changed."; exit 1; fi
if [ -n "$qml" ] && ! window; then
  qml=""; [ -t 0 ] || no_keyboard
fi
# In the terminal: one page with every choice as a numbered line. Type numbers to change them, Enter on its own to install
if [ "$yes" = 0 ] && [ -z "$qml" ]; then
  line() {  # key, label, value ("y"/"n", or a word for the ones that switch between several)
    n=$((n + 1)); keys+=("$1")
    case "$3" in y) printf '  %3d  [x]  %s\n' "$n" "$2" ;; n) printf '  %3d  [ ]  %s\n' "$n" "$2" ;; *) printf '  %3d       %s: %s\n' "$n" "$2" "$3" ;; esac
  }
  section() { echo; echo "  $1"; }
  note() { echo "            $1"; }
  if [ -n "$stop" ]; then echo "$stop Nothing was changed."; exit 1; fi
  sed -n 's/^warn\t\(.*\)\t\(.*\)/  Note: \1. \2/p' <<< "$checks"
  awk -F'\t' '$4 != "" { printf "  Note: %s is used by \"%s\", which keeps it. (Dotware: %s)\n", $1, $4, $2 }' <<< "$shorts"
  case "$news" in "") ;; same) echo "  You have the newest version already. Installing it again repairs Dotware's own files." ;; *) echo; echo "  WHAT'S NEW"; sed 's/^/    - /' <<< "$news"; echo ;; esac
  while :; do
    echo "  The theme itself: always"
    settle_bar; choices; [ -z "$moved" ] || { echo; echo "  Note: $moved."; }
    echo
    printf '  Type numbers to change them (like 3 5), or q to quit. [Enter to install] '
    read -r a || { echo; echo "No answer, so nothing more was done."; exit 1; }
    case "$a" in q|Q) echo "Nothing was changed."; exit 0 ;; "") break ;; esac
    for i in $a; do
      case "$i" in ''|*[!0-9]*) echo "  \"$i\" isn't one of the numbers."; continue ;; esac
      [ "$i" -ge 1 ] && [ "$i" -le "$n" ] || { echo "  There's no $i."; continue; }
      k="${keys[$((i - 1))]}"
      x="$k"; if [ "$k" = oldpanel ] && [ "$(held | wc -l)" = 1 ]; then x=one; fi
      case "$x" in
        one) if [ "$oldpanel" = none ]; then oldpanel="$(held)"; else oldpanel=none; fi ;;
        city|boards|inbar|own|anims|oldpanel|dockapps|day|night)      # these are typed
          if [ "$k" = city ]; then printf '  City: '; elif [ "$k" = day ] || [ "$k" = night ]; then printf '  What time, like 07:30? '
          elif [ "$k" = dockapps ]; then cut -f1 <<< "$apps" | paste -sd' ' - | fold -s -w 76 | sed 's/^/    /'; printf '  Which of these, in order? '
          elif [ "$k" = oldpanel ]; then printf '  Which ones? %s, or none: ' "$(held | paste -sd, - | sed 's/,/, /g')"; else printf '  Which ones? %s, or none: ' "$(options "$k" | sed 's/ /, /g')"; fi
          read -r v || v=""; if [ "$k" != city ]; then v="$(echo ${v//,/ } | tr ' ' ',')"; fi
          if fits "$k" "$v"; then printf -v "$k" '%s' "$v"; else echo "  That wasn't one of them."; fi
          if [ "$k" = oldpanel ] && [ "$oldpanel" != none ] && [ "$has_bar" = 0 ] && at top && at bottom && ! { taken top && taken bottom; }; then bar=y; fi ;;
        *) v="$(options "$k") $(options "$k")"      # the next one, and round again
          case " $v " in *" ${!k} "*) v="${v#*"${!k}" }" ;; esac; printf -v "$k" '%s' "${v%% *}"
          case "$k" in look) use_look all ;; color|wall|speed|bright|hear) look=none ;; glow) if [ "$glow" = y ] && [ "$gap" = 0 ]; then gap=10; fi ;; barat) barwant="$barat" ;; esac ;;
      esac
    done
    echo
  done
fi
[ -z "$qml" ] || barwant="$barat"
settle_bar; [ -z "$moved" ] || echo "Note: $moved$([ "$yes" = 0 ] || echo " (--replace-panel)")."
[[ "$day" < "$night" ]] || { day=07:00 night=19:00; [ "$mode" != times ] || echo "Light has to come before dark in the day, so it's light from 07:00 to 19:00."; }
# only apps that are here
if [ "$dock" = y ] && [ "$dockapps" != none ] && [ -n "$apps" ]; then
  x="$(tr ',' '\n' <<< "$dockapps" | grep -vxF -f <(cut -f1 <<< "$apps") | paste -sd, - | sed 's/,/, /g' || true)"
  dockapps="$(tr ',' '\n' <<< "$dockapps" | grep -xF -f <(cut -f1 <<< "$apps") | paste -sd, - || true)"; dockapps="${dockapps:-none}"
  [ -z "$x" ] || echo "Not on this computer, so not in the dock: $x."
fi
[ "$term" = y ] || x_fastfetch=n
# Dot Search on the desktop needs the dock's launcher
[ "$dock" = y ] || [ "$has_dock" = 1 ] || dsearch=n

# ---- the extras that need a password: before the files, so the checks below find what they installed ----
xtra=""; for x in dictation typing fan glass titlebars charge speakers touchpad fastfetch mp4 qml beat; do v="x_$x"; [ "${!v}" != y ] || xtra="$xtra $x"; done
if [ -n "$xtra" ]; then
  echo "Setting up the extras you picked ($(echo $xtra | sed 's/ /, /g')). This asks for your password once."
  step 4 "Setting up the extras: enter your password when KDE asks"
  # from the window, KDE asks for the password; in the terminal, sudo does
  if [ -n "$gdir" ] && command -v pkexec >/dev/null; then read -r -a sudo_cmd <<< "${FD_PKEXEC:-pkexec}"; else read -r -a sudo_cmd <<< "${FD_SUDO:-sudo}"; fi
  mkdir -p "$state"; xlog="$(mktemp)"
  if "${sudo_cmd[@]}" "$(command -v bash)" "$here/system-extras.sh" --user "$(id -un)" $xtra 2>&1 | tee "$xlog"; then
    # packages it installed, so the uninstaller can mention them (it leaves them: other apps may use them)
    sed -n 's/^FDX installed //p' "$xlog" | tr ' ' '\n' | grep . >> "$state/extras-installed" || true
    # Fedora Atomic: they're there after a restart, and Dot Settings switches on what they unlock when it's next opened
    if grep -qx 'FDX restart' "$xlog"; then mkdir -p "$state/extras"; printf -- '-\n%s\n' "${xtra# }" > "$state/extras/waiting"; fi
  else echo "The extras weren't set up (no password, or something failed). Dot Settings → Updates can do it later."; fi
  rm -f "$xlog"
  if [ "$x_speakers" = y ]; then ee="$(ee_dir)"; if [ -n "$ee" ]; then speakers=y; else echo "EasyEffects isn't there, so the speaker preset was skipped."; fi; fi
fi

# ---- save the original settings (only the first time, so a reinstall can't replace them) ----
trap 'echo; echo "Something failed, so the install stopped partway. To go back, run:  bash $state/uninstall.sh"' ERR
step 12 "Saving your current settings"
conf="kdeglobals kwinrc breezerc dolphinrc ksplashrc plasmarc kcminputrc kitty/kitty.conf plasmashellrc plasma-org.kde.plasma.desktop-appletsrc kdedefaults"
save() { local f; for f in $conf; do if [ -e "$C/$f" ]; then mkdir -p "$1/$(dirname "$f")"; cp -aL "$C/$f" "$1/$f" 2>/dev/null || cp -a "$C/$f" "$1/$f"; fi; done; }      # -L: what a link leads to, as our changes go through it
bak="$S/framework-dots-backup-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$bak" "$state"; save "$bak"
cp "$here/uninstall.sh" "$here/common.sh" "$here/installer/pins.js" "$state/"
# and its window: the installer's own, with the pictures it needs. The fonts and the wallpaper it shows are the installed ones.
rm -rf "$state/installer"; mkdir -p "$state/installer/pictures" "$state/wallpapers"
cp "$here"/installer/{Install.qml,place.js,tint.frag.qsb,dots.frag.qsb} "$here/icons/hicolor/dotware.svg" "$state/installer/"; cp "$here"/installer/pictures/{w-*,bar,bar24,dock,dock-left}.png "$here"/installer/pictures/{pat-*,bare-still}.jpg "$state/installer/pictures/"
ln -sfn "$S/fonts" "$state/fonts"; ln -sfn "$S/plasma/wallpapers" "$state/wallpapers/plugin"
[ -z "$nixos" ] || echo "Skipping the extras for now ($(echo $nixos | sed 's/ /, /g')): on NixOS they go in your configuration. Dot Settings → Updates → Extras writes the file."
# for Dot Settings: the password extras, and what the glass Dolphin needs once Kvantum is there
cp "$here/system-extras.sh" "$state/system-extras.sh"; mkdir -p "$state/extras"; cp "$here/kvantum/dolphin" "$here/kvantum/plasma-dolphin-kvantum.conf" "$state/extras/"
fresh=""
# what's new is told once, after an update; a first install gets the tour instead. (news-3: how 3.0 noted that it was told)
newsdue=""; [ ! -d "$state/original" ] || newsdue=y
from3=""; if [ -e "$state/news-3" ] || [ -e "$state/news-seen" ]; then from3=y; fi      # (it was 3.0 or newer: going back further would leave parts behind)
if [ ! -d "$state/original" ]; then
  fresh=y
  : > "$state/news-3"
  # Installed earlier with the old installer? Then its oldest backup has the real originals.
  old=""; if [ -d "$S/icons/nothing-dots" ]; then old="$(find "$S" -maxdepth 1 -type d -name 'framework-dots-backup-*' ! -path "$bak" | sort | head -1)"; fi
  rm -rf "$state/original.new"; mkdir -p "$state/original.new"; cp -a "${old:-$bak}/." "$state/original.new/"
  # Fonts that were already here are not ours to remove
  if [ -z "$old" ] && [ -d "$S/fonts/space-mono" ]; then touch "$state/keep-space-mono"; fi
  mv "$state/original.new" "$state/original"
fi

# What you switched off in Dot Settings, or said to leave alone, stays that way when you update
off() { [ -e "$state/off.$1" ]; }
for x in ${own//,/ }; do [ "$x" = none ] || touch "$state/off.$x"; done
if [ -z "$fresh" ] && [ "$own" = none ]; then      # picked ours yourself since? Then they're looked after again
  case "$(now kdeglobals Icons Theme || true)" in nothing-dots*) rm -f "$state/off.icons" ;; esac
  [ "$(now kcminputrc Mouse cursorTheme || true)" != framework-dots ] || rm -f "$state/off.pointer"
fi

# Which settings are ours to change. $state/set lists each one written so far, with its value. On an update, one that still has a
# value of ours gets the new one; anything else is what you chose since, and stays. Versions before this list set all of them.
before=""; [ -n "$fresh" ] || [ -e "$state/set" ] || { [ ! -e "$state/commit" ] && [ ! -e "$state/tray-network" ] && [ ! -e "$state/taskbar-2" ]; } || before=y
kept=""
ours() {      # FILE GROUP KEY VALUE [OTHER VALUES OF OURS]
  local cur was x
  [ -z "$fresh" ] || return 0
  if was="$(awk -v k="$1|$2|$3|" 'index($0, k) == 1 { print substr($0, length(k) + 1); r = 1; exit } END { exit !r }' "$state/set" 2>/dev/null)"; then :
  elif [ -z "$before" ]; then return 0; else was="$4"; fi
  if cur="$(now "$1" "$2" "$3")"; then for x in "${@:4}" "$was"; do [ "$cur" != "$x" ] || return 0; done; fi
  return 1
}
wrote() { { grep -vsF "$1|$2|$3|" "$state/set" || true; echo "$1|$2|$3|$4"; } > "$state/set.new"; mv "$state/set.new" "$state/set"; }
mine() {      # writes a setting if it's still ours; if not, notes what you kept
  local cur x name
  case "$1 $3" in *[fF]ont*|*" fixed") ! off fonts || return 1 ;; esac
  if ours "$@"; then
    cur="$(now "$1" "$2" "$3" || true)"; wrote "$1" "$2" "$3" "$4"
    # (the light mode's value is as good as the dark one's, and one that's right already isn't written again)
    if [ -z "$fresh" ]; then for x in "${@:4}"; do [ "$cur" != "$x" ] || return 0; done; fi
    kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"
  else
    wrote "$1" "$2" "$3" "$4"
    case "$1 $3" in *[fF]ont*|*" fixed") name=fonts ;; "kdeglobals Theme") name=icons ;; *cursorTheme) name=pointer ;; *ColorScheme) name=colours ;; *LookAndFeel*) name="Global Theme" ;; plasmarc*) name="panel style" ;;
      ksplashrc*) name="splash screen" ;; dolphinrc*) name="Dolphin's settings" ;; *LayoutName) name="Alt+Tab" ;; "kwinrc theme") name="title bars" ;; kwinrc*) name="window animations" ;; *) name="window style" ;; esac
    case ", $kept," in *", $name,"*) ;; *) kept="${kept:+$kept, }$name" ;; esac
    return 1
  fi
}

# Installed before the pointer was added? Then keep a note of the one in use now.
if [ ! -e "$state/original/kcminputrc" ] && [ -e "$C/kcminputrc" ] && ! grep -qs '^cursorTheme=framework-dots$' "$C/kcminputrc"; then cp -a "$C/kcminputrc" "$state/original/kcminputrc"; fi

# Apps switched off in Dot Settings are switched on while their files are brought up to date, then off again however this ends
apps_off="$(ls "$state/match.off" 2>/dev/null || true)"
match_apps() { local a; for a in $apps_off; do "$HOME/.local/bin/framework-dots-settings" set "match.$a" "$1" >/dev/null || echo "Couldn't switch $a $1: see Dot Settings → Colours."; done; }
match_back() { match_apps off; apps_off=""; }
[ -n "$gdir" ] || trap match_back EXIT
match_apps on

# A changed accent colour goes back to orange while files are compared and copied, and is put back after
accent="$HOME/.local/bin/framework-dots-accent"
if { [ -e "$C/framework-dots/accent" ] || [ -e "$C/framework-dots/logo" ]; } && [ -x "$accent" ]; then "$accent" reset --files-only --keep-choice --quiet || true; fi

# ---- files ----
echo "Copying files ..."
step 20 "Copying files"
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
# Light mode makes the windows light and leaves the desktop dark: its Plasma theme is the dark one with its own dark colours
cp -a "$here"/theme/breeze-rounded-dock/{dialogs,solid,translucent,widgets,plasmarc} "$S/plasma/desktoptheme/breeze-rounded-dock-light/"
cp "$here/colors/FrameworkGraphite.colors" "$S/plasma/desktoptheme/breeze-rounded-dock-light/colors"
for x in "" light.; do put "$here/splash/framework.dots.${x}desktop" "$S/plasma/look-and-feel"
  # your own icons and pointer stay when it switches between light and dark, too
  f="$S/plasma/look-and-feel/framework.dots.${x}desktop/contents/defaults"
  ! off icons || sed -i '/^\[kdeglobals\]\[Icons\]$/,/^$/d' "$f"; ! off pointer || sed -i '/^\[kcminputrc\]\[Mouse\]$/,/^$/d' "$f"
done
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
for f in $TOOLS; do put "$here/bin/$f" "$HOME/.local/bin"; done
rm -f "$HOME/.local/bin/framework-dots-symbols" "${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/symbols.json"   # Dot Search emoji, since taken out
# some of the steps below are Dot Settings' own, so they're done the same way there
settings() { XDG_DATA_HOME="$S" XDG_CONFIG_HOME="$C" "$HOME/.local/bin/framework-dots-settings" "$@" || true; }
# Glass Dolphin: our Kvantum style, used by Dolphin only (needs the kvantum package; other apps keep their look)
put "$here/kvantum/FrameworkDots" "$C/Kvantum"; put "$here/kvantum/FrameworkDotsLight" "$C/Kvantum"
kvp=""; if qt_plugin styles/libkvantum.so; then kvp=1; fi
# (not if you've taken its part out since)
[ -z "$kvp" ] || { [ -z "$fresh" ] && [ -e "$state/kvantum" ] && [ ! -e "$HOME/.local/bin/dolphin" ]; } || settings glass

rm -f "$S/applications/framework-dots-accent.desktop"     # the accent colour is in Dot Settings now
# Dot Settings (the window that framework-dots-settings opens), and the fastfetch designs it can switch between
put "$here/applications/framework-dots-settings.desktop" "$S/applications"; put "$here/applications/framework.dots.qml.desktop" "$S/applications"; put "$here/settings" "$state"; put "$here/looks" "$state"
mkdir -p "$state/fastfetch-styles" "$state/fastfetch-logos"; cp "$here"/terminal/fastfetch/styles/*.jsonc "$state/fastfetch-styles/"; cp "$here"/fastfetch-logos/* "$state/fastfetch-logos/"
rm -f "$state/fastfetch-styles/compact.jsonc" "$state/fastfetch-styles/os/compact.jsonc" "$state"/fastfetch-logos/*-small.txt   # the Compact design, since taken out
# The title is the maker and the model. Some makers put their own name in the model already, and Lenovo keeps the model somewhere else.
case "$(dmi sys_vendor)" in
  LENOVO*) sed -i 's/{vendor}\\u001b\[0;1m {name}/{version}/' "$state/fastfetch-styles/dots.jsonc" ;;
  ?*) case "$(dmi product_name)" in "$(dmi sys_vendor)"*) sed -i 's/{vendor}\\u001b\[0;1m {name}/{name}/' "$state/fastfetch-styles/dots.jsonc" ;; esac ;;
esac
# the same designs with your system's own logo, which fastfetch brings
mkdir -p "$state/fastfetch-styles/os"
sed -E 's/"logo": \{ "type": "file", "source": "[^"]*", "color": \{[^}]*\}, /"logo": { "type": "builtin", /; /^ *\/\/ In kitty/d; s/ In kitty, .*//' "$state/fastfetch-styles/dots.jsonc" > "$state/fastfetch-styles/os/dots.jsonc"
units_off=""      # background parts you've switched off yourself
for u in mode.path mode.service wallaccent.path dictate.service beat.socket doctor.timer; do u="framework-dots-$u"
  if [ -z "$fresh" ] && [ -e "$C/systemd/user/$u" ] && [ "$(systemctl --user is-enabled "$u" 2>/dev/null)" = disabled ]; then units_off="$units_off $u "; fi; done
# (one that stopped partway had put them there without switching them on: what it found still counts)
if [ -e "$state/units-off" ]; then units_off="$(cat "$state/units-off")"; else echo "$units_off" > "$state/units-off"; fi
unit() { case "$units_off" in *" $1 "*) return 1 ;; esac; }
mkdir -p "$C/systemd/user"; cp "$here"/systemd/* "$C/systemd/user/"
if [ "$kitty" = y ]; then mkdir -p "$C/kitty"
  # picked on a later run: the one you have by now is the one to give back
  if [ -z "$fresh" ] && [ -f "$C/kitty/kitty.conf" ] && [ ! -e "$state/kitty.conf.ours" ] && [ "$(sha256sum < "$C/kitty/kitty.conf" | cut -d" " -f1)" != "$OLD_KITTY" ]; then mkdir -p "$state/original/kitty"; rm -f "$state/original/kitty/kitty.conf"; cp -L "$C/kitty/kitty.conf" "$state/original/kitty/kitty.conf"; fi
  rm -f "$C/kitty/kitty.conf"; cp "$here/kitty/kitty.conf" "$C/kitty/kitty.conf"; cp "$here/kitty/kitty.conf" "$state/kitty.conf.ours"
  # kitty switches between these by itself
  for f in "$here"/kitty/*-theme.auto.conf; do
    t="$C/kitty/$(basename "$f")"; if [ ! -e "$t" ] || cmp -s "$t" "$state/$(basename "$f")"; then cp "$f" "$t"; cp "$f" "$state/"; else echo "Kept your own: $t"; fi
  done
fi
# Terminal looks: only where nothing exists yet, or where it's an unedited copy from an earlier run
if [ "$term" = y ] || [ "$ghostty" = y ]; then
  skipped=""; new="$state/terminal.new"; : > "$new"
  while IFS= read -r f; do
    case "$f" in bin/*) t=".local/$f" ;; konsole/*) t=".local/share/$f" ;; *) t=".config/$f" ;; esac
    # Settings for a terminal you don't have would only be clutter. What you didn't pick this time stays as it is.
    case "$f" in alacritty/*) command -v alacritty >/dev/null || continue ;; ghostty/*) command -v ghostty >/dev/null || continue ;; esac
    case "$f" in ghostty/*) pick="$ghostty" ;; *) pick="$term" ;; esac
    if [ "$pick" != y ]; then grep -sF "  $t" "$state/terminal.sha256" >> "$new" || true; continue; fi
    # deleted since it was put there: that's how you want it
    if [ -z "$fresh" ] && [ ! -e "$HOME/$t" ] && grep -qsF "  $t" "$state/terminal.sha256"; then grep -F "  $t" "$state/terminal.sha256" >> "$new"; continue; fi
    src="$here/terminal/$f"
    case "$f" in fastfetch/config.jsonc) src="$state/fastfetch-styles/$([ "$logo" != os ] || [ "$ff" = minimal ] || echo os/)${ff:-dots}.jsonc" ;; fastfetch/framework-dots*) src="$state/fastfetch-logos/${logo/#os/framework}${f#fastfetch/framework-dots}" ;; esac
    own=""        # (an update in light mode used to lose track of Konsole's profile)
    [ "$f" != "konsole/Framework Dots.profile" ] || [ "$(put_sum "$HOME/$t")" != "$(put_sum "$src")" ] || own=1
    if [ -e "$HOME/$t" ] && [ -z "$own" ] && ! cmp -s "$src" "$HOME/$t"; then
      h="$(put_sum "$HOME/$t")"
      if ! grep -qsF "$h  $t" "$state/terminal.sha256"; then skipped="$skipped ~/$t"; continue; fi
    fi
    # A second Neovim config would clash with the first
    if [ "$f" = nvim/init.lua ] && [ -e "$C/nvim/init.vim" ]; then skipped="$skipped ~/.config/nvim/init.vim"; continue; fi
    if [ ! -e "$HOME/$t" ] || [ -n "$own" ] || grep -qsF "  $t" "$state/terminal.sha256"; then
      mkdir -p "$(dirname "$HOME/$t")"; cp "$src" "$HOME/$t"; (cd "$HOME" && sha256sum "$t") >> "$new"
    fi
  done < <(cd "$here/terminal" && { find . -type f ! -path '*/__pycache__/*' | sed 's#^\./##'; printf 'fastfetch/framework-dots%s\n' .png -light.png .txt; } | sort)
  # Compact's own files go if unedited; its small logo stays while a config of your own still shows it
  for s in .config/fastfetch/styles/compact.jsonc .config/fastfetch/framework-dots-small.txt; do
    grep -qsF "  $s" "$state/terminal.sha256" || continue
    if grep -qsF "${s##*/}" "$HOME/.config/fastfetch/config.jsonc"; then grep -F "  $s" "$state/terminal.sha256" >> "$new"
    elif grep -qsF "$(put_sum "$HOME/$s")  $s" "$state/terminal.sha256"; then rm -f "$HOME/$s"; fi
  done
  mv "$new" "$state/terminal.sha256"
  [ -z "$skipped" ] || echo "Kept your own:$skipped"
fi
if [ "$term" = y ]; then
  if command -v bat >/dev/null; then bat cache --build >/dev/null 2>&1 || true; fi
  # Only a pointer to our colours is added to your git settings
  # shellcheck disable=SC2088  # git expands the ~ itself
  if [ ! -e "$state/delta" ] && command -v delta >/dev/null && command -v git >/dev/null && ! grep -qx '~/.config/delta/framework-dots.gitconfig' <<< "$(git config --global --get-all include.path 2>/dev/null)"; then
    # shellcheck disable=SC2088  # git expands the ~ itself
    git config --global --add include.path '~/.config/delta/framework-dots.gitconfig' && touch "$state/delta" || true
  fi
  # Alacritty: one import line in your own alacritty.toml points to our colours, which follow light/dark mode
  if command -v alacritty >/dev/null; then
    a="$C/alacritty/alacritty.toml"; line='import = ["~/.config/alacritty/framework-dots.toml"]'
    cp "$here/terminal/alacritty/framework-dots-dark.toml" "$C/alacritty/framework-dots.toml" 2>/dev/null || { mkdir -p "$C/alacritty"; cp "$here/terminal/alacritty/framework-dots-dark.toml" "$C/alacritty/framework-dots.toml"; }
    if [ -e "$state/alacritty" ]; then :      # added before; if it's gone, you took it out
    elif [ ! -e "$a" ]; then printf '[general]\n%s\n' "$line" > "$a"; echo "created" > "$state/alacritty"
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
  # Konsole: our profile becomes the default only if you haven't picked one
  if [ ! -e "$state/konsole-default" ] && command -v konsole >/dev/null && [ -z "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" ]; then
    kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile 'Framework Dots.profile'; touch "$state/konsole-default"
  fi
fi
# Ghostty: one include line at the end of your own config points to our settings and colours
if [ "$ghostty" = y ]; then
  g="$C/ghostty/config.ghostty"; [ -e "$g" ] || [ ! -e "$C/ghostty/config" ] || g="$C/ghostty/config"
  line='config-file = ?framework-dots.ghostty'
  if [ ! -e "$g" ]; then mkdir -p "$C/ghostty"; printf '%s\n' "$line" > "$g"; echo "created $g" > "$state/ghostty"
  elif ! grep -qF 'framework-dots.ghostty' "$g"; then
    cp "$g" "$state/ghostty.before"; printf '\n# Framework Dots (the uninstaller takes these two lines out)\n%s\n' "$line" >> "$g"; echo "added $g" > "$state/ghostty"
  fi
fi
for x in $ANIMATIONS focusdim; do put "$here/effects/framework_dots_$x" "$S/kwin/effects"; done
for x in glow gaps swipe; do put "$here/kwin-scripts/framework_dots_$x" "$S/kwin/scripts"; done
put "$here/tabbox/framework_dots" "$S/kwin/tabbox"
mkdir -p "$S/org.kde.syntax-highlighting/themes"; cp "$here"/kate/*.theme "$S/org.kde.syntax-highlighting/themes/"
# Title bars: need KDE's Aurorae engine, which some systems don't install
for x in "" -light; do put "$here/aurorae/framework-dots$x" "$S/aurorae/themes"; done
deco=y; if ! qt_plugin '*/org.kde.kwin.aurorae.so'; then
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
elif [ -e /etc/NIXOS ]; then echo "Skipping the dotted volume pop-up: NixOS always uses KDE's own."
else
  echo "Skipping the dotted volume pop-up: this system's Plasma has nowhere to put it (older than 6.4, or unusual)."
fi
# A web page or scene wallpaper with sound isn't a music player: without this it shows up as the song playing, and has your media keys
mkdir -p "$C/systemd/user/plasma-plasmashell.service.d"
printf '[Service]\nEnvironment=QTWEBENGINE_CHROMIUM_FLAGS=--disable-features=HardwareMediaKeyHandling\n' > "$C/systemd/user/plasma-plasmashell.service.d/dot-web.conf"
# Safe mode: a look each time Plasma stops, to notice when it keeps crashing. (The "-": whatever happens there never holds Plasma up)
printf '[Service]\nExecStopPost=-%%h/.local/bin/framework-dots-safe stopped\n' > "$C/systemd/user/plasma-plasmashell.service.d/dot-safe.conf"
fc-cache -f "$S/fonts" 2>/dev/null || true

# Firefox-based browsers: the theme's two files in each profile's chrome folder, and the setting that lets the browser
# read them (user.js)
if [ "$floorp" = y ] && [ -n "$fprofiles" ]; then
  rm -f "$state/floorp.sums"
  { while read -r d; do
    mkdir -p "$d/chrome"
    for f in userChrome.css userContent.css; do
      if [ -e "$d/chrome/$f" ] && ! grep -qs 'Graphite / orange dot theme' "$d/chrome/$f"; then   # your own: kept for the uninstaller
        b="$state/floorp-before/$(basename "$d")"; mkdir -p "$b"; [ -e "$b/$f" ] || cp -a "$d/chrome/$f" "$b/$f"
      fi
      # your own edits to ours stay; from before those were noted, a copy of the file goes in this run's backup
      if [ -z "$fresh" ] && grep -qs 'Graphite / orange dot theme' "$d/chrome/$f" && ! cmp -s "$here/floorp/$f" "$d/chrome/$f"; then
        if [ ! -e "$state/floorp.sha256" ]; then mkdir -p "$bak/browser-theme"; cp "$d/chrome/$f" "$bak/browser-theme/"
        elif ! grep -qsF "$(sha256sum < "$d/chrome/$f" | cut -d' ' -f1)  $d/chrome/$f" "$state/floorp.sha256"; then echo "Kept your own: $d/chrome/$f" >&2; grep -F "  $d/chrome/$f" "$state/floorp.sha256" >> "$state/floorp.sums" || true; continue; fi
      fi
      cp "$here/floorp/$f" "$d/chrome/$f"; sha256sum "$d/chrome/$f" >> "$state/floorp.sums"
    done
    if ! grep -qs '"toolkit.legacyUserProfileCustomizations.stylesheets", true' "$d/user.js"; then
      printf '// Dotware: lets Floorp read the theme in chrome/ (the uninstaller takes these two lines out)\nuser_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);\n' >> "$d/user.js"
    fi
    echo "$d"
  done <<< "$fprofiles"; cat "$state/floorp" 2>/dev/null || true; } | sort -u > "$state/floorp.new"
  mv "$state/floorp.new" "$state/floorp"; [ ! -e "$state/floorp.sums" ] || mv "$state/floorp.sums" "$state/floorp.sha256"
  echo "Added the browser theme to $browsers (restart the browser to see it)."
fi
# Chromium-based browsers: their "Use system title bar and borders" setting, so KWin draws the dotted title bar
if [ "$chromium" = y ] && [ -n "$cprofiles" ]; then
  r="$(printf '%s\n' "$cprofiles" | { mapfile -t a; chromium_frame on "${a[@]}"; })"
  { printf '%s\n' "$r" | sed -n 's/^done\t//p'; cat "$state/chromium" 2>/dev/null || true; } | sort -u | sed '/^$/d' > "$state/chromium.new"; mv "$state/chromium.new" "$state/chromium"
  if grep -q '^open' <<< "$r"; then echo "$cbrowsers: one is open, so it keeps its own title bar. Close it and run this again, or turn on Settings > Appearance > Use system title bar and borders."
  else echo "Added the dotted title bar to $cbrowsers."; fi
fi
# Claude Code: its status line records the plan limits for the usage widget (only if it had none)
if [ "$claude" = y ]; then
  if claude_line on; then touch "$state/claude-statusline"; echo "Claude Code now records your plan limits for the usage widget."
  else echo "Couldn't change Claude Code's settings, so the widget shows tokens only."; fi
fi

# Framework 13 Pro speakers: the preset, loaded for the speakers unless they already have a preset of their own
if [ "$speakers" = y ] && [ -n "$ee" ]; then
  pname="Dotware FW13 Pro Speakers"; mkdir -p "$ee/output" "$ee/autoload/output" "$state"
  # EasyEffects watches its folder and can crash on a half-written file, so write under another name and rename
  last="$state/speakers.json"; [ -e "$last" ] || last="$here/audio/$pname.json"
  if [ -z "$fresh" ] && [ -e "$ee/output/$pname.json" ] && ! cmp -s "$last" "$ee/output/$pname.json"; then echo "Kept your own changes to the speaker preset."
  else cp "$here/audio/$pname.json" "$ee/output/.fd-preset.tmp" && mv -f "$ee/output/.fd-preset.tmp" "$ee/output/$pname.json"; cp "$here/audio/$pname.json" "$state/speakers.json"; fi
  rec="preset $ee/output/$pname.json"
  # EasyEffects names an autoload file after the sound card and port, like "alsa_output...analog-stereo:Speakers.json"
  if grep -qs '^autoload ' "$state/speakers"; then al=before; else al="$(command -v pactl >/dev/null && pactl -f json list sinks 2>/dev/null | EE="$ee" PN="$pname" python3 -I -c '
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
        print(f); sys.exit()' || true)"; fi
  case "$al" in
    before) ;;      # set up by an earlier run; if you've changed that since, it stays changed
    kept) echo "Added the speaker preset \"$pname\". Your speakers already load a preset of their own, so pick it in EasyEffects → Presets to try it." ;;
    "") echo "Added the speaker preset \"$pname\". Pick it in EasyEffects → Presets." ;;
    *) rec="$rec
autoload $al"; echo "Added the speaker preset \"$pname\", and the speakers now load it (EasyEffects → Presets switches it)." ;;
  esac
  # EasyEffects has to run in the background for the preset to play: start it with the desktop, unless something does already
  if ! grep -qs '^autostart ' "$state/speakers" && [ -z "$(grep -ls -i 'easyeffects' "$C"/autostart/*.desktop 2>/dev/null | head -1)" ]; then
    x="easyeffects"; case "$ee" in */.var/app/*) x="flatpak run com.github.wwmm.easyeffects" ;; esac
    mkdir -p "$C/autostart"
    printf '[Desktop Entry]\nType=Application\nName=Easy Effects\nExec=%s --service-mode --hide-window\nIcon=com.github.wwmm.easyeffects\nX-KDE-autostart-phase=2\nX-Dotware=speakers\n' "$x" > "$C/autostart/easyeffects-service.desktop"
    rec="$rec
autostart $C/autostart/easyeffects-service.desktop"
  fi
  { cat "$state/speakers" 2>/dev/null || true; echo "$rec"; } | sort -u > "$state/speakers.new"; mv "$state/speakers.new" "$state/speakers"
  if [ -z "${FD_TEST:-}" ] && [ "$al" != kept ] && [ "$al" != before ] && [ -n "$al" ]; then
    if pgrep -u "$(id -u)" -x '\.?easyeffects(-wr[a-z]*)?' >/dev/null; then easyeffects -l "$pname" >/dev/null 2>&1 || true
    else case "$ee" in */.var/app/*) setsid flatpak run com.github.wwmm.easyeffects --service-mode --hide-window >/dev/null 2>&1 & ;; *) setsid easyeffects --service-mode --hide-window >/dev/null 2>&1 & ;; esac; fi
  fi
fi

if [ "$term" = y ]; then if [ "$logo" = framework ]; then rm -f "$C/framework-dots/logo"; else mkdir -p "$C/framework-dots"; echo "$logo" > "$C/framework-dots/logo"; fi; fi
if [ -e "$C/framework-dots/accent" ] || [ -e "$C/framework-dots/logo" ]; then "$accent" reapply --files-only --quiet || echo "Couldn't put your accent colour back. Run: framework-dots-accent reapply"; fi

# ---- settings (the list is in common.sh) ----
echo "Changing settings ..."
step 45 "Changing settings"
k() { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }
each_setting mine || true
case "$kept" in *"splash screen"*) ;; *) k ksplashrc KSplash Engine KSplashQML ;; esac
off alttab || mine kwinrc TabBox LayoutName framework_dots || true
for x in $ANIMATIONS; do
  off fx.$x && continue
  # (one an older version didn't have yet isn't there at all)
  if [ -n "$before" ] && ! now kwinrc Plugins framework_dots_${x}Enabled >/dev/null; then k kwinrc Plugins framework_dots_${x}Enabled true; fi
  mine kwinrc Plugins framework_dots_${x}Enabled true || continue
  for y in $(kde_fx $x); do if [ -n "$before" ] && ! now kwinrc Plugins ${y}Enabled >/dev/null; then k kwinrc Plugins ${y}Enabled false; fi; mine kwinrc Plugins ${y}Enabled false || true; done
done
# focus dimming: idle until the Focus Timer runs a round (and only if Dot Settings has it on)
mine kwinrc Plugins framework_dots_focusdimEnabled true || true
# the window glow, and gaps for windows tiled with Super+arrows
if [ "$glow" = y ]; then k kwinrc Plugins framework_dots_glowEnabled true; else k kwinrc Plugins framework_dots_glowEnabled false; fi
if [ "$gap" != 0 ]; then k kwinrc Plugins framework_dots_gapsEnabled true; k kwinrc Script-framework_dots_gaps Gap "$gap"; else k kwinrc Plugins framework_dots_gapsEnabled false; fi
# GTK 4 apps that draw their own title bar (libadwaita ones) get the same dotted buttons; KDE only does this for GTK 3
mkdir -p "$C/gtk-4.0"; cp -R "$here/gtk4/." "$C/gtk-4.0/"
g=org.kde.kdecoration2; ! off titlebars || deco=n
# with the engine only just installed, there was nothing of ours to change before
if [ "$deco" = y ] && [ -n "$before" ] && [ "$x_titlebars" = y ]; then k kwinrc $g theme __aurorae__svg__framework-dots; fi
if [ "$deco" = y ] && mine kwinrc $g theme __aurorae__svg__framework-dots __aurorae__svg__framework-dots-light; then
  k kwinrc $g library org.kde.kwin.aurorae; k kwinrc $g BorderSize Tiny; k kwinrc $g BorderSizeAuto false; settings gtk4-buttons on
else settings gtk4-buttons off; fi
if [ -n "${FD_TEST:-}" ]; then k kdeglobals General ColorScheme FrameworkGraphite; k kdeglobals Icons Theme nothing-dots; k kcminputrc Mouse cursorTheme framework-dots; echo "Done (test mode)."; exit 0; fi

# colours, icons and pointer, through KDE's own programs so what's open changes too; light mode's stay light on an update
pick() { local cur; cur="$(now "$1" "$2" "$3" || true)"; if [ -z "$fresh" ] && [ "$cur" = "$5" ]; then echo "$5"; else echo "$4"; fi; }
to="$(pick kdeglobals General ColorScheme FrameworkGraphite FrameworkGraphiteLight)"      # (KDE skips a scheme that's written down already, so it does the writing)
if ours kdeglobals General ColorScheme FrameworkGraphite FrameworkGraphiteLight; then plasma-apply-colorscheme "$to" >/dev/null || true; wrote kdeglobals General ColorScheme "$to"
else mine kdeglobals General ColorScheme "$to" || true; fi
to="$(pick kdeglobals Icons Theme nothing-dots nothing-dots-light)"
if off icons; then :
elif ours kdeglobals Icons Theme nothing-dots nothing-dots-light; then
  ci="$(find /usr/lib /usr/lib64 /usr/libexec -name plasma-changeicons 2>/dev/null | head -1 || true)"
  if [ -z "$ci" ] || ! "$ci" "$to" >/dev/null 2>&1; then k kdeglobals Icons Theme "$to"; fi; wrote kdeglobals Icons Theme "$to"
else mine kdeglobals Icons Theme "$to" || true; fi
to=framework-dots
if off pointer; then :
elif ours kcminputrc Mouse cursorTheme "$to"; then plasma-apply-cursortheme "$to" >/dev/null 2>&1 || k kcminputrc Mouse cursorTheme "$to"; wrote kcminputrc Mouse cursorTheme "$to"
else mine kcminputrc Mouse cursorTheme "$to" || true; fi
[ -z "$kept" ] || echo "Kept your own $kept, changed since the last install."
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1 || true
# Super+T opens a terminal, and Edit Tiles moves to Super+Shift+T. Only if they're still KDE's defaults and the key is free.
tiles='4 kwin "Edit Tiles" KWin "Toggle Tiles Editor"'
# Once: a key you've changed or taken off since stays that way.
if [ ! -e "$state/edit-tiles-moved" ] && [ "$(eval ga shortcutKeys as $tiles)" = "a(ai) 1 4 268435540 0 0 0" ] && [ "$(ga actionList '(ai)' 4 301989972 0 0 0)" = "as 0" ]; then
  eval ga setForeignShortcutKeys "'asa(ai)'" $tiles 1 4 301989972 0 0 0 >/dev/null && touch "$state/edit-tiles-moved"
fi
if [ ! -e "$state/terminal-shortcut" ] && [ "$(ga actionList '(ai)' 4 268435540 0 0 0)" = "as 0" ]; then
  term="$terminal"
  if [ -n "$term" ]; then
    ga doRegister as 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" >/dev/null
    ga setForeignShortcutKeys 'asa(ai)' 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" 1 4 268435540 0 0 0 >/dev/null && echo "$term" > "$state/terminal-shortcut"
    # switch it on now; otherwise KDE only starts listening for it at the next login
    ga setShortcut 'asaiu' 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" 1 268435540 2 >/dev/null
  fi
fi
# Our animations take over now (an update's new code too: each is unloaded first), and the glow scripts reload, so
# nothing needs a logout. The glow loads its code fresh each start (see its main.qml), so KWin can't keep an old copy.
for x in $ANIMATIONS; do
  off fx.$x && continue
  [ "$(now kwinrc Plugins framework_dots_${x}Enabled || true)" = true ] || continue
  for y in $(kde_fx $x); do [ "$(now kwinrc Plugins ${y}Enabled || true)" = true ] || fx unloadEffect $y; done; fx unloadEffect framework_dots_$x; fx loadEffect framework_dots_$x
done
# the ones you changed here (an install starts with all of them on)
for x in $ANIMATIONS; do
  y=off; case ",$anims," in *",$x,"*) y=on ;; esac
  z=off; case ",$was_anims," in *",$x,"*) z=on ;; esac
  [ $y = $z ] || settings set "fx.$x" $y >/dev/null
done
# the size of everything: before the widgets are placed, as it changes how much room there is
[ "$size" = "$was_size" ] || settings set size "$size" >/dev/null
fx unloadEffect framework_dots_focusdim; fx loadEffect framework_dots_focusdim
for x in glow gaps swipe; do busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s framework_dots_$x >/dev/null 2>&1 || true; done
sleep 0.5      # (KWin takes a moment to let go of one)
settings scripts-start >/dev/null 2>&1 || true
rm -f "$HOME"/.cache/plasma_theme_breeze-rounded-dock* "$HOME/.cache/ksvg-elements"
systemctl --user daemon-reload 2>/dev/null || true
unit framework-dots-mode.service && systemctl --user enable --now framework-dots-mode.path framework-dots-mode.service >/dev/null 2>&1 || true
unit framework-dots-wallaccent.path && systemctl --user enable --now framework-dots-wallaccent.path >/dev/null 2>&1 || true     # does nothing unless "Match my wallpaper" is on
# dictation (Super+H); it tells you to install whisper-cpp the first time if it's missing
if unit framework-dots-dictate.service; then systemctl --user enable framework-dots-dictate.service >/dev/null 2>&1 || true; systemctl --user restart framework-dots-dictate.service >/dev/null 2>&1 || true; fi
# the glow's Pulse to music: systemd starts the listener only when the glow asks (and only if that's switched on)
unit framework-dots-beat.socket && systemctl --user enable --now framework-dots-beat.socket >/dev/null 2>&1 || true
# the Doctor's weekly check
off doctor-weekly || { unit framework-dots-doctor.timer && systemctl --user enable --now framework-dots-doctor.timer >/dev/null 2>&1; } || true
rm -f "$state/units-off"
echo "Restarting the taskbar ..."
step 65 "Restarting the taskbar"
shell_do restart || echo "Couldn't restart the taskbar. Logging out and back in will do it."
# what's being added, in words
parts=""; [ "$bar" != y ] || parts="the bar"; [ "$dock" != y ] || parts="${parts:+$parts, }the dock"; [ "$boards" = none ] || parts="${parts:+$parts, }the desktop widgets"
ids="" spots="" ready=0; if shell_ready; then ready=1; fi

if [ "$ready" = 1 ]; then
  step 82 "Adding what you picked"
  sleep 4
  if [ -n "$parts" ]; then
    yn() { if [ "$1" = y ]; then echo true; else echo false; fi; }
    out="$(plasma "var want = { at: \"$barat\", screen: $((screen - 1)), gone: [$([ "$oldpanel" = none ] || sed 's/[a-z]*/"&"/g' <<< "$oldpanel")], apps: [$([ "$dockapps" = none ] || sed 's/[^,]\{1,\}/"&"/g' <<< "$dockapps")], bar: $(yn "$bar"), dock: $(yn "$dock"), icons: $(yn "$deskicons"), inbar: [$([ "$inbar" = none ] || sed 's/[a-z]*/"&"/g' <<< "$inbar")], boards: [$([ "$boards" = none ] || sed 's/[a-z]*/"&"/g' <<< "$boards")] };
$(cat "$here/installer/place.js")
$(cat "$here/layout.js")" || true)"
    ids="$(sed -n 's/.*FDIDS \(ok[0-9 ]*\)\..*/\1/p' <<< "$out")" spots="$(sed -n 's/.*FDSPOTS \([0-9.,:= ]*\) END.*/\1/p' <<< "$out")"
    case "$ids" in
      ok*) [ -z "${ids//[!0-9]/}" ] || echo "${ids#ok }" >> "$state/panels"; echo "Added $parts."; [ "$bar" != y ] || touch "$state/appmenu" ;;
      *) echo "Couldn't add $parts. Run this installer again to retry." ;;
    esac
  fi
  # Once: Dot Menu takes the place of KDE's app menu in our bar. Dot Settings → Bar switches back, and that choice stays.
  if [ ! -e "$state/appmenu" ]; then settings set appmenu dot >/dev/null 2>&1 || true; touch "$state/appmenu"; fi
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
  # (Plasma 6.3: before 3.0.2 the tray's lists were changed in the wrong place there, so that's done again, once)
  if [ ! -e "$state/tray-inner" ]; then
    case "$(plasma "$INNER;"' var n = 0; panels().forEach(function(p) { p.widgets("org.kde.plasma.systemtray").forEach(function(w) { if (inner(w) !== w) n++ }) }); print("FDI" + n + ".")' || true)" in
      *FDI0.*) touch "$state/tray-inner" ;; *FDI[1-9]*) rm -f "$state/tray-network" "$state/taskbar-2"; touch "$state/tray-inner" ;;
    esac
  fi
  if [ ! -e "$state/tray-network" ]; then
    plasma "$INNER;"' var out = "FDT"; panels().forEach(function(p) { p.widgets("org.kde.plasma.systemtray").forEach(function(w) {
      var t = inner(w), e = t.readConfig("extraItems") || []; if (typeof e === "string") e = e ? e.split(",") : [];
      if (e.indexOf("org.kde.plasma.networkmanagement") >= 0) out += " " + w.id;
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
  if [ "$wall" != "$was_wall" ] && [ "$wall" != none ]; then
    # Remember the old wallpaper, unless it's already ours
    if [ ! -e "$state/wallpaper" ]; then
      plasma 'desktops().forEach(function(d) { d.currentConfigGroup = ["Wallpaper", d.wallpaperPlugin, "General"]; print("FDW|" + d.id + "|" + d.wallpaperPlugin + "|" + (d.readConfig("Image") || "") + "|\n") })' | grep '^FDW' > "$state/wallpaper" || true
    fi
    if [ "$wall" != still ]; then
      plasma 'desktops().forEach(function(d) { d.wallpaperPlugin = "framework.dots.wallpaper" })' >/dev/null || echo "Couldn't set the wallpaper. Right-click the desktop to choose it."
    else
      plasma-apply-wallpaperimage "$HOME/Pictures/Wallpapers/dot-matrix-blackhole.png" >/dev/null 2>&1 || echo "Couldn't set the wallpaper. Right-click the desktop to choose it."
    fi
  fi
  # the style, only where it differs from what's there. A ready-made look brings its smaller settings along.
  step 88 "Setting your style"
  st() { settings set "$1" "$2" > /dev/null; }
  oo() { if [ "$1" = y ]; then echo on; else echo off; fi; }
  # (Plasma keeps the video, page or scene from before an uninstall; a new install shows what was picked)
  [ -z "$fresh" ] || case "$wall" in still|none|video|web|scene) ;; *) st wallpaper dots ;; esac
  if [ "$look" != none ] && [ "$look$now" != Dotware ]; then settings look use "$look" >/dev/null
    was_speed="$(v wp.Speed)" was_bright="$(v wp.Brightness)"; if [ "$(v wp.HearMusic)" = off ]; then was_hear=n; fi
  else
    case "$wall" in "$was_wall"|still|none) ;; *) case "$was_wall" in video|web|scene) st wallpaper dots ;; esac; st wp.Pattern "$wall" ;; esac
    if [ "$color" = wallpaper ]; then [ "$was_color" = wallpaper ] || st accent.wallpaper on
    elif [ "$color" != "$was_color" ]; then [ "$was_color" != wallpaper ] || st accent.wallpaper off; st accent "$color"; fi
  fi
  case "$wall" in still|none) ;; *)
    [ "$speed" = "$was_speed" ] || st wp.Speed "$speed"; [ "$bright" = "$was_bright" ] || st wp.Brightness "$bright"
    [ "$lyrics" = "$was_lyrics" ] || st wp.Lyrics "$(oo "$lyrics")"; [ "$hear" = "$was_hear" ] || st wp.HearMusic "$(oo "$hear")" ;; esac
  if [ "$has_bar$bar" != 0n ] && [ "$menu" != "$was_menu" ]; then
    if [ "$menu" = kde ]; then st appmenu kde; else [ "$was_menu" != kde ] || st appmenu dot; st w.dotmenu.layout "$menu"; fi
  fi
  if [ "$has_boards$boards" != none ] && [ "$bstyle" != "$was_bstyle" ]; then st boards "$bstyle"; fi
  case "$has_bar$bar,$has_boards,$boards" in 0n,*weather*|1*|0y*)
    { [ "$city" = "$was_city" ] && [ -z "${parts:+$city}" ]; } || st city "$city"; { [ "$temps" = "$was_temps" ] && [ -z "$parts" ]; } || st temps "$temps" ;; esac      # (what was just added has neither)
  if [ "$clock" != "$was_clock" ] || [ -n "$parts" ]; then st clock "$([ "$clock" = "$kdeclock" ] && echo auto || echo "$clock")"; fi
  [ "$power" = "$was_power" ] || st power "$power"
  # Light or dark. (An update stays in the one it was in, and the terminals' colours follow.)
  if [ "$mode" != "$was_mode" ] || { [ "$mode" = times ] && [ "$day-$night" != "$was_day-$was_night" ]; }; then st mode.auto off
    case "$mode" in sun) st mode.auto sun ;; times) st mode.auto "$day-$night" ;; *) st mode "$mode" ;; esac
  elif [ "$(cur mode)" = light ]; then timeout 20 "$HOME/.local/bin/framework-dots-mode" >/dev/null 2>&1 || true; fi
elif [ -n "$parts" ]; then
  echo "The taskbar took too long to come back, so these weren't added: $parts. Your style wasn't set either. Log in again and rerun this."
fi
# Typing on the desktop: Plasma sends it to whatever answers as KRunner; with this, that's our helper
if [ "$dsearch" = y ]; then
  settings set search on
elif [ -e "$state/desktop-search" ]; then settings set search off      # chosen before, not this time: KRunner again
fi
trap - ERR
step 95 "Finishing up"
# which version this is, for Dot Settings' update check (from the download, or from git), and the one before it, to go back to
was="$(cat "$state/commit" 2>/dev/null || true)" wason="$(date -r "$state/commit" +%F 2>/dev/null || true)"
if [ -n "${FD_COMMIT:-}" ]; then echo "$FD_COMMIT" > "$state/commit"
elif command -v git >/dev/null && git -C "$here" rev-parse HEAD >/dev/null 2>&1; then git -C "$here" rev-parse HEAD > "$state/commit"
else rm -f "$state/commit"; fi
if [ -n "$from3" ] && [[ "$was" =~ ^[0-9a-f]{40}$ ]] && [ "$was" != "$(cat "$state/commit" 2>/dev/null)" ]; then echo "$was $wason" > "$state/commit.before"; fi
# What you had, if you said so: only now that ours is there, and kept for the uninstaller. The panel goes only from the bar's
# screen. The new panels move to the screen you picked in the same go, as Plasma has to be stopped for all of it.
if [ "$ready" = 1 ]; then
  move="" old="" oldw=""
  if [ "$screen" != 1 ]; then for x in ${ids#ok}; do move="$move @$((screen - 1)):$x"; done; fi
  if [ "$oldpanel" != none ]; then
    on='panels().filter(function(p) { return p.widgets("local.dotdesktops").length > 0 }).map(function(p) { return p.screen })'; [ "$has_bar" = 1 ] || on="[$((screen - 1))]"
    old="$(plasma "var ours = $on, go = \",$oldpanel,\";"' print("FDO " + panels().filter(function(p) { return ours.indexOf(p.screen) >= 0 && go.indexOf("," + p.location + ",") >= 0 && !p.widgets("local.dotdesktops").length && !p.widgets("local.dotlauncher").length }).map(function(p) { return p.id }).join(" ") + ".")' | sed -n 's/.*FDO \([0-9 ]*\)\..*/\1/p' || true)"
  fi
  [ "$oldwidgets" != y ] || oldw="$(plasma "$foreign"' var o = "FDO"; desktops().forEach(function(d) { theirs(d).forEach(function(w) { o += " " + d.id + "." + w.id }) }); print(o + " END")' | sed -n 's/.*FDO \([0-9. ]*\) END.*/\1/p' || true)"
  if [ -n "$move$old$oldw${spots// /}" ]; then
    trayrestart="" again=1      # this restarts it too
    had="${old:+your old panel}"; [[ ! "$old" =~ [0-9]\ [0-9] ]] || had="your old panels"; [ -z "$oldw" ] || had="${had:+$had and }the desktop widgets you had"
    # shellcheck disable=SC2086  # one word for each
    if panels_do off $move $old $oldw $spots; then [ -z "$had" ] || echo "Took off $had. Uninstalling puts everything back."
    else
      [ -z "$had" ] || echo "Couldn't take off $had. To do it yourself: right-click the desktop, choose Enter Edit Mode, then remove them."
      [ -z "$move" ] || echo "Couldn't move the new parts to screen $screen. To do it yourself: right-click the desktop, choose Enter Edit Mode, then drag them there."
    fi
  fi
fi
# the tray moved: the bar shows the new order once it restarts
if [ -n "${trayrestart:-}" ]; then again=1; shell_do restart || true; fi
if [ -n "${again:-}" ] && shell_ready; then sleep 2; fi      # the command below asks Plasma what's there
# What's new, if this version has any (framework-dots-settings, news_due). Not without a desktop: then it's told after the next update
if [ -n "$fresh" ]; then settings news seen; elif [ "$ready" != 1 ] || [ "${FD_TOUR:-}" = no ] || [ -z "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then newsdue=""; fi
# (a few seconds on, so it's in front of Dot Settings when that reopens after its own update)
news_open() { setsid sh -c 'sleep 4; exec "$0" news due' "$HOME/.local/bin/framework-dots-settings" >/dev/null 2>&1 < /dev/null & }
[ -n "$gdir" ] || [ -z "$newsdue" ] || news_open        # from the installer's window: once that's closed
# the first time, a short look round (Dot Settings → Updates has it too)
if [ -z "$gdir" ] && [ -n "$fresh" ] && [ "$ready" = 1 ] && [ "${FD_TOUR:-}" != no ]; then setsid "$HOME/.local/bin/framework-dots-settings" tour >/dev/null 2>&1 < /dev/null & fi
echo
echo "Done. Everything is reloaded; reopen any apps that are open to see the new fonts and colours in them."
if [ "$others$oldpanel" = 1none ] && [ "$bar$dock" != nn ]; then echo "To remove your old panel: right-click it, choose Show Panel Configuration, then Remove."; fi
same="$(settings setup 2>/dev/null)"
if [ -n "$same" ]; then [ -z "$gdir" ] || printf '%s\n' "$same" > "$gdir/setup"; echo "To get this same setup on another computer (it leaves out your city):"; echo "  $same"; fi
echo "To undo everything:  bash ~/.local/share/framework-dots/uninstall.sh"
echo "A copy of your settings from before this run is in ~/.local/share/$(basename "$bak")"
