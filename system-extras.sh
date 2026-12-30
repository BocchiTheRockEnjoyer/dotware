#!/usr/bin/env bash
# Dotware: the few extras that need your password. The installer runs it with sudo and Dot Settings with KDE's password
# prompt, for only what you ticked. It never touches anything else.
#   system-extras.sh --check                 (as yourself) prints which extras this computer is missing
#   system-extras.sh --nix ITEM ...         (as yourself, on NixOS) prints a file for your configuration that sets them up
#   system-extras.sh --build                (as yourself) builds dictation's programs from their makers' code, where there's no package
#   system-extras.sh --user NAME ITEM ...    (as root) sets them up. ITEM is one of:
#       dictation   installs whisper-cpp, ydotool and wl-clipboard (dictation's speech-to-text, and what types the words)
#       speech      (Fedora, Debian, openSUSE) installs what --build needs: a compiler and cmake
#       typing      lets programs in your desktop session type through /dev/uinput (one udev rule)
#       fan         lets dictation start a Framework laptop's fan (one udev rule, see framework-dots-fan-access)
#       glass       installs Kvantum, for the glass Dolphin
#       titlebars   installs KDE's Aurorae engine, for the dotted title bars
#       charge      lets you set the battery's charge limit from the battery pop-up (one udev rule). Not on a Framework
#                   laptop: its embedded controller ignores the kernel's standard limit, so the firmware setup sets it there
#       touchpad    lets Dot Settings set a haptic touchpad's click force and haptic strength (one udev rule: the
#                   desktop session's user may use the touchpad's raw device, like a game controller's)
#       speakers    installs EasyEffects and the LSP plugins it uses, for the Framework Laptop 13 Pro speaker preset
#       fastfetch   installs fastfetch, which shows your computer's details in the terminal
#       beat        installs Qt WebSockets, which the wallpaper and the window glow hear the music through
#       qml         installs Qt's qml program, which opens Dot Settings, when nothing here can
#       mp4         (Fedora and openSUSE) swaps their empty stand-in for the MP4 (H.264) decoder for the real one, from their own
#                   repository of Cisco's, so MP4 videos play as wallpapers
#       web         (NixOS only; elsewhere they're ordinary packages) adds Qt WebEngine for web page and scene wallpapers, and
#                   ffmpeg for pictures of your videos
#   system-extras.sh --remove-rules          (as root) takes the udev rules (and an older version's kernel option) out again. Packages stay: other apps may use them.
# FD_EXTRAS_DRY=1 prints what it would do instead of doing it; FD_EXTRAS_MISSING="a b" pretends those are missing (tests).
set -u
PATH="$PATH:${HOME:-/root}/.local/bin"      # (where --build puts them)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fanrule=/etc/udev/rules.d/70-framework-dots-fan.rules
inrule=/etc/udev/rules.d/70-framework-dots-uinput.rules
chrule=/etc/udev/rules.d/70-framework-dots-charge.rules
chmod_conf=/etc/modprobe.d/70-framework-dots-charge.conf     # older versions forced the kernel's limit on a Framework; now removed
tprule=/etc/udev/rules.d/70-framework-dots-touchpad.rules
dry="${FD_EXTRAS_DRY:-}"
do_() { if [ -n "$dry" ]; then echo "would run: $*"; else "$@"; fi; }

pm=""; for p in pacman dnf zypper apt-get; do if command -v "$p" >/dev/null 2>&1; then pm=$p; break; fi; done
# Fedora Atomic (Kinoite, Bazzite): /usr is read-only, so packages are layered with rpm-ostree, and are there after a restart
[ ! -e "${FD_OSTREE:-/run/ostree-booted}" ] || ! command -v rpm-ostree >/dev/null 2>&1 || pm=rpm-ostree
# NixOS: packages and rules are part of your configuration, which --nix writes a file for
[ ! -e "${FD_NIXOS:-/etc/NIXOS}" ] || pm=nix
noh264() { rpm -qa --qf "%{NAME} %{VERSION}\n" noopenh264 "libopenh264-*" 2>/dev/null | sed -n "/noopenh264/s/ .*//p" | grep -v -e -devel -e 32bit; }      # the package that is the stand-in
batpath() { local b; for b in /sys/class/power_supply/*; do [ "$(cat "$b/type" 2>/dev/null)" = Battery ] && echo "$b" && return; done; }
framework() { [ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)" = Framework ] && modinfo cros_charge_control >/dev/null 2>&1; }
tpnode() { local u; for u in /sys/class/hidraw/hidraw*/device/uevent; do grep -qs 'PIXA3854' "$u" && echo "/dev/$(basename "$(dirname "$(dirname "$u")")")" && return; done; }
fanpath() { local h; for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name" 2>/dev/null)" = cros_ec ] && [ -e "$h/pwm1" ] && echo "$h" && return; done; }

# ---- what's missing (as yourself) ----
if [ "${1:-}" = --check ]; then
  if [ -n "${FD_EXTRAS_MISSING+x}" ]; then echo "$FD_EXTRAS_MISSING"; exit 0; fi
  m=""
  if [ -n "$pm" ]; then
    # what has no package here is built instead
    d="" s=""
    command -v wl-copy >/dev/null || d=1
    command -v ydotool >/dev/null || case "$pm" in apt-get) if apt-cache show ydotool >/dev/null 2>&1; then d=1; else s=1; fi ;; *) d=1 ;; esac
    command -v whisper-cli >/dev/null || case "$pm" in dnf|rpm-ostree) s=1 ;; apt-get) if apt-cache show whisper.cpp >/dev/null 2>&1; then d=1; else s=1; fi ;; zypper) if zypper -q se -x whisper-cpp >/dev/null 2>&1; then d=1; else s=1; fi ;; *) d=1 ;; esac
    m="$m${d:+ dictation}${s:+ speech}"
  fi
  [ ! -e /dev/uinput ] || [ -w /dev/uinput ] || m="$m typing"
  f="$(fanpath)"; [ -z "$f" ] || [ -w "$f/pwm1" ] || m="$m fan"
  t="$(tpnode)"; [ -z "$t" ] || { [ -r "$t" ] && [ -w "$t" ]; } || m="$m touchpad"
  b="$(batpath)"
  if [ -n "$b" ]; then
    # (a Framework laptop's controller ignores the kernel's limit: the firmware setup has its own, so nothing to set up)
    if [ -e "$b/charge_control_end_threshold" ] && ! framework; then [ -w "$b/charge_control_end_threshold" ] || m="$m charge"; fi
    ! framework || { [ ! -e "$chmod_conf" ] && [ ! -e "$chrule" ]; } || m="$m charge"      # an older version's setting to take out
  fi
  if [ -n "$pm" ]; then
    . "$here/common.sh"
    qt_plugin styles/libkvantum.so || m="$m glass"
    qt_plugin '*/org.kde.kwin.aurorae.so' || m="$m titlebars"
    command -v fastfetch >/dev/null || m="$m fastfetch"
    [ -n "$(find_qml)" ] || m="$m qml"
    qt_plugin ../qml/QtWebSockets || m="$m beat"
    [ "$pm" != nix ] || { command -v ffmpeg >/dev/null && command -v ffprobe >/dev/null && qt_plugin ../qml/QtWebEngine; } || m="$m web"
    case "$pm" in dnf|zypper) [ -z "$(noh264)" ] || m="$m mp4" ;; esac
  fi
  echo "${m# }"; exit 0
fi

# ---- the file for NixOS (as yourself) ----
# A file of its own, because a configuration can't set systemPackages twice in one.
# The rules go in a file numbered 70, as here: services.udev.extraRules makes it 99, too late for "uaccess" to do anything.
if [ "${1:-}" = --nix ]; then
  shift; p="" r="" g="$(id -gn)"
  for x in "$@"; do case "$x" in
    dictation) p="$p whisper-cpp ydotool wl-clipboard" ;; glass) p="$p kdePackages.qtstyleplugin-kvantum" ;; titlebars) p="$p kdePackages.aurorae" ;;
    speakers) p="$p easyeffects" ;; fastfetch) p="$p fastfetch" ;; qml) p="$p kdePackages.qtdeclarative" ;; beat) p="$p kdePackages.qtwebsockets" ;;
    web) p="$p kdePackages.qtwebengine ffmpeg" ;;
    typing) r="$r
      KERNEL==\"uinput\", SUBSYSTEM==\"misc\", TAG+=\"uaccess\", OPTIONS+=\"static_node=uinput\"" ;;
    touchpad) r="$r
      SUBSYSTEM==\"hidraw\", KERNELS==\"i2c-PIXA3854:00\", TAG+=\"uaccess\"" ;;
    fan) r="$r
      ACTION==\"add|change\", SUBSYSTEM==\"hwmon\", ATTR{name}==\"cros_ec\", RUN+=\"/bin/sh -c 'chgrp $g /sys%p/pwm1 /sys%p/pwm1_enable && chmod g+w /sys%p/pwm1 /sys%p/pwm1_enable'\"" ;;
    charge) framework || r="$r
      ACTION==\"add|change\", SUBSYSTEM==\"power_supply\", ATTR{type}==\"Battery\", RUN+=\"/bin/sh -c 'chgrp $g /sys%p/charge_control_end_threshold /sys%p/charge_control_start_threshold; chmod g+w /sys%p/charge_control_end_threshold /sys%p/charge_control_start_threshold'\"" ;;
    *) echo "Unknown: $x" >&2; exit 2 ;;
  esac; done
  printf '# Dotware extras, written by Dot Settings\n{ pkgs, ... }:\n{\n'
  [ -z "$p" ] || echo "  environment.systemPackages = with pkgs; [$p ];"
  # so opening Dolphin finds the glass one in ~/.local/bin
  case " $* " in *" glass "*) echo '  environment.localBinInPath = true;' ;; esac
  case " $* " in *" typing "*) echo '  boot.kernelModules = [ "uinput" ];' ;; esac
  [ -z "$r" ] || printf "  services.udev.packages = [ (pkgs.writeTextFile {\n    name = \"dotware-rules\";\n    destination = \"/etc/udev/rules.d/70-dotware.rules\";\n    text = ''%s\n    '';\n  }) ];\n" "$r"
  echo "}"; exit 0
fi

# ---- dictation's programs, built here (as yourself) ----
# One fixed version of each, from its maker's own repository. Fedora Atomic has no compiler, and layering one takes a restart, so
# there it's done in a container of the same Fedora, which is thrown away.
if [ "${1:-}" = --build ]; then
  set -e; state="$HOME/.local/share/framework-dots"; cache="${XDG_CACHE_HOME:-$HOME/.cache}"; mkdir -p "$cache" "$HOME/.local/bin"
  rm -rf "$cache"/dotware-build.*; work="$(mktemp -d "$cache/dotware-build.XXXXXX")"; trap 'rm -rf "$work"' EXIT
  src() { mkdir "$work/$1"; curl -fsSL --connect-timeout 20 --max-time 900 "https://github.com/$2/archive/$3.tar.gz" | tar -xz -C "$work/$1" --strip-components=1; }
  printf 'set -e; cd "$(dirname "$0")"\n' > "$work/make.sh"; made=""
  if ! command -v whisper-cli >/dev/null; then
    echo "Downloading whisper.cpp 1.9.6 ..."; src whisper ggml-org/whisper.cpp 96ec4d9823e9d0211944172da35f9f29134af990; made=" whisper-cli"
    echo 'cmake -S whisper -B whisper/build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DGGML_OPENMP=OFF -DWHISPER_BUILD_TESTS=OFF -DWHISPER_BUILD_SERVER=OFF
nice cmake --build whisper/build --target whisper-cli -j "$(nproc)"; cp whisper/build/bin/whisper-cli .' >> "$work/make.sh"
  fi
  if ! command -v ydotool >/dev/null && [ "$pm" = apt-get ]; then
    echo "Downloading ydotool 1.0.4 ..."; src ydo ReimuNotMoe/ydotool 57ba7d0af525e82da2de0e275d169477f293b197; made="$made ydotool ydotoold"
    printf '%s\n' "cc -O2 -std=gnu99 -DVERSION='\"1.0.4\"' -o ydotool ydo/Client/*.c; cc -O2 -std=gnu99 -DVERSION='\"1.0.4\"' -o ydotoold ydo/Daemon/ydotoold.c" >> "$work/make.sh"
  fi
  [ -n "$made" ] || { echo "Nothing to build: it's all here."; exit 0; }
  echo "Building$made ..."
  if [ "$pm" = rpm-ostree ]; then
    command -v podman >/dev/null || { echo "This needs podman."; exit 1; }
    image="registry.fedoraproject.org/fedora:$(. /etc/os-release; echo "$VERSION_ID" | cut -d. -f1)"; had=1; podman image exists "$image" || had=""
    podman run --rm -v "$work:/w:Z" "$image" sh -c 'dnf -y install cmake gcc-c++ make && bash /w/make.sh' || { [ -n "$had" ] || podman rmi "$image" >/dev/null 2>&1; exit 1; }
    [ -n "$had" ] || podman rmi "$image" >/dev/null 2>&1 || true
  else bash "$work/make.sh"; fi
  for x in $made; do case "$x" in ydotoold) [ -s "$work/$x" ] ;; whisper-cli) "$work/$x" --help >/dev/null 2>&1 ;; *) "$work/$x" help >/dev/null 2>&1 || [ $? -lt 126 ] ;; esac || { echo "$x was built, but doesn't run."; exit 1; }; done
  for x in $made; do install -m 755 "$work/$x" "$HOME/.local/bin/$x"; (cd "$HOME/.local/bin" && sha256sum "$x") >> "$state/built"; done
  echo "Built$made."; exit 0
fi

[ "$(id -u)" = 0 ] || [ -n "$dry" ] || { echo "Run it with sudo, or from Dot Settings."; exit 1; }

if [ "${1:-}" = --remove-rules ]; then
  do_ rm -f "$fanrule" "$inrule" "$chrule" "$chmod_conf" "$tprule"
  do_ udevadm control --reload; do_ udevadm trigger --subsystem-match=hwmon --action=change; do_ udevadm trigger --name-match=uinput --action=change
  do_ udevadm trigger --subsystem-match=hidraw --action=change
  echo "Removed the udev rules."; exit 0
fi

if [ "$pm" = nix ]; then echo "On NixOS these go in your configuration: Dot Settings, Updates, Extras writes the lines."; exit 1; fi
user="" want=""
while [ $# -gt 0 ]; do
  case "$1" in
    --user) user="${2:-}"; shift ;;
    dictation|speech|typing|fan|glass|titlebars|charge|speakers|touchpad|fastfetch|mp4|qml|beat) want="$want $1" ;;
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
    *:clipboard) echo "wl-clipboard" ;;
    pacman:kvantum|dnf:kvantum|rpm-ostree:kvantum) echo "kvantum" ;;
    zypper:kvantum) echo "kvantum-qt6 kvantum-manager" ;;
    apt-get:kvantum) echo "qt6-style-kvantum qt-style-kvantum" ;;
    *:aurorae) echo "aurorae kwin-aurorae aurorae6" ;;      # aurorae6: openSUSE
    *:easyeffects) echo "easyeffects" ;;
    *:fastfetch) echo "fastfetch" ;;
    apt-get:beat) echo "qml6-module-qtwebsockets" ;; dnf:beat|rpm-ostree:beat) echo "qt6-qtwebsockets-devel" ;;      # (Fedora has the part for QML in there)
    zypper:beat) echo "qt6-websockets-imports" ;; *:beat) echo "qt6-websockets" ;;
    apt-get:qml) echo "qml-qt6" ;; zypper:qml) echo "qt6-declarative-tools" ;; pacman:qml) echo "qt6-declarative" ;; *:qml) echo "python3-pyqt6" ;;      # (Fedora: a fifth of what its qml comes with, see framework-dots-qml)
    *:lsp) echo "lsp-plugins-lv2 lsp-plugins" ;;
  esac
}
avail() {
  case "$pm" in
    rpm-ostree) true ;;      # (the names are Fedora's)
    pacman) pacman -Si "$1" ;; dnf) dnf -q info "$1" ;; zypper) zypper -q se -x "$1" ;; apt-get) apt-cache show "$1" ;;
  esac >/dev/null 2>&1
}
pkgs="" none="" nocli=""
# The system's own updater may be at work, often right after logging in: wait up to 3 minutes for it (pacman says so itself, dnf waits).
# Without this, zypper finds nothing at all while it's locked, which looks like a package that doesn't exist
aptwait="-o DPkg::Lock::Timeout=180"
if [ "$pm" = zypper ]; then
  export ZYPP_LOCK_TIMEOUT=180; zypper -nq se -x zypper >/dev/null 2>&1; r=$?
  if [ $r = 7 ]; then export ZYPP_LOCK_TIMEOUT=0; echo "Another program is using the package system (probably looking for updates). Try the extras again in a few minutes."; fi
fi
# apt goes by lists that may be old, empty (a new system) or being replaced just now: fetch them first
aptlists() { local i; for i in 1 2 3 4 5 6; do apt-get -qq update >/dev/null 2>&1 && return; sleep 5; done; echo "The package lists couldn't be refreshed, so the ones already here are used."; }
[ "$pm" != apt-get ] || [ -n "$dry" ] || { echo "Refreshing the package lists ..."; aptlists; }
# Fedora's whisper-cpp has the library only, not the program dictation runs, and brings 6 GB for AMD's graphics chips with it
whisper() { case "$pm" in rpm-ostree) false ;; dnf) dnf -q repoquery -l whisper-cpp 2>/dev/null | grep -q '/bin/whisper-cli$' ;; *) true ;; esac; }
add() { local c; for c in $(cands "$1"); do if avail "$c"; then pkgs="$pkgs $c"; return; fi; done; none="$none $2"; }
if has mp4; then
  h="$(noh264)"
  if case "$pm" in dnf) do_ dnf -y swap noopenh264 openh264 ;; zypper) do_ zypper -n install --from repo-openh264 --allow-vendor-change ${h:-libopenh264-8} ;; *) false ;; esac; then echo "FDX installed openh264"; else echo "The packages didn't install for MP4 videos (see above)."; fi
fi
if has speech; then      # (the building itself is --build's, as yourself)
  case "$pm" in dnf|zypper) pkgs=" cmake gcc-c++ make" ;; apt-get) pkgs=" cmake g++ make" ;; esac
fi
if has dictation || has speech || has glass || has titlebars || has speakers || has fastfetch || has qml || has beat; then
  if [ -z "$pm" ]; then echo "No package manager this knows (pacman, dnf, zypper or apt), so no packages were installed."
  else
    if has dictation; then command -v whisper-cli >/dev/null || has speech || if whisper; then add whisper whisper.cpp; else nocli=1; fi; command -v ydotool >/dev/null || { [ "$pm" = apt-get ] && has speech && ! avail ydotool; } || add ydotool ydotool; command -v wl-copy >/dev/null || add clipboard wl-clipboard; fi
    if has glass; then add kvantum Kvantum; fi
    if has titlebars; then add aurorae Aurorae; fi
    if has beat; then add beat "Qt WebSockets"; fi
    if has qml; then add qml "Qt's qml program"; fi
    if has fastfetch; then add fastfetch fastfetch; fi
    if has speakers; then
      command -v easyeffects >/dev/null || add easyeffects EasyEffects
      [ -n "$(ls -d /usr/lib/lv2/lsp-plugins*.lv2 /usr/lib64/lv2/lsp-plugins*.lv2 /usr/lib/*-linux-gnu/lv2/lsp-plugins*.lv2 2>/dev/null)" ] || add lsp "LSP plugins"
    fi
    [ -z "$none" ] || echo "Not available from this system's packages:$none. Everything else goes ahead."
    [ -z "$nocli" ] || echo "Dictation also needs whisper-cli, which this system doesn't have as a package: Dot Settings can build it for you, in Updates under Extras."
    if [ -n "$pkgs" ] && [ "$pm" = rpm-ostree ]; then
      echo "Installing:$pkgs"
      if do_ rpm-ostree install -y --idempotent --allow-inactive $pkgs; then echo "FDX installed$pkgs"; echo "FDX restart"; echo "Restart the computer to finish the extras."
      else echo "The packages didn't install (see above)."; fi
    elif [ -n "$pkgs" ]; then
      echo "Installing:$pkgs"
      case "$pm" in
        pacman) do_ pacman -S --needed --noconfirm $pkgs ;;
        dnf) do_ dnf install -y $pkgs ;;
        zypper) do_ zypper -n install $pkgs ;;
        apt-get) do_ apt-get $aptwait install -y $pkgs || { aptlists; do_ apt-get $aptwait install -y $pkgs; } ;;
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

# An older Dotware turned the kernel's charge limit on for a Framework laptop, whose controller ignores it (it even kept
# the firmware setup's limit from working). Any run as root takes that back out.
if framework && { [ -e "$chmod_conf" ] || [ -e "$chrule" ]; }; then
  echo "Taking out the old charge limit setting (the firmware setup has the one that works) ..."
  do_ rm -f "$chmod_conf" "$chrule"; do_ modprobe -r cros_charge_control 2>/dev/null; do_ udevadm control --reload
fi

# ---- charge: your group may write the battery's charge limit, so the battery pop-up can set it ----
if has charge && ! framework; then
  group="$(id -gn "$user")"
  echo "Letting you set the battery's charge limit ..."
  if [ -n "$dry" ]; then echo "would write $chrule (group $group)"
  else
    printf '# Dotware: your group may set the battery charge limit (battery pop-up)\nACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", RUN+="/bin/sh -c '"'"'chgrp %s /sys%%p/charge_control_end_threshold /sys%%p/charge_control_start_threshold; chmod g+w /sys%%p/charge_control_end_threshold /sys%%p/charge_control_start_threshold; true'"'"'"\n' "$group" > "$chrule"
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
