#!/usr/bin/env bash
# Opens the installer's window to look at and click through. Nothing is installed or changed: this never runs install.sh,
# it only shows every choice there is (looking up the city you type is real) and pretends to work on them. Its one folder, in /tmp, goes when the window closes.
#   installer/try.sh           a new install, with the panels you really have (all but Dotware's bar: a new one is what you'd be adding)
#   installer/try.sh --taskbar the same, for someone with KDE's own taskbar
#   installer/try.sh --dock    the same, for someone who has a dock and a top bar already
#   installer/try.sh --fail    one that stops partway
#   installer/try.sh --update  an update
#   installer/try.sh --remove  taking it off
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
qml=""; for q in qml6 /usr/lib/qt6/bin/qml /usr/lib64/qt6/bin/qml /usr/libexec/qt6/qml; do if command -v "$q" >/dev/null; then qml="$q"; break; fi; done
[ -n "$qml" ] || { echo "This needs Qt's qml program (qt6-declarative)."; exit 1; }
d="$(mktemp -d)"; . "$here/../common.sh"; gdir="$d"; trap window_gone EXIT
clock=24; case "$(locale t_fmt 2>/dev/null)" in *%[rIlp]*) clock=12 ;; esac
for c in look:Dotware mode:dark color:#f3531a wall:blackhole bar:y barat:top menu:rail size:normal own:none speed:100 bright:100 lyrics:y hear:y anims:dissolve,minimize,maximize,desktops screen:1 oldwidgets:y inbar:shortcuts,meters,music,timer,claude,battery oldpanel:none dock:y clock:$clock day:07:00 night:19:00 x_fastfetch:y dsearch:n glow:n gap:0 power:auto boards:none bstyle:card city: temps:c term:y ff:dots logo:framework ghostty:y kitty:y floorp:y chromium:y claude:y x_speakers:y x_dictation:y x_typing:y x_fan:y x_glass:y x_titlebars:y x_charge:y x_touchpad:y; do
  printf '%s\t%s\t\n' "${c%%:*}" "${c#*:}"
done > "$d/choices"
taskbar="1/bottom/46/1440/center/0/1/1440/960/i16-38-1_i58-1118-4_t1185-116-1_t1305-82-1_i1392-32-1"
# only looks: nothing on your desktop is changed
mine="$(timeout 5 "$(command -v qdbus6 || echo /usr/lib/qt6/bin/qdbus)" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$here/panels.js" "$here/pins.js")"'
  var pins = []; panels().forEach(function(p) { p.widgets("org.kde.plasma.icontasks").forEach(function(w) { w.currentConfigGroup = ["General"]; pins = pins.concat(pinned(w)) }) });
  print("FDN" + pins.join(",") + "FDP" + panels().filter(function(p) { return p.screen >= 0 && !p.widgets("local.dotdesktops").length }).map(shape).join(";"))' 2>/dev/null)"
pins="files,browser,systemsettings"
case "$mine" in FDN*FDP*) x="${mine#FDN}"; x="${x%%FDP*}"; [ -z "$x" ] || pins="$x"; mine="${mine#*FDP}" ;; *) mine="$taskbar" ;; esac
printf 'dockapps\t%s\t\n' "$pins" >> "$d/choices"
python3 -I "$here/apps.py" ${pins//,/ } 2>/dev/null | sed 's/^/app\t/' >> "$d/choices"
# one that's taken, made up, to see what that looks like
printf 'key\t%s\t%s\t%s\t%s\n' Super "Opens the app menu" "" "" Alt+Space "Dot Search" dock "" Super+T "Opens a terminal" "" "" Super+Shift+T "Edits KDE's window tiles" "" "" \
  Super+H "Dictation" "" "Just an example: a made-up app" Super+arrows "Puts the window on one half" "" "" Alt+Tab "Switches windows" "" "" >> "$d/choices"
[ "${1:-}" != --taskbar ] || mine="$taskbar"
printf 'info.%s\t%s\n' browsers "Floorp, Firefox" chromium "Chrome, Brave" bar 0 dock 0 boards "" autosun 1 others 1 oldwidgets 2 screens "Laptop|HDMI-A-1" panels "$mine" fresh y pretend y \
  programs "$(for x in fastfetch fish btop cava bat delta lazygit fzf eza micro nvim; do command -v "$x" >/dev/null && echo "$x"; done | paste -sd" " -)" >> "$d/choices"
printf 'check\t%s\t%s\t\n' ok "Plasma 6" ok "Enough space" ok Online >> "$d/choices"
case "${1:-}" in
  --dock) sed -i 's#^info.panels.*#info.panels\t1/bottom/56/420/center/0/1/1440/960/i12-48-1_i64-336-6;1/top/30/1440/center/0/0/1440/960/i4-26-1_t1240-90-1_t1336-96-1#' "$d/choices" ;;
  --update) sed -i 's/^info.fresh.*/info.fresh\tn/; /^info.others/d; /^oldpanel/d; /^inbar/d; /^bar/d; /^dock/d; /^app\t/d; /^boards/d; /^barat/d; /^own/d; /^screen/d; /^oldwidgets/d; /^info.panels/d; s/^info.bar.*/info.bar\t1/; s/^info.dock.*/info.dock\t1/; s/^info.boards.*/info.boards\tclock,music,weather/; /^x_/s/\ty/\tn/' "$d/choices"
    printf 'news\t%s\n' "Add an installer window with a live preview of each choice" "Add dotted weather icons" "Fix the app menu's icon sizes and spacing" "And 4 more" >> "$d/choices" ;;
  --remove) printf '%s\t%s\t\n' color "#f3531a" wall blackhole bstyle card boards clock,music,weather rules y > "$d/choices"
    printf 'info.%s\t%s\n' remove y bar 1 dock 1 oldpanel "old panel and desktop widgets" old y pretend y >> "$d/choices" ;;
esac
here="$here/.." window_icon "$qml"
QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 QT_WAYLAND_DISABLED_INTERFACES=xdg_toplevel_icon_manager_v1 \
  "$qml" "$here/Install.qml" -- "$d" >/dev/null 2>&1 &
w=$!
. "$here/city.sh"
while [ ! -s "$d/answer" ]; do kill -0 $w 2>/dev/null || exit 0; city_answer "$d"; sleep 0.2; done
say() { echo "$1" >> "$d/log"; }
step() { kill -0 $w 2>/dev/null || exit 0; printf '%s\t%s\n' "$1" "$2" >> "$d/step"; }
: > "$d/log"
say "This is a test run, so nothing below really happens."
undone() { step 15 "Putting your old panel and desktop widgets back"; sleep 2; step 35 "Taking off the bar, dock and widgets"; sleep 2; step 55 "Putting your settings back"; sleep 2; step 75 "Removing files"; sleep 1.5; step 92 "Restarting the taskbar"; sleep 2; step "done" ""; }
if [ "${1:-}" = --remove ]; then undone; wait $w; exit 0; fi
case "$(cat "$d/answer")" in *" x_"*"=y"*) step 4 "Setting up the extras: here KDE would ask for your password"; say "Setting up the extras you picked ..."; sleep 4 ;; esac
step 12 "Saving your current settings"; sleep 1.5
step 20 "Copying files"; say "Copying files ..."; sleep 3
case "$(cat "$d/answer")" in *floorp=y*) say "Added the browser theme to Floorp, Firefox (restart the browser to see it)." ;; esac
step 45 "Changing settings"; say "Changing settings ..."; sleep 3
if [ "${1:-}" = --fail ]; then say "Something failed, so the install stopped partway. (Not really: this is a test run.)"; step failed ""; wait $w; exit 0; fi
step 65 "Restarting the taskbar"; say "Restarting the taskbar ..."; sleep 5
step 82 "Adding what you picked"; sleep 2.5
case "$(cat "$d/answer")" in *bar=y*|*dock=y*|*boards=[cmwnsp]*) say "Added the parts of the desktop you picked." ;; esac
step 95 "Finishing up"; sleep 1.5
echo "This is a test run, so there's no command to copy." > "$d/setup"
step "done" ""
while kill -0 $w 2>/dev/null; do case "$(head -n 1 "$d/answer")" in undo*) : > "$d/answer"; undone ;; esac; sleep 0.3; done
wait $w
