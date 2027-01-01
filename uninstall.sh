#!/usr/bin/env bash
# Removes Dotware and puts back the settings it changed. It asks for your password only to take out the udev rules
# the extras added, if there are any.
#   ./uninstall.sh          asks first, in a window (or in the terminal, if it can't open one)
#   ./uninstall.sh --text   asks in the terminal
#   ./uninstall.sh --yes    no questions (leaves the rules that need your password; add --rules to take them out too)
#   ./uninstall.sh --anyway also when Plasma isn't running (its bar, dock and widgets then stay in Plasma's settings, as empty places)
# Settings you have changed yourself since installing are left alone.
set -uo pipefail

yes=0 text="" askrules="" anyway=""
while [ $# -gt 0 ]; do
  case "$1" in -y|--yes) yes=1 ;; --text) text=y ;; --rules) askrules=y ;; --anyway) anyway=y ;; -h|--help) sed -n '2,8s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 0 ;; *) echo "Unknown option: $1"; exit 2 ;; esac
  shift
done
[ "$(id -u)" -ne 0 ] || { echo "Run this as yourself, not with sudo."; exit 1; }
command -v kwriteconfig6 >/dev/null || { echo "Missing 'kwriteconfig6', which comes with Plasma 6. Nothing was changed."; exit 1; }
[ -n "${HOME:-}" ] && [ -d "$HOME" ] || { echo "Can't find your home folder."; exit 1; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -f "$here/common.sh" ] || { echo "common.sh is missing: it belongs next to this file. Nothing was changed."; exit 1; }
. "$here/common.sh"      # what this shares with install.sh
if [ ! -d "$state" ] && [ ! -d "$S/icons/nothing-dots" ]; then echo "Dotware doesn't seem to be installed. Nothing was changed."; exit 0; fi
# Only Plasma itself can take off the bar, dock and widgets
if [ -z "${FD_TEST:-}" ] && [ -z "$anyway" ]; then
  case "$(plasma 'print("FDOK")' || true)" in *FDOK*) ;; *) shell_ready || { echo "Plasma isn't answering, so the bar, dock and widgets can't be taken off. Nothing was changed. Log in to Plasma and run this again, or add --anyway to remove the rest without it."; exit 1; } ;; esac
fi
qml=""; [ "$yes" = 1 ] || [ -n "$text" ] || [ ! -f "$here/installer/Install.qml" ] || qml="$(qml_program)"
if [ "$yes" = 0 ] && [ -z "$qml" ] && [ ! -t 0 ] && [ -z "${FD_ANSWERS:-}" ]; then echo "Run it in a terminal, or add --yes."; exit 1; fi

ask() {
  local a
  [ "$yes" = 0 ] || { [ "$2" = y ]; return; }
  while :; do
    if [ "$2" = y ]; then printf '%s [Y/n] ' "$1"; else printf '%s [y/N] ' "$1"; fi
    read -r a || { echo; echo "No answer, so nothing more was done."; exit 1; }
    case "${a:-$2}" in [Yy]*) return 0 ;; [Nn]*) return 1 ;; *) echo "Please type y or n." ;; esac
  done
}
# Settings from before the theme: saved by the installer, or the oldest backup from its first version
orig="$state/original"
if [ ! -d "$orig" ]; then orig="$(find "$S" -maxdepth 1 -type d -name 'framework-dots-backup-*' 2>/dev/null | sort | head -1)"; fi

cat <<'T'

  Remove Dotware

  This removes the theme, its widgets, and the bar and dock it added, and puts back
  the settings it changed. Anything you have changed yourself since then stays.

T
[ -n "$orig" ] || echo "  Your old settings weren't found, so KDE's defaults will be used."
rules=""; for r in $RULES; do [ ! -e "$r" ] || rules="$rules $r"; done
rmrules=0; if [ -n "$rules" ] && [ "$askrules" = y ]; then rmrules=1; fi
# what the installer took off, if anything
had=""; ! grep -qs '\[PlasmaViews' "$state"/old-panels/*.json || had="old panel"; ! grep -qs '"widgets": \[$' "$state"/old-panels/*.json || had="${had:+$had and }desktop widgets"
[ -n "$had" ] || had="old panel"
window() {      # what goes and what comes back, over a picture of the desktop as it is now
  local s a
  s="$("$HOME/.local/bin/framework-dots-settings" get 2>/dev/null)"
  v() { sed -n "s/^$1=//p" <<< "$s" | head -1; }
  gdir="$(mktemp -d)"
  a="$(plasma 'var o = "FDN"; function has(cs, t) { return cs.some(function(c) { return c.widgets("local." + t).length > 0 }) }
    if (has(panels(), "dotdesktops")) o += " bar"; if (has(panels(), "dotlauncher")) o += " dock";
    panels().forEach(function(p) { if (p.widgets("local.dotdesktops").length && p.location == "bottom") o += " barbottom"; if (p.widgets("local.dotlauncher").length) o += " dockat:" + p.location });
    [["dotkeys", "shortcuts"], ["dotsysmon", "meters"], ["dotplaying", "music"], ["dottimer", "timer"], ["claudeusage", "claude"], ["dotbatterypercent", "battery"]].forEach(function(b) { if (has(panels(), b[0])) o += " b-" + b[1] });
    [["dotboard", "clock"], ["dotmedia", "music"], ["dotweather", "weather"], ["dotcalendar", "calendar"], ["dotnotes", "notes"], ["dotsystem", "system"], ["dotcountdown", "countdown"], ["dotphone", "phone"]]
      .forEach(function(b) { if (has(desktops(), b[0])) o += " w-" + b[1] }); print(o + " .")')"
  { case "$(v wallpaper)" in dots) printf 'wall\t%s\t\n' "$(v wp.Pattern)" ;; picture) printf 'wall\tstill\t\n' ;; *) printf 'wall\tnone\t\n' ;; esac
    printf '%s\t%s\t\n' color "$(v accent)" bstyle "$(v boards)" boards "$(grep -o 'w-[a-z]*' <<< "$a" | sed 's/w-//' | paste -sd, -)"
    [ -z "$rules" ] || printf 'rules\ty\t\n'
    printf 'info.%s\t%s\n' remove y bar "$(grep -c ' bar ' <<< "$a")" dock "$(grep -c ' dock ' <<< "$a")" inbar "$(grep -o 'b-[a-z]*' <<< "$a" | sed 's/b-//' | paste -sd, -)" oldpanel "$([ -d "$state/old-panels" ] && echo "$had")" barbottom "$(grep -c ' barbottom' <<< "$a")" dockat "$(grep -o 'dockat:[a-z]*' <<< "$a" | head -1 | cut -d: -f2)" old "$([ -n "$orig" ] && echo y)"; } | tr '[:upper:]' '[:lower:]' > "$gdir/choices"
  window_open "$qml" || return 1
  echo "  It's in the window that just opened. To do it here instead, press Ctrl+C and add --text."
  trap 'kill "$gpid" 2>/dev/null; window_gone' EXIT
  while [ ! -s "$gdir/answer" ]; do kill -0 "$gpid" 2>/dev/null || break; sleep 0.2; done
  a="$(cat "$gdir/answer" 2>/dev/null)"
  case "$a" in go|"go "*) ;; *) echo "Nothing was changed."; exit 0 ;; esac
  yes=1; case " $a " in *" rules=y "*) rmrules=1 ;; esac
  trap '' HUP; : > "$gdir/log"; exec > >(tee -a "$gdir/log") 2>&1
  trap 'step "done" ""; wait "$gpid" 2>/dev/null; window_gone' EXIT
}
if [ -n "$qml" ] && ! window; then qml=""; [ -t 0 ] || { echo "Run it in a terminal, or add --yes."; exit 1; }; fi
[ -n "$qml" ] || ask "Remove it now?" n || [ "$yes" = 1 ] || { echo "Nothing was changed."; exit 0; }
if [ -n "$rules" ] && [ "$yes" = 0 ] && ask "Also take out the system rules that let dictation type and start the fan, set the charge limit and the touchpad? (asks for your password)" y; then rmrules=1; fi

step 5 "Saving a copy of how it is now"
# Put the screen back to its fastest if "60 Hz on battery" had lowered it
if [ -e "$state/power-hz" ] && [ -x "$HOME/.local/bin/framework-dots-settings" ]; then
  "$HOME/.local/bin/framework-dots-settings" set hz60 off >/dev/null 2>&1 || true
fi
# The display scaling too, if "Size" had raised it
if [ -e "$state/size.json" ] && [ -x "$HOME/.local/bin/framework-dots-settings" ]; then
  "$HOME/.local/bin/framework-dots-settings" set size normal >/dev/null 2>&1 || true
fi
# Switching between light and dark by itself is Plasma's own setting, so put that and its times back
if [ -e "$state/mode-auto" ] && [ -x "$HOME/.local/bin/framework-dots-settings" ]; then
  "$HOME/.local/bin/framework-dots-settings" set mode.auto off >/dev/null 2>&1 || true
fi
# A charge limit you set stays in the battery after the rest is gone, so take it off first
if [ -s "$C/framework-dots/charge" ] && [ -x "$HOME/.local/bin/framework-dots-settings" ]; then
  "$HOME/.local/bin/framework-dots-settings" set charge off >/dev/null 2>&1 && echo "Took off the battery charge limit." || true
fi

# A copy of how things are now, in case something needs to be looked up later
bak="$S/framework-dots-backup-$(date +%Y%m%d-%H%M%S)-uninstall"; mkdir -p "$bak" || exit 1
for f in kdeglobals kwinrc breezerc dolphinrc ksplashrc plasmarc kcminputrc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc; do [ ! -e "$C/$f" ] || cp -a "$C/$f" "$bak/"; done

# Apps switched off in Dot Settings: a theme of yours is left in place
if [ -d "$state/match" ]; then
  [ ! -x "$HOME/.local/bin/framework-dots-settings" ] || "$HOME/.local/bin/framework-dots-settings" match-clean || true
  cp -a "$state/match" "$bak/match"
fi

# A wallpaper that's only for on battery or with a monitor: the usual one comes back first, as that's what the rest goes by
when="$C/framework-dots/wallpaper-when.json"
if [ -e "$when" ] || [ -e "$state/wallpaper-when-on.json" ]; then
  [ ! -e "$when" ] || cp -a "$when" "$bak/"
  for x in battery monitor; do "$HOME/.local/bin/framework-dots-settings" set wallpaper.$x off >/dev/null 2>&1 || true; done
  rm -f "$when"
fi

# Back to the original files, so everything below recognises them
rm -f "$C/framework-dots/logo"
if [ -x "$HOME/.local/bin/framework-dots-accent" ]; then "$HOME/.local/bin/framework-dots-accent" reset --files-only --quiet; fi
if [ -d "$C/framework-dots/looks" ]; then mv "$C/framework-dots/looks" "$bak/looks"; fi     # the looks you saved
if [ -e "$C/framework-dots/look-rules.json" ]; then mv "$C/framework-dots/look-rules.json" "$bak/"; fi     # and when they switch
for f in "$C"/framework-dots/look-wallpapers.json*; do [ ! -e "$f" ] || mv "$f" "$bak/"; done     # the wallpaper each look remembers
for f in "$C"/framework-dots/wallpaper-favourites.json*; do [ ! -e "$f" ] || mv "$f" "$bak/"; done     # your favourite wallpapers
for f in "$C"/framework-dots/wallpaper-playlists.json*; do [ ! -e "$f" ] || mv "$f" "$bak/"; done      # and your playlists of them
for f in "$C"/framework-dots/wallpaper-files.json*; do [ ! -e "$f" ] || mv "$f" "$bak/"; done      # the ones you added yourself
for f in "$C"/framework-dots/wallpaper-settings.json*; do [ ! -e "$f" ] || mv "$f" "$bak/"; done      # and what each one was set to
rm -f "$C/framework-dots/shuffle" "$C/framework-dots/shuffle-min" "$C/framework-dots/picker-sort"
for f in wallpaper-options wallpaper-modes.json; do [ ! -e "$state/$f" ] || mv "$state/$f" "$bak/"; done     # web pages' and scenes' own settings, and the day and night wallpapers
if [ -e "$state/backup-before.json" ]; then mv "$state/backup-before.json" "$bak/"; fi     # how things were before loading a backup
if [ -d "$state/contacts" ]; then mv "$state/contacts" "$bak/contacts"; fi     # contacts you exported from your phone
rm -f "$C/framework-dots/accent" "$C/framework-dots/dictate" "$C/framework-dots/touchpad"; rmdir "$C/framework-dots" 2>/dev/null

ours_cs() { case "$1" in FrameworkGraphite|FrameworkGraphiteLight) return 0 ;; esac; return 1; }
if [ -z "${FD_TEST:-}" ]; then
  # ---- the panels the installer took off, if you had it do that: first, so the rest below covers them too ----
  if [ -d "$state/old-panels" ]; then
    step 15 "Putting your $had back"
    if panels_do back; then echo "Put your $had back."; else echo "Couldn't put your $had back."; cp -a "$state/old-panels" "$bak/"; fi
    shell_ready || true; sleep 3
  fi
  step 35 "Taking off the bar, dock and widgets"
  # ---- wallpaper: only if it's still one of ours ----
  js='var old = {};'
  if [ -f "$state/wallpaper" ]; then
    while IFS='|' read -r _ id plug img _; do
      case "$id$plug" in *[!A-Za-z0-9._-]*|"") continue ;; esac
      img="${img//\\/\\\\}"; img="${img//\"/\\\"}"; js="$js old[$id] = [\"$plug\", \"$img\"];"
    done < "$state/wallpaper"
  fi
  plasma "$js"' desktops().forEach(function(d) { var g = ["Wallpaper", "org.kde.image", "General"]; d.currentConfigGroup = g; var img = String(d.readConfig("Image") || "");
    var mine = d.wallpaperPlugin == "framework.dots.wallpaper" || d.wallpaperPlugin == "org.kde.image" && /Pictures\/Wallpapers\/(dot-matrix-blackhole(-light)?|framework-logo-dots|graphite-orange-dots)\.png$/.test(img);
    if (!mine) return;
    var o = old[d.id]; if (o && o[0] == "framework.dots.wallpaper") o = null;
    if (o && o[0] == "org.kde.image" && /Pictures\/Wallpapers\/(dot-matrix-blackhole|framework-logo-dots|graphite-orange-dots)/.test(o[1])) o = null;
    d.wallpaperPlugin = o ? o[0] : "org.kde.image"; d.currentConfigGroup = ["Wallpaper", d.wallpaperPlugin, "General"];
    if (!o || o[0] == "org.kde.image") d.writeConfig("Image", o ? o[1] : ""); d.reloadConfig() })' >/dev/null
  # ---- the tray's network icon: KDE's own back where Dot Network replaced it ----
  back="$(sed 's/^FDT//' "$state/tray-network" 2>/dev/null | tr -cs '0-9' ',' | sed 's/^,*//; s/,*$//')"
  plasma "$INNER; var back = [$back];"' panels().forEach(function(p) { p.widgets("org.kde.plasma.systemtray").forEach(function(w) {
    var t = inner(w), e = t.readConfig("extraItems") || []; if (typeof e === "string") e = e ? e.split(",") : [];
    if (e.indexOf("local.dotnetwork") < 0 && e.indexOf("local.dotdictate") < 0 && back.indexOf(w.id) < 0) return;
    e = e.filter(function(x) { return x !== "local.dotnetwork" && x !== "local.dotdictate" }); if (back.indexOf(w.id) >= 0 && e.indexOf("org.kde.plasma.networkmanagement") < 0) e.push("org.kde.plasma.networkmanagement");
    t.writeConfig("extraItems", e); t.reloadConfig() }) })' >/dev/null
  # ---- bar, dock and widgets ----
  # KDE's app menu back wherever ours is, in the same place and with the same shortcut
  plasma 'panels().forEach(function(p) { p.widgets("local.dotmenu").forEach(function(w) { var i = w.index, key = w.globalShortcut; w.globalShortcut = ""; w.remove();
    var n = p.addWidget("org.kde.plasma.kickoff"); n.index = i; if (key) n.globalShortcut = key }) })' >/dev/null
  # first free Alt+Space from the launcher, so KRunner can have it back
  plasma 'panels().forEach(function(p) { p.widgets("local.dotlauncher").forEach(function(w) { if (w.globalShortcut == "Alt+Space") w.globalShortcut = "" }) })' >/dev/null
  ids="$(tr -cs '0-9' ',' < "$state/panels" 2>/dev/null | sed 's/^,*//; s/,*$//')"
  plasma "var ids = [$ids];"' var mine = ['"$(printf '"%s",' $WIDGETS)"'].map(function(x) { return "local." + x });
    function clear(c) { mine.forEach(function(t) { c.widgets(t).forEach(function(w) { w.remove() }) }) }
    panels().forEach(function(p) {
      var bar = p.widgets("local.dotdesktops").length > 0 && p.widgets("local.dotclock").length > 0 && (ids.indexOf(p.id) >= 0 || p.widgets().every(function(w) { return /^local\.|\.(systemtray|panelspacer|marginsseparator)$/.test(w.type) })), dock = ids.indexOf(p.id) >= 0 || (["bottom", "left", "right"].indexOf(p.location) >= 0 && p.widgets("local.dotlauncher").length > 0 && p.widgets().length == 3);
      var types = ["org.kde.plasma.icontasks", "org.kde.plasma.marginsseparator", "org.kde.plasma.kickerdash"];
      // Added by the first installer, which kept no record: match only a dock with exactly our three widgets
      if (!ids.length && p.location == "bottom" && p.widgets().length == 3 && types.every(function(t) { return p.widgets(t).length == 1 }))
        p.widgets("org.kde.plasma.kickerdash").forEach(function(w) { w.currentConfigGroup = ["General"]; if (w.readConfig("customButtonImage") == "view-app-grid-symbolic") dock = true });
      if (bar || dock) p.remove(); else clear(p) });
    desktops().forEach(clear)' >/dev/null
  sleep 2
  case "$(plasma 'print("FDN" + panels().length + ".")' || true)" in *FDN0.*) plasma 'loadTemplate("org.kde.plasma.desktop.defaultPanel")' >/dev/null; echo "Added KDE's standard panel, because there was no other one."; sleep 2 ;; esac
  # (one by one: a name that isn't there makes systemctl leave the others running)
  for u in framework-dots-mode.path framework-dots-mode.service framework-dots-dictate.service framework-dots-beat.socket framework-dots-beat.service framework-dots-wallaccent.path framework-dots-wallaccent.service framework-dots-looks.timer framework-dots-shuffle.timer framework-dots-doctor.timer framework-dots-doctor.service framework-dots-safe.service framework-dots-ydotoold.service; do
    systemctl --user disable --now "$u" >/dev/null 2>&1; done
  busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel unregister ss framework-dots-dictate dictate >/dev/null 2>&1 || true
  if [ -e "$S/applications/framework-dots-next-wallpaper.desktop" ]; then busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel unregister ss framework-dots-next-wallpaper.desktop _launch >/dev/null 2>&1 || true; fi

  # ---- colours and icons ----
  if ours_cs "$(now kdeglobals General ColorScheme || true)"; then
    cs="$(ini "$orig/kdeglobals" General ColorScheme || ini "$orig/kdedefaults/kdeglobals" General ColorScheme || true)"; if [ -z "$cs" ] || ours_cs "$cs"; then cs=BreezeLight; fi
    plasma-apply-colorscheme "$cs" >/dev/null 2>&1 || plasma-apply-colorscheme BreezeLight >/dev/null 2>&1
  fi
  case "$(now kdeglobals Icons Theme || true)" in nothing-dots*)
    ic="$(ini "$orig/kdeglobals" Icons Theme || ini "$orig/kdedefaults/kdeglobals" Icons Theme || true)"; case "$ic" in ""|nothing-dots*) ic=breeze ;; esac
    ci="$(find /usr/lib /usr/lib64 /usr/libexec -name plasma-changeicons 2>/dev/null | head -1)"
    if [ -n "$ci" ]; then "$ci" "$ic" >/dev/null 2>&1; else kwriteconfig6 --file kdeglobals --group Icons --key Theme "$ic"; fi ;;
  esac
fi

if [ "$(now kcminputrc Mouse cursorTheme || true)" = framework-dots ]; then
  cu="$(ini "$orig/kcminputrc" Mouse cursorTheme || ini "$orig/kdedefaults/kcminputrc" Mouse cursorTheme || true)"; case "$cu" in ""|framework-dots) cu=breeze_cursors ;; esac
  [ -n "${FD_TEST:-}" ] || plasma-apply-cursortheme "$cu" >/dev/null 2>&1
fi

# ---- Super+T and Edit Tiles: back to KDE's defaults, unless you've changed them since ----
if [ -z "${FD_TEST:-}" ]; then
  if [ -f "$state/terminal-shortcut" ]; then
    term="$(cat "$state/terminal-shortcut")"
    case "$term" in *[!A-Za-z0-9._-]*|"") ;; *)
      if [ "$(ga shortcutKeys as 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}")" = "a(ai) 1 4 268435540 0 0 0" ]; then
        ga setForeignShortcutKeys 'asa(ai)' 4 "$term" _launch "${term%.desktop}" "Launch ${term%.desktop}" 0 >/dev/null
      fi ;;
    esac
  fi
  # Alt+Space: back to KRunner, as it was (only if nothing else has taken it since)
  if [ -f "$state/krunner-keys" ] && [ "$(ga actionList '(ai)' 4 134217760 0 0 0)" = "as 0" ]; then
    k0="$(cat "$state/krunner-keys")"
    case "$k0" in "a(ai) "*) case "${k0#a(ai) }" in *[!0-9\ ]*) ;; *)
      ga setForeignShortcutKeys 'asa(ai)' 4 org.kde.krunner.desktop _launch KRunner KRunner ${k0#a(ai) } >/dev/null ;; esac ;; esac
  fi
  # typing on the desktop: KRunner again
  if [ -f "$C/systemd/user/plasma-krunner.service.d/framework-dots-search.conf" ]; then
    rm -f "$C/systemd/user/plasma-krunner.service.d/framework-dots-search.conf"; rmdir "$C/systemd/user/plasma-krunner.service.d" 2>/dev/null
    systemctl --user daemon-reload >/dev/null 2>&1; systemctl --user stop plasma-krunner.service >/dev/null 2>&1
  fi
  if [ -f "$state/edit-tiles-moved" ] && [ "$(ga shortcutKeys as 4 kwin "Edit Tiles" KWin "Toggle Tiles Editor")" = "a(ai) 1 4 301989972 0 0 0" ] && [ "$(ga actionList '(ai)' 4 268435540 0 0 0)" = "as 0" ]; then
    ga setForeignShortcutKeys 'asa(ai)' 4 kwin "Edit Tiles" KWin "Toggle Tiles Editor" 1 4 268435540 0 0 0 >/dev/null
  fi
fi

# ---- settings (the list is in common.sh) ----
step 55 "Putting your settings back"
# file, group, key, then the value or values the theme uses
back() {
  local f="$1" g="$2" key="$3" cur old x y; shift 3
  cur="$(now "$f" "$g" "$key")" || return 0
  for x in "$@"; do
    [ "$cur" = "$x" ] || continue
    if old="$(ini "$orig/$f" "$g" "$key")"; then
      for y in "$@"; do if [ "$old" = "$y" ]; then case "$y" in *framework.dots*|*framework-dots*|breeze-rounded-dock*|nothing-dots*|FrameworkGraphite*) old="" ;; esac; fi; done
    else old=""; fi
    if [ -n "$old" ]; then kwriteconfig6 --notify --file "$f" --group "$g" --key "$key" "$old"      # (KDE passes a new font on to GTK apps only if it's told)
    else
      kwriteconfig6 --notify --file "$f" --group "$g" --key "$key" --delete
      # KDE can leave a "deleted" marker that would hide its own default
      [ ! -f "$C/$f" ] || sed -i --follow-symlinks "/^$key\[\\\$d\]\$/d" "$C/$f"
    fi
    return 0
  done
}
each_setting back
back kdeglobals General ColorScheme FrameworkGraphite FrameworkGraphiteLight; back kdeglobals Icons Theme nothing-dots nothing-dots-light
if ! ini "$C/ksplashrc" KSplash Theme >/dev/null; then back ksplashrc KSplash Engine KSplashQML; fi
# our animations, and KDE's own back in their place: its default one, and any other you had on
for x in $ANIMATIONS; do
  [ "$(ini "$C/kwinrc" Plugins framework_dots_${x}Enabled || true)" = true ] || continue
  [ -n "${FD_TEST:-}" ] || fx unloadEffect framework_dots_$x
  first=1
  for y in $(kde_fx $x); do
    back kwinrc Plugins ${y}Enabled false
    on="$(ini "$C/kwinrc" Plugins ${y}Enabled || true)"
    if [ -z "${FD_TEST:-}" ] && { [ "$on" = true ] || { [ $first = 1 ] && [ "$on" != false ]; }; }; then fx loadEffect $y; fi
    first=0
  done
done
for x in $ANIMATIONS; do back kwinrc Plugins framework_dots_${x}Enabled true false; done
back kwinrc TabBox LayoutName framework_dots
back kcminputrc Mouse cursorTheme framework-dots
g=org.kde.kdecoration2
case "$(now kwinrc $g theme || true)" in __aurorae__svg__framework-dots*)
  back kwinrc $g library org.kde.kwin.aurorae org.kde.kwin.aurorae.v2; back kwinrc $g BorderSize Tiny; back kwinrc $g BorderSizeAuto false
  back kwinrc $g theme __aurorae__svg__framework-dots __aurorae__svg__framework-dots-light ;;
esac
# Switching light/dark mode makes KDE keep its own copy of the theme's choices
T='=(framework\.dots\.(light\.)?desktop|breeze-rounded-dock(-light)?|nothing-dots(-light)?|FrameworkGraphite(Light)?|__aurorae__svg__framework-dots(-light)?)$'
if grep -rqsE "$T|^framework\.dots\." "$C/kdedefaults" && [ -d "$orig/kdedefaults" ] && ! grep -rqsE "$T|^framework\.dots\." "$orig/kdedefaults"; then
  # (a file of ours that wasn't there before goes)
  for f in "$C"/kdedefaults/*; do if [ -f "$f" ] && [ ! -e "$orig/kdedefaults/$(basename "$f")" ] && grep -qE "$T" "$f"; then rm -f "$f"; fi; done
  cp -a "$orig/kdedefaults/." "$C/kdedefaults/"
elif [ -d "$C/kdedefaults" ]; then
  for f in "$C"/kdedefaults/*; do
    [ -f "$f" ] || continue
    if [ "$(basename "$f")" = package ]; then
      if grep -qE '^framework\.dots\.' "$f"; then lf="$(ini "$orig/kdeglobals" KDE LookAndFeelPackage || true)"; case "$lf" in ""|framework.dots.*) lf=org.kde.breeze.desktop ;; esac; printf '%s' "$lf" > "$f"; fi
    elif grep -qE "$T" "$f"; then sed -i -E "/$T/d; /^library=org\.kde\.kwin\.aurorae(\.v2)?\$/d" "$f"
    fi
  done
fi
# While our theme was still among those, KWin may have written its name for our title bars' library again
[ -n "${FD_TEST:-}" ] || sleep 1
case "$(now kwinrc $g theme || true)" in __aurorae__*) ;; *) back kwinrc $g library org.kde.kwin.aurorae org.kde.kwin.aurorae.v2 ;; esac

# ---- files ----
step 75 "Removing files"
if ! matches kitty; then :
elif [ -e "$state/kitty.conf.ours" ]; then
  if cmp -s "$state/kitty.conf.ours" "$C/kitty/kitty.conf"; then
    rm -f "$C/kitty/kitty.conf"; if [ -e "$orig/kitty/kitty.conf" ] && ! cmp -s "$orig/kitty/kitty.conf" "$state/kitty.conf.ours"; then cp -a "$orig/kitty/kitty.conf" "$C/kitty/kitty.conf"; fi
  else echo "Left kitty.conf alone, because you've edited it."; fi
else
  case "$(sha256sum "$C/kitty/kitty.conf" 2>/dev/null | cut -d' ' -f1)" in
    "$OLD_KITTY")
      rm -f "$C/kitty/kitty.conf"; if [ -e "$orig/kitty/kitty.conf" ]; then cp -a "$orig/kitty/kitty.conf" "$C/kitty/kitty.conf"; fi ;;
  esac
fi
for f in "$state"/*-theme.auto.conf; do if [ -e "$f" ] && cmp -s "$f" "$C/kitty/$(basename "$f")"; then rm -f "$C/kitty/$(basename "$f")"; fi; done
for w in $WIDGETS; do rm -rf "$S/plasma/plasmoids/local.$w"; done
if [ -L "$HOME/.icons/framework-dots" ]; then rm -f "$HOME/.icons/framework-dots"; rmdir "$HOME/.icons" 2>/dev/null; fi
rm -rf "$S/plasma/wallpapers/framework.dots.wallpaper"
rm -rf "$S/icons/framework-dots" "$S/icons/nothing-dots" "$S/icons/nothing-dots-light" "$S/plasma/desktoptheme/breeze-rounded-dock" "$S/plasma/desktoptheme/breeze-rounded-dock-light"
rm -rf "$S/plasma/look-and-feel/$D" "$S/plasma/look-and-feel/$L" "$S/fonts/fd-dots" "$S/fonts/newsreader" "$S/plasma-qml/org/kde/plasma/workspace/osd"
rm -f "$S/icons/hicolor/scalable/apps"/framework-logo-dots*.svg "$S/icons/hicolor/scalable/apps/dotware.svg"
rmdir -p "$S/plasma-qml/org/kde/plasma/workspace" 2>/dev/null
rm -f "$S/color-schemes/FrameworkGraphite.colors" "$S/color-schemes/FrameworkGraphiteLight.colors"
[ -e "$state/keep-space-mono" ] || rm -rf "$S/fonts/space-mono"
if [ -s "$state/pictures.sha256" ]; then
  while read -r h p; do case "$p" in Pictures/Wallpapers/*) if [ "$(sha256sum "$HOME/$p" 2>/dev/null | cut -d' ' -f1)" = "$h" ]; then rm -f "$HOME/$p"; fi ;; esac; done < "$state/pictures.sha256"
fi
rm -f "$S"/applications/framework.dots.install.*.desktop      # a window that was cut off leaves this
rm -f "$C/systemd/user/plasma-plasmashell.service.d/dot-osd.conf" "$C/systemd/user/plasma-plasmashell.service.d/dot-web.conf" "$C/systemd/user/plasma-plasmashell.service.d/dot-safe.conf" "$C"/systemd/user/framework-dots-mode.path "$C"/systemd/user/framework-dots-mode.service "$C/systemd/user/framework-dots-dictate.service" "$C/systemd/user/framework-dots-beat.socket" "$C/systemd/user/framework-dots-beat.service" "$C/systemd/user/framework-dots-wallaccent.path" "$C/systemd/user/framework-dots-wallaccent.service" "$C/systemd/user/framework-dots-looks.service" "$C/systemd/user/framework-dots-looks.timer" "$C/systemd/user/framework-dots-shuffle.service" "$C/systemd/user/framework-dots-shuffle.timer" "$C/systemd/user/framework-dots-doctor.service" "$C/systemd/user/framework-dots-doctor.timer" "$C/systemd/user/framework-dots-safe.service"
rmdir "$C/systemd/user/plasma-plasmashell.service.d" 2>/dev/null
rm -f "$S/systemd/timers/stamp-framework-dots-doctor.timer"      # when systemd last ran the weekly check
for x in glow gaps swipe; do
  [ -e "$S/kwin/scripts/framework_dots_$x" ] || continue
  kwriteconfig6 --file "$C/kwinrc" --group Plugins --key framework_dots_${x}Enabled --delete 2>/dev/null || true
  [ -n "${FD_TEST:-}" ] || busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s framework_dots_$x >/dev/null 2>&1 || true
  [ -n "${FD_TEST:-}" ] || [ $x != swipe ] || busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel unregister ss kwin framework_dots_swipe >/dev/null 2>&1 || true
  rm -rf "$S/kwin/scripts/framework_dots_$x"
done
# Dot Settings' glow rate and gap size
kwriteconfig6 --file "$C/kwinrc" --group Script-framework_dots_glow --key Fps --delete 2>/dev/null || true
kwriteconfig6 --file "$C/kwinrc" --group Script-framework_dots_glow --key Beat --delete 2>/dev/null || true
kwriteconfig6 --file "$C/kwinrc" --group Script-framework_dots_glow --key Resize --delete 2>/dev/null || true
kwriteconfig6 --file "$C/kwinrc" --group Script-framework_dots_gaps --key Gap --delete 2>/dev/null || true
[ -n "${FD_TEST:-}" ] || busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects unloadEffect s framework_dots_focusdim >/dev/null 2>&1 || true
kwriteconfig6 --file "$C/kwinrc" --group Plugins --key framework_dots_focusdimEnabled --delete 2>/dev/null || true
kwriteconfig6 --file "$C/kwinrc" --group Effect-framework_dots_focusdim --key Active --delete 2>/dev/null || true
rm -rf "$S/kwin/effects/framework_dots_focusdim"
rm -rf "$S/kwin/effects/framework_dots_dissolve" "$S/kwin/effects/framework_dots_minimize" "$S/kwin/effects/framework_dots_desktops" "$S/kwin/effects/framework_dots_maximize" "$S/kwin/tabbox/framework_dots"
rm -f "$S/org.kde.syntax-highlighting/themes/framework-dots.theme" "$S/org.kde.syntax-highlighting/themes/framework-dots-light.theme"
# shellcheck disable=SC2088  # git expands the ~ itself
if command -v git >/dev/null; then git config --global --fixed-value --unset-all include.path '~/.config/delta/framework-dots.gitconfig' 2>/dev/null; fi
# Alacritty: take our import line back out (or the file, if we made it), and Konsole's default if we set it
if [ -f "$state/alacritty" ]; then
  a="$C/alacritty/alacritty.toml"
  if [ "$(cat "$state/alacritty")" = created ] && [ "$(grep -cv '^\[general\]$\|framework-dots.toml' "$a" 2>/dev/null)" = 0 ]; then rm -f "$a"; else sed -i --follow-symlinks '/framework-dots.toml"\] #framework-dots$/d; /^import = \["~\/.config\/alacritty\/framework-dots.toml"\]$/d; s/\(, \)\?"~\/.config\/alacritty\/framework-dots.toml"//' "$a" 2>/dev/null; fi
fi
rm -f "$C/alacritty/framework-dots.toml"; rmdir "$C/alacritty" 2>/dev/null
# Glass Dolphin: the Kvantum style, Dolphin's wrapper and its service override
rm -rf "$C/Kvantum/FrameworkDots" "$C/Kvantum/FrameworkDotsLight"
if [ -f "$state/kvantum" ] && grep -qsx 'theme=FrameworkDots\(Light\)\?' "$C/Kvantum/kvantum.kvconfig"; then rm -f "$C/Kvantum/kvantum.kvconfig"; fi
rmdir "$C/Kvantum" 2>/dev/null
if grep -qs 'Framework Dots: Dolphin opens in the glass' "$HOME/.local/bin/dolphin"; then rm -f "$HOME/.local/bin/dolphin"; fi
rm -f "$C/systemd/user/plasma-dolphin.service.d/framework-dots-kvantum.conf"; rmdir "$C/systemd/user/plasma-dolphin.service.d" 2>/dev/null
# Ghostty: our include line comes back out (or the file, if we made it and it holds nothing else)
if [ -f "$state/ghostty" ]; then
  read -r how g < "$state/ghostty"
  case "$g" in "$C"/ghostty/config|"$C"/ghostty/config.ghostty)
    if [ "$how" = created ] && [ "$(grep -cv '^config-file = ?framework-dots.ghostty$' "$g" 2>/dev/null)" = 0 ]; then rm -f "$g"
    else sed -i --follow-symlinks '/^# Framework Dots (the uninstaller takes these two lines out)$/d; /^config-file = ?framework-dots.ghostty$/d' "$g" 2>/dev/null; fi ;;
  esac
fi
if [ -f "$state/konsole-default" ] && [ "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" = "Framework Dots.profile" ]; then kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile --delete; fi
rm -rf "$S/aurorae/themes/framework-dots" "$S/aurorae/themes/framework-dots-light"
# the dotted window buttons for GTK 4 apps
rm -rf "$C/gtk-4.0/dotware-buttons.css" "$C/gtk-4.0/dotware"; [ ! -f "$C/gtk-4.0/gtk.css" ] || sed -i --follow-symlinks "/@import .dotware-buttons\.css.;/d" "$C/gtk-4.0/gtk.css"
if [ -s "$state/terminal.sha256" ]; then
  while read -r h p; do
    case "$p" in .config/*|.local/bin/*|.local/share/konsole/*) ;; *) continue ;; esac
    if [ "$(put_sum "$HOME/$p")" = "$h" ]; then rm -f "$HOME/$p"; elif [ -e "$HOME/$p" ]; then echo "Left ~/$p alone, because it has changed."; fi
  done < "$state/terminal.sha256"
  # btop rewrites its own settings, so that file usually counts as changed
  [ ! -f "$C/btop/btop.conf" ] || sed -i --follow-symlinks -E 's/^color_theme = "framework-dots(-light)?"$/color_theme = "Default"/' "$C/btop/btop.conf"
  (cd "$S" && rmdir konsole 2>/dev/null); (cd "$C" && rmdir ghostty/themes ghostty alacritty/themes alacritty/framework-dots fastfetch/styles fastfetch fish/functions fish/conf.d fish btop/themes btop cava bat/themes bat delta lazygit eza micro/colorschemes micro nvim/colors nvim 2>/dev/null)
  if command -v bat >/dev/null; then bat cache --build >/dev/null 2>&1; fi
fi
for x in $TOOLS framework-dots-symbols; do rm -f "$HOME/.local/bin/$x"; done
rm -f "$S/applications/framework-dots-next-wallpaper.desktop" "$S/applications/framework-dots-accent.desktop" "$S/applications/framework-dots-settings.desktop" "$S/applications/framework.dots.qml.desktop" "$C/framework-dots/wallpaper-accent"; rmdir "$C/framework-dots" 2>/dev/null
for x in rates symbols bookmarks; do rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/$x.json"; done
rm -f "$HOME/.cache/framework-dots/place" "$HOME/.cache/framework-dots/weather"        # the wallpaper's: where the weather is for, roughly
# Claude Code: the status line comes back out if the installer added it and it's still ours
[ ! -f "$state/claude-statusline" ] || claude_line off
if grep -qs 'claude-usage' "$HOME/.claude/settings.json"; then echo "Note: ~/.claude/settings.json still mentions claude-usage. Remove that statusLine yourself."; fi
# Chromium-based browsers: their own title bar again
if [ -s "$state/chromium" ]; then
  mapfile -t a < "$state/chromium"; r="$(chromium_frame off "${a[@]}")"
  if grep -q '^open' <<< "$r"; then echo "A Chromium-based browser is open, so it keeps the system title bar. Turn it off in its Settings > Appearance."; else echo "Chrome-type browsers draw their own title bar again."; fi
fi
# Firefox-based browsers (Floorp, Firefox…): the theme's files go, your own come back, and our two user.js lines come out. (The setting they turned on
# stays in the browser's own prefs; without the theme's files it does nothing.)
if [ -s "$state/floorp" ]; then
  while read -r d; do
    for f in userChrome.css userContent.css; do
      if grep -qs 'Graphite / orange dot theme' "$d/chrome/$f"; then rm -f "$d/chrome/$f"; fi
      b="$state/floorp-before/$(basename "$d")/$f"; [ ! -e "$b" ] || [ -e "$d/chrome/$f" ] || cp -a "$b" "$d/chrome/$f"
    done
    rmdir "$d/chrome" 2>/dev/null
    if [ -f "$d/user.js" ]; then sed -i --follow-symlinks '/^\/\/ Dotware: lets Floorp read the theme in chrome\//{N;d}' "$d/user.js"; [ -s "$d/user.js" ] || rm -f "$d/user.js"; fi
  done < "$state/floorp"
  echo "Took the browser theme out (restart the browser to see it gone)."
fi
# Framework 13 Pro speakers: the preset, and the autoload and autostart files only if they're still ours. EasyEffects stays.
if [ -s "$state/speakers" ]; then
  while read -r kind f; do
    case "$kind" in
      preset) rm -f -- "$f" ;;
      autoload) if grep -qs '"Dotware FW13 Pro Speakers"' "$f"; then rm -f -- "$f"; fi ;;
      autostart) if grep -qs '^X-Dotware=speakers' "$f"; then rm -f -- "$f"; fi ;;
    esac
  done < "$state/speakers"
  echo "Removed the speaker preset. EasyEffects stays installed; pick another preset in it, or Nothing to turn it off."
fi
# The password extras: the udev rules come out if you said so; packages stay, because other apps may use them
if [ "$rmrules" = 1 ]; then
  step 85 "Taking out the system rules: enter your password when KDE asks"
  if [ -n "$gdir${FD_STEPS:-}" ] && command -v pkexec >/dev/null; then read -r -a sudo_cmd <<< "${FD_PKEXEC:-pkexec}"; else read -r -a sudo_cmd <<< "${FD_SUDO:-sudo}"; fi
  "${sudo_cmd[@]}" sh -c "rm -f $rules; udevadm control --reload" && echo "Took out the udev rules." || echo "The udev rules stay (no password). To take them out:  sudo rm$rules"
elif [ -n "$rules" ]; then echo "The udev rules stay. To take them out:  sudo rm$rules"; fi
pk=""; [ ! -s "$state/extras-installed" ] || pk="$(sort -u "$state/extras-installed" | tr '\n' ' ')"
nix=""; [ ! -s "$state/extras/waiting" ] || [ ! -e /etc/NIXOS ] || nix=1
fc-cache -f "$S/fonts" 2>/dev/null
rm -rf "$HOME/.cache/claude-usage"
rm -f "$HOME"/.cache/plasma_theme_*.kcache "$HOME/.cache/ksvg-elements"
[ -z "$orig" ] || [ "$orig" != "$state/original" ] || cp -a "$orig" "$bak/original-settings"
# dictation's programs, if Dot Settings built them here and they're still those
[ ! -s "$state/built" ] || while read -r sum f; do [ "$(sha256sum "$HOME/.local/bin/$f" 2>/dev/null | cut -d' ' -f1)" != "$sum" ] || rm -f "$HOME/.local/bin/$f"; done < "$state/built"
rm -rf "$state"
if [ -z "${FD_TEST:-}" ]; then busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1; systemctl --user daemon-reload 2>/dev/null; step 92 "Restarting the taskbar"; shell_do restart; shell_ready || true; fi
echo
echo "Dotware is removed. Log out and back in to finish."
[ -z "$pk" ] || echo "These packages were installed for it and are still there (other apps may use them): $pk"
[ -z "$nix" ] || echo "The extras are in your NixOS configuration: take dotware.nix out of it and rebuild."
echo "Backups were kept in ~/.local/share/framework-dots-backup-… (safe to delete)."
