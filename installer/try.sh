#!/usr/bin/env bash
# Opens the installer's window to look at and click through. Nothing is installed or changed: this never runs install.sh,
# it only shows every choice there is (looking up the city you type is real) and pretends to work on them. Its one folder, in /tmp, goes when the window closes.
#   installer/try.sh           a new install
#   installer/try.sh --fail    one that stops partway
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
qml=""; for q in qml6 /usr/lib/qt6/bin/qml /usr/lib64/qt6/bin/qml /usr/libexec/qt6/qml; do if command -v "$q" >/dev/null; then qml="$q"; break; fi; done
[ -n "$qml" ] || { echo "This needs Qt's qml program (qt6-declarative)."; exit 1; }
d="$(mktemp -d)"; trap 'rm -rf "$d"' EXIT
for c in look:Dotware mode:dark color:#f3531a wall:blackhole bar:y menu:rail dock:y dsearch:n glow:n gap:0 power:auto boards:clock,music,weather bstyle:card city: temps:c term:y ff:dots ghostty:y kitty:y floorp:y chromium:y claude:y x_speakers:y x_dictation:y x_typing:y x_fan:y x_glass:y x_titlebars:y x_charge:y x_touchpad:y; do
  printf '%s\t%s\t\n' "${c%%:*}" "${c#*:}"
done > "$d/choices"
printf 'info.%s\t%s\n' browsers "Floorp, Firefox" chromium "Chrome, Brave" bar 0 dock 0 boards "" autosun 1 fresh n pretend y >> "$d/choices"
QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 QT_WAYLAND_DISABLED_INTERFACES=xdg_toplevel_icon_manager_v1 \
  "$qml" "$here/Install.qml" -- "$d" >/dev/null 2>&1 &
w=$!
. "$here/city.sh"
while [ ! -s "$d/answer" ]; do kill -0 $w 2>/dev/null || exit 0; city_answer "$d"; sleep 0.2; done
say() { echo "$1" >> "$d/log"; }
step() { kill -0 $w 2>/dev/null || exit 0; printf '%s\t%s\n' "$1" "$2" >> "$d/step"; }
: > "$d/log"
say "This is a test run, so nothing below really happens."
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
step "done" ""
wait $w
