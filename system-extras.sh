#!/usr/bin/env bash
# Dotware: the few extras that need your password. The installer runs it with sudo and Dot Settings with KDE's password
# prompt, for only what you ticked. It never touches anything else.
#   system-extras.sh --check                 (as yourself) prints which extras this computer is missing
#   system-extras.sh --user NAME ITEM ...    (as root) sets them up. ITEM is one of:
#       dictation   installs whisper-cpp and ydotool (dictation's speech-to-text, and what types the words)
#       typing      lets programs in your desktop session type through /dev/uinput (one udev rule)
#       fan         lets dictation start a Framework laptop's fan (one udev rule, see framework-dots-fan-access)
#       glass       installs Kvantum, for the glass Dolphin
#       titlebars   installs KDE's Aurorae engine, for the dotted title bars
#       charge      lets you set the battery's charge limit from the battery pop-up (one udev rule; on a Framework laptop also
#                   a kernel option that turns on the kernel's standard charge limit for its embedded controller)
#       touchpad    lets Dot Settings set a haptic touchpad's click force and haptic strength (one udev rule: the
#                   desktop session's user may use the touchpad's raw device, like a game controller's)
#       speakers    installs EasyEffects and the LSP plugins it uses, for the Framework Laptop 13 Pro speaker preset
#   system-extras.sh --remove-rules          (as root) takes the udev rules (and the charge limit's kernel option) out again. Packages stay: other apps may use them.
# FD_EXTRAS_DRY=1 prints what it would do instead of doing it; FD_EXTRAS_MISSING="a b" pretends those are missing (tests).
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fanrule=/etc/udev/rules.d/70-framework-dots-fan.rules
inrule=/etc/udev/rules.d/70-framework-dots-uinput.rules
chrule=/etc/udev/rules.d/70-framework-dots-charge.rules
chmod_conf=/etc/modprobe.d/70-framework-dots-charge.conf
tprule=/etc/udev/rules.d/70-framework-dots-touchpad.rules
dry="${FD_EXTRAS_DRY:-}"
do_() { if [ -n "$dry" ]; then echo "would run: $*"; else "$@"; fi; }

pm=""; for p in pacman dnf zypper apt-get; do if command -v "$p" >/dev/null 2>&1; then pm=$p; break; fi; done
batpath() { local b; for b in /sys/class/power_supply/*; do [ "$(cat "$b/type" 2>/dev/null)" = Battery ] && echo "$b" && return; done; }
framework() { [ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)" = Framework ] && modinfo cros_charge_control >/dev/null 2>&1; }
tpnode() { local u; for u in /sys/class/hidraw/hidraw*/device/uevent; do grep -qs 'PIXA3854' "$u" && echo "/dev/$(basename "$(dirname "$(dirname "$u")")")" && return; done; }
fanpath() { local h; for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name" 2>/dev/null)" = cros_ec ] && [ -e "$h/pwm1" ] && echo "$h" && return; done; }

# ---- what's missing (as yourself) ----
if [ "${1:-}" = --check ]; then
  if [ -n "${FD_EXTRAS_MISSING+x}" ]; then echo "$FD_EXTRAS_MISSING"; exit 0; fi
  m=""
  if [ -n "$pm" ]; then
    { command -v whisper-cli >/dev/null && command -v ydotool >/dev/null; } || m="$m dictation"
  fi
  [ ! -e /dev/uinput ] || [ -w /dev/uinput ] || m="$m typing"
  f="$(fanpath)"; [ -z "$f" ] || [ -w "$f/pwm1" ] || m="$m fan"
  t="$(tpnode)"; [ -z "$t" ] || { [ -r "$t" ] && [ -w "$t" ]; } || m="$m touchpad"
  b="$(batpath)"
  if [ -n "$b" ]; then
    if [ -e "$b/charge_control_end_threshold" ]; then
      [ -w "$b/charge_control_end_threshold" ] || m="$m charge"
      ! framework || grep -q Mains "$chrule" 2>/dev/null || m="$m charge"      # from before the charger rule
    elif framework; then m="$m charge"; fi
  fi
  if [ -n "$pm" ]; then
    k=""; for d in /usr/lib/qt6/plugins /usr/lib64/qt6/plugins /usr/lib/*-linux-gnu/qt6/plugins; do [ -e "$d/styles/libkvantum.so" ] && k=1; done
    [ -n "$k" ] || m="$m glass"
    [ -n "$(find /usr/lib /usr/lib64 -name 'org.kde.kwin.aurorae.so' 2>/dev/null | head -1)" ] || m="$m titlebars"
  fi
  echo "${m# }"; exit 0
fi

[ "$(id -u)" = 0 ] || [ -n "$dry" ] || { echo "Run it with sudo, or from Dot Settings."; exit 1; }

if [ "${1:-}" = --remove-rules ]; then
  do_ rm -f "$fanrule" "$inrule" "$chrule" "$chmod_conf" "$tprule"
  do_ udevadm control --reload; do_ udevadm trigger --subsystem-match=hwmon --action=change; do_ udevadm trigger --name-match=uinput --action=change
  do_ udevadm trigger --subsystem-match=hidraw --action=change
  echo "Removed the udev rules."; exit 0
fi

user="" want=""
while [ $# -gt 0 ]; do
  case "$1" in
    --user) user="${2:-}"; shift ;;
    dictation|typing|fan|glass|titlebars|charge|speakers|touchpad) want="$want $1" ;;
    *) echo "Unknown: $1"; exit 2 ;;
  esac
  shift
done
if [ -z "$user" ] || [ "$user" = root ] || ! id "$user" >/dev/null 2>&1; then echo "Say whose extras these are: --user NAME"; exit 2; fi
has() { case " $want " in *" $1 "*) return 0 ;; esac; return 1; }

# ---- packages: one install for all of them ----
# Package names differ between distros; each is checked against the package manager first, so a name that doesn't
# exist here is reported instead of failing the whole install.
cands() {
  case "$pm:$1" in
    *:whisper) echo "whisper-cpp whisper.cpp" ;;
    *:ydotool) echo "ydotool" ;;
    pacman:kvantum|dnf:kvantum) echo "kvantum" ;;
    zypper:kvantum) echo "kvantum-qt6 kvantum-manager" ;;
    apt-get:kvantum) echo "qt6-style-kvantum qt-style-kvantum" ;;
    *:aurorae) echo "aurorae kwin-aurorae" ;;
    *:easyeffects) echo "easyeffects" ;;
    *:lsp) echo "lsp-plugins-lv2 lsp-plugins" ;;
  esac
}
avail() {
  case "$pm" in
    pacman) pacman -Si "$1" ;; dnf) dnf -q info "$1" ;; zypper) zypper -q se -x "$1" ;; apt-get) apt-cache show "$1" ;;
  esac >/dev/null 2>&1
}
pkgs="" none=""
add() { local c; for c in $(cands "$1"); do if avail "$c"; then pkgs="$pkgs $c"; return; fi; done; none="$none $2"; }
if has dictation || has glass || has titlebars || has speakers; then
  if [ -z "$pm" ]; then echo "No package manager this knows (pacman, dnf, zypper or apt), so no packages were installed."
  else
    if has dictation; then command -v whisper-cli >/dev/null || add whisper whisper.cpp; command -v ydotool >/dev/null || add ydotool ydotool; fi
    if has glass; then add kvantum Kvantum; fi
    if has titlebars; then add aurorae Aurorae; fi
    if has speakers; then
      command -v easyeffects >/dev/null || add easyeffects EasyEffects
      [ -n "$(ls -d /usr/lib/lv2/lsp-plugins*.lv2 /usr/lib64/lv2/lsp-plugins*.lv2 /usr/lib/*-linux-gnu/lv2/lsp-plugins*.lv2 2>/dev/null)" ] || add lsp "LSP plugins"
    fi
    [ -z "$none" ] || echo "Not available from this system's packages:$none. Everything else goes ahead."
    if [ -n "$pkgs" ]; then
      echo "Installing:$pkgs"
      case "$pm" in
        pacman) do_ pacman -S --needed --noconfirm $pkgs ;;
        dnf) do_ dnf install -y $pkgs ;;
        zypper) do_ zypper -n install $pkgs ;;
        apt-get) do_ apt-get install -y $pkgs ;;
      esac && echo "FDX installed$pkgs" || echo "The packages didn't install (see above)."
    fi
  fi
fi

# ---- typing: ydotool sends the words as key presses through /dev/uinput ----
if has typing; then
  echo "Letting your desktop session type through /dev/uinput (for dictation) ..."
  if [ -n "$dry" ]; then echo "would write $inrule"
  else
    printf '# Dotware: lets programs in your desktop session (like dictation'"'"'s ydotool) type, through /dev/uinput\nKERNEL=="uinput", SUBSYSTEM=="misc", TAG+="uaccess", OPTIONS+="static_node=uinput"\n' > "$inrule"
  fi
  do_ modprobe uinput 2>/dev/null
  do_ udevadm control --reload; do_ udevadm trigger --name-match=uinput --action=change
fi

# ---- charge: your group may write the battery's charge limit, so the battery pop-up can set it ----
if has charge; then
  group="$(id -gn "$user")"
  echo "Letting you set the battery's charge limit ..."
  if framework && [ ! -e "$(batpath)/charge_control_end_threshold" ]; then
    # Framework's embedded controller has its own charge limit (the one in the firmware setup), so the kernel leaves its
    # standard one off there unless asked. This asks.
    if [ -n "$dry" ]; then echo "would write $chmod_conf"
    else printf '# Dotware: the kernel'"'"'s standard battery charge limit on a Framework laptop (Dot Settings, battery pop-up)\noptions cros_charge_control probe_with_fwk_charge_control=1\n' > "$chmod_conf"; fi
    do_ modprobe -r cros_charge_control 2>/dev/null; do_ modprobe cros_charge_control
  fi
  if [ -n "$dry" ]; then echo "would write $chrule (group $group)"
  else
    printf '# Dotware: your group may set the battery charge limit (battery pop-up)\nACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", RUN+="/bin/sh -c '"'"'chgrp %s /sys%%p/charge_control_end_threshold /sys%%p/charge_control_start_threshold; chmod g+w /sys%%p/charge_control_end_threshold /sys%%p/charge_control_start_threshold; true'"'"'"\n' "$group" > "$chrule"
    # A Framework laptop's embedded controller drops the limit when the charger comes or goes, while the kernel still
    # shows it. The kernel only sends a limit that changed, so this sends it again by way of one above it.
    if framework; then
      printf '# Dotware: send the charge limit to the embedded controller again when the charger is plugged in or out\nACTION=="change", SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="/bin/sh -c '"'"'sleep 1; for f in /sys/class/power_supply/BAT*/charge_control_end_threshold; do [ -e $$f ] || continue; e=$$(cat $$f); [ $$e -lt 100 ] || continue; echo $$((e + 1)) > $$f; echo $$e > $$f; done; true'"'"'"\n' >> "$chrule"
    fi
  fi
  do_ udevadm control --reload; do_ sleep 1; do_ udevadm trigger --subsystem-match=power_supply --action=change
fi

# ---- touchpad: the logged-in user may send the haptic touchpad its feature reports (click force, haptic strength) ----
if has touchpad; then
  echo "Letting Dot Settings set the touchpad's click and haptics ..."
  if [ -n "$dry" ]; then echo "would write $tprule"
  else
    printf '# Dotware: the logged-in user may set the haptic touchpad'"'"'s click force and haptic strength (Dot Settings)
SUBSYSTEM=="hidraw", KERNELS=="i2c-PIXA3854:00", TAG+="uaccess"
' > "$tprule"
  fi
  do_ udevadm control --reload; do_ udevadm trigger --subsystem-match=hidraw --action=change; do_ udevadm settle --timeout=5
fi

# ---- fan: the same rule framework-dots-fan-access adds ----
if has fan; then
  home="$(getent passwd "$user" | cut -d: -f6)"
  for f in "$here/bin/framework-dots-fan-access" "$home/.local/bin/framework-dots-fan-access"; do
    if [ -f "$f" ]; then if [ -n "$dry" ]; then echo "would run: $f (for $user)"; else SUDO_USER="$user" sh "$f"; fi; break; fi
  done
fi
exit 0
