#!/usr/bin/env bash
# Removes Dotware and puts back the settings it changed. It asks for your password only to take out the udev rules
# the extras added, if there are any.
#   ./uninstall.sh          asks first
#   ./uninstall.sh --yes    no questions (keeps the moving wallpaper app)
# Settings you have changed yourself since installing are left alone.
set -uo pipefail

yes=0
while [ $# -gt 0 ]; do
  case "$1" in -y|--yes) yes=1 ;; -h|--help) sed -n '2,6s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 0 ;; *) echo "Unknown option: $1"; exit 2 ;; esac
  shift
done
[ "$(id -u)" -ne 0 ] || { echo "Run this as yourself, not with sudo."; exit 1; }
command -v kwriteconfig6 >/dev/null || { echo "Missing 'kwriteconfig6', which comes with Plasma 6. Nothing was changed."; exit 1; }
[ -n "${HOME:-}" ] && [ -d "$HOME" ] || { echo "Can't find your home folder."; exit 1; }
S="$HOME/.local/share"; C="$HOME/.config"; state="$S/framework-dots"
if [ ! -d "$state" ] && [ ! -d "$S/icons/nothing-dots" ]; then echo "Dotware doesn't seem to be installed. Nothing was changed."; exit 0; fi
if [ "$yes" = 0 ] && [ ! -t 0 ] && [ -z "${FD_ANSWERS:-}" ]; then echo "Run it in a terminal, or add --yes."; exit 1; fi

ask() {
  local a
  [ "$yes" = 0 ] || { [ "$2" = y ]; return; }
  while :; do
    if [ "$2" = y ]; then printf '%s [Y/n] ' "$1"; else printf '%s [y/N] ' "$1"; fi
    read -r a || { echo; echo "No answer, so nothing more was done."; exit 1; }
    case "${a:-$2}" in [Yy]*) return 0 ;; [Nn]*) return 1 ;; *) echo "Please type y or n." ;; esac
  done
}
plasma() {
  local q
  for q in qdbus6 qdbus-qt6 /usr/lib/qt6/bin/qdbus; do
    if command -v "$q" >/dev/null; then "$q" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" 2>/dev/null; return; fi
  done
  busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1" 2>/dev/null | sed 's/^s "//; s/"$//; s/\\n/ /g'
}
# Reads a key from one file only, ignoring system defaults. Fails if it isn't set there.
ini() {
  [ -f "$1" ] || return 1
  awk -v g="[$2]" -v k="$3=" '$0 == g { f = 1; next } /^\[/ { f = 0 } f && index($0, k) == 1 { print substr($0, length(k) + 1); r = 1; exit } END { exit !r }' "$1"
}

# The value in use: yours, or the copy KDE makes when switching light/dark mode
now() { ini "$C/$1" "$2" "$3" || ini "$C/kdedefaults/$1" "$2" "$3"; }

# Settings from before the theme: saved by the installer, or the oldest backup from its first version
orig="$state/original"
if [ ! -d "$orig" ]; then orig="$(find "$S" -maxdepth 1 -type d -name 'framework-dots-backup-*' 2>/dev/null | sort | head -1)"; fi

cat <<'T'

  Remove Dotware

  This removes the theme, its widgets, and the bar and dock it added, and puts back
  the settings it changed. Anything you have changed yourself since then stays.

T
[ -n "$orig" ] || echo "  Your old settings weren't found, so KDE's defaults will be used."
ask "Remove it now?" n || [ "$yes" = 1 ] || { echo "Nothing was changed."; exit 0; }
ways=0; if [ -e "$state/waywallen" ] && ask "Also remove the Waywallen app and its KDE plugin?" y && [ "$yes" = 0 ]; then ways=1; fi
rules=""; for r in /etc/udev/rules.d/70-framework-dots-fan.rules /etc/udev/rules.d/70-framework-dots-uinput.rules /etc/udev/rules.d/70-framework-dots-charge.rules /etc/modprobe.d/70-framework-dots-charge.conf /etc/udev/rules.d/70-framework-dots-touchpad.rules; do [ ! -e "$r" ] || rules="$rules $r"; done
rmrules=0; if [ -n "$rules" ] && [ "$yes" = 0 ] && ask "Also take out the system rules that let dictation type and start the fan, set the charge limit and the touchpad? (asks for your password)" y; then rmrules=1; fi

# Put the screen back to its fastest if "60 Hz on battery" had lowered it
if [ -e "$state/power-hz" ] && [ -x "$HOME/.local/bin/framework-dots-settings" ]; then
  "$HOME/.local/bin/framework-dots-settings" set hz60 off >/dev/null 2>&1 || true
fi
# A charge limit you set stays in the battery after the rest is gone, so take it off first
if [ -s "$C/framework-dots/charge" ] && [ -x "$HOME/.local/bin/framework-dots-settings" ]; then
  "$HOME/.local/bin/framework-dots-settings" set charge off >/dev/null 2>&1 && echo "Took off the battery charge limit." || true
fi

# A copy of how things are now, in case something needs to be looked up later
bak="$S/framework-dots-backup-$(date +%Y%m%d-%H%M%S)-uninstall"; mkdir -p "$bak" || exit 1
for f in kdeglobals kwinrc breezerc dolphinrc ksplashrc plasmarc kcminputrc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc; do [ ! -e "$C/$f" ] || cp -a "$C/$f" "$bak/"; done

# Back to the original files, so everything below recognises them
if [ -x "$HOME/.local/bin/framework-dots-accent" ]; then "$HOME/.local/bin/framework-dots-accent" reset --files-only --quiet; fi
rm -f "$C/framework-dots/accent" "$C/framework-dots/dictate" "$C/framework-dots/touchpad"; rmdir "$C/framework-dots" 2>/dev/null

ours_cs() { case "$1" in FrameworkGraphite|FrameworkGraphiteLight) return 0 ;; esac; return 1; }
if [ -z "${FD_TEST:-}" ]; then
  # ---- wallpaper: only if it's still one of ours ----
  js='var old = {};'
  if [ -f "$state/wallpaper" ]; then
    while IFS='|' read -r _ id plug img _; do
      case "$id$plug" in *[!A-Za-z0-9._-]*|"") continue ;; esac
      img="${img//\\/\\\\}"; img="${img//\"/\\\"}"; js="$js old[$id] = [\"$plug\", \"$img\"];"
    done < "$state/wallpaper"
  fi
  plasma "$js"' var ways = '"$ways"'; desktops().forEach(function(d) { var g = ["Wallpaper", "org.kde.image", "General"]; d.currentConfigGroup = g; var img = String(d.readConfig("Image") || "");
    var mine = d.wallpaperPlugin == "framework.dots.wallpaper" || d.wallpaperPlugin == "org.kde.image" && /Pictures\/Wallpapers\/(dot-matrix-blackhole(-light)?|framework-logo-dots|graphite-orange-dots)\.png$/.test(img);
    if (!mine && !(ways && d.wallpaperPlugin == "org.waywallen.kde")) return;
    var o = old[d.id]; if (o && (o[0] == "framework.dots.wallpaper" || ways && o[0] == "org.waywallen.kde")) o = null;
    if (o && o[0] == "org.kde.image" && /Pictures\/Wallpapers\/(dot-matrix-blackhole|framework-logo-dots|graphite-orange-dots)/.test(o[1])) o = null;
    d.wallpaperPlugin = o ? o[0] : "org.kde.image"; d.currentConfigGroup = ["Wallpaper", d.wallpaperPlugin, "General"];
    if (!o || o[0] == "org.kde.image") d.writeConfig("Image", o ? o[1] : ""); d.reloadConfig() })' >/dev/null
  # ---- the tray's network icon: KDE's own back where Dot Network replaced it ----
  back="$(sed 's/^FDT//' "$state/tray-network" 2>/dev/null | tr -cs '0-9' ',' | sed 's/^,*//; s/,*$//')"
  plasma "var back = [$back];"' panels().forEach(function(p) { p.widgets("org.kde.plasma.systemtray").forEach(function(t) {
    t.currentConfigGroup = ["General"]; var e = t.readConfig("extraItems") || []; if (typeof e === "string") e = e ? e.split(",") : [];
    if (e.indexOf("local.dotnetwork") < 0 && e.indexOf("local.dotdictate") < 0 && back.indexOf(t.id) < 0) return;
    e = e.filter(function(x) { return x !== "local.dotnetwork" && x !== "local.dotdictate" }); if (back.indexOf(t.id) >= 0 && e.indexOf("org.kde.plasma.networkmanagement") < 0) e.push("org.kde.plasma.networkmanagement");
    t.writeConfig("extraItems", e); t.reloadConfig() }) })' >/dev/null
  # ---- bar, dock and widgets ----
  # first free Alt+Space from the launcher, so KRunner can have it back
  plasma 'panels().forEach(function(p) { p.widgets("local.dotlauncher").forEach(function(w) { if (w.globalShortcut == "Alt+Space") w.globalShortcut = "" }) })' >/dev/null
  ids="$(tr -cs '0-9' ',' < "$state/panels" 2>/dev/null | sed 's/^,*//; s/,*$//')"
  plasma "var ids = [$ids];"' var mine = ["dotboard", "dotmedia", "dotclock", "dotsysmon", "dotplaying", "dottimer", "dotkeys", "dotdesktops", "dotbatterypercent", "dotcenter", "dotlauncher", "dotweather", "dotcalendar", "dotnotes", "dotvisual", "dotlyrics", "dotdense", "dotnetwork", "dotdictate", "claudeusage"].map(function(x) { return "local." + x });
    function clear(c) { mine.forEach(function(t) { c.widgets(t).forEach(function(w) { w.remove() }) }) }
    panels().forEach(function(p) {
      var bar = p.widgets("local.dotdesktops").length > 0 && p.widgets("local.dotclock").length > 0, dock = ids.indexOf(p.id) >= 0 || (p.location == "bottom" && p.widgets("local.dotlauncher").length > 0 && p.widgets().length == 3);
      var types = ["org.kde.plasma.icontasks", "org.kde.plasma.marginsseparator", "org.kde.plasma.kickerdash"];
      // Added by the first installer, which kept no record: match only a dock with exactly our three widgets
      if (!ids.length && p.location == "bottom" && p.widgets().length == 3 && types.every(function(t) { return p.widgets(t).length == 1 }))
        p.widgets("org.kde.plasma.kickerdash").forEach(function(w) { w.currentConfigGroup = ["General"]; if (w.readConfig("customButtonImage") == "view-app-grid-symbolic") dock = true });
      if (bar || dock) p.remove(); else clear(p) });
    desktops().forEach(clear)' >/dev/null
  sleep 2
  case "$(plasma 'print("FDN" + panels().length + ".")' || true)" in *FDN0.*) plasma 'loadTemplate("org.kde.plasma.desktop.defaultPanel")' >/dev/null; echo "Added KDE's standard panel, because there was no other one."; sleep 2 ;; esac
  systemctl --user disable --now framework-dots-mode.path framework-dots-mode.service framework-dots-wallpaper-fix.service framework-dots-dictate.service framework-dots-beat.socket framework-dots-beat.service framework-dots-wallaccent.path framework-dots-wallaccent.service >/dev/null 2>&1
  busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel unregister ss framework-dots-dictate dictate >/dev/null 2>&1 || true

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
  ga() { busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel "$@" 2>/dev/null; }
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

# ---- settings (install.sh has the same list) ----
# file, group, key, then the value or values the theme uses
back() {
  local f="$1" g="$2" key="$3" cur old x y; shift 3
  cur="$(now "$f" "$g" "$key")" || return 0
  for x in "$@"; do
    [ "$cur" = "$x" ] || continue
    if old="$(ini "$orig/$f" "$g" "$key")"; then
      for y in "$@"; do if [ "$old" = "$y" ]; then case "$y" in *framework.dots*|*framework-dots*|breeze-rounded-dock*|nothing-dots*|FrameworkGraphite*) old="" ;; esac; fi; done
    else old=""; fi
    if [ -n "$old" ]; then kwriteconfig6 --file "$f" --group "$g" --key "$key" "$old"
    else
      kwriteconfig6 --file "$f" --group "$g" --key "$key" --delete
      # KDE can leave a "deleted" marker that would hide its own default
      [ ! -f "$C/$f" ] || sed -i "/^$key\[\\\$d\]\$/d" "$C/$f"
    fi
    return 0
  done
}
F="Space Mono,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; for x in font menuFont toolBarFont fixed; do back kdeglobals General $x "$F"; done
back kdeglobals General smallestReadableFont "Space Mono,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; back kdeglobals WM activeFont "$F"
back kdeglobals General ColorScheme FrameworkGraphite FrameworkGraphiteLight; back kdeglobals Icons Theme nothing-dots nothing-dots-light
back kdeglobals KDE frameContrast 0.1; back breezerc Windeco TitleAlignment AlignCenter; back breezerc Windeco DrawBackgroundGradient false; back breezerc Common OutlineIntensity OutlineLow
back dolphinrc General ShowStatusBar Small; back dolphinrc General ShowZoomSlider false; back dolphinrc IconsMode IconSize 80; back dolphinrc IconsMode PreviewSize 96
D=framework.dots.desktop L=framework.dots.light.desktop
if [ "$(ini "$C/kwinrc" Plugins framework_dots_dissolveEnabled || true)" = true ]; then
  for x in scale glide fade; do back kwinrc Plugins ${x}Enabled false; done
  if [ -z "${FD_TEST:-}" ]; then
    fx() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" >/dev/null 2>&1; }
    fx unloadEffect framework_dots_dissolve; if [ "$(ini "$C/kwinrc" Plugins scaleEnabled || true)" != false ]; then fx loadEffect scale; fi
  fi
fi
if [ "$(ini "$C/kwinrc" Plugins framework_dots_minimizeEnabled || true)" = true ]; then
  for x in squash magiclamp; do back kwinrc Plugins ${x}Enabled false; done
  if [ -z "${FD_TEST:-}" ]; then
    fx() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" >/dev/null 2>&1; }
    fx unloadEffect framework_dots_minimize; if [ "$(ini "$C/kwinrc" Plugins squashEnabled || true)" != false ]; then fx loadEffect squash; fi
  fi
fi
if [ "$(ini "$C/kwinrc" Plugins framework_dots_desktopsEnabled || true)" = true ]; then
  for x in slide fadedesktop; do back kwinrc Plugins ${x}Enabled false; done
  if [ -z "${FD_TEST:-}" ]; then
    fx() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" >/dev/null 2>&1; }
    fx unloadEffect framework_dots_desktops; if [ "$(ini "$C/kwinrc" Plugins slideEnabled || true)" != false ]; then fx loadEffect slide; fi
    if [ "$(ini "$C/kwinrc" Plugins fadedesktopEnabled || true)" = true ]; then fx loadEffect fadedesktop; fi
  fi
fi
if [ "$(ini "$C/kwinrc" Plugins framework_dots_maximizeEnabled || true)" = true ]; then
  back kwinrc Plugins maximizeEnabled false
  if [ -z "${FD_TEST:-}" ]; then
    fx() { busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects "$1" s "$2" >/dev/null 2>&1; }
    fx unloadEffect framework_dots_maximize; if [ "$(ini "$C/kwinrc" Plugins maximizeEnabled || true)" != false ]; then fx loadEffect maximize; fi
  fi
fi
for x in dissolve minimize desktops maximize; do back kwinrc Plugins framework_dots_${x}Enabled true false; done
back kwinrc TabBox LayoutName framework_dots
back kcminputrc Mouse cursorTheme framework-dots
g=org.kde.kdecoration2
case "$(now kwinrc $g theme || true)" in __aurorae__svg__framework-dots*)
  back kwinrc $g library org.kde.kwin.aurorae; back kwinrc $g BorderSize Tiny; back kwinrc $g BorderSizeAuto false
  back kwinrc $g theme __aurorae__svg__framework-dots __aurorae__svg__framework-dots-light ;;
esac
back ksplashrc KSplash Theme $D $L
if ! ini "$C/ksplashrc" KSplash Theme >/dev/null; then back ksplashrc KSplash Engine KSplashQML; fi
back plasmarc Theme name breeze-rounded-dock breeze-rounded-dock-light
for x in LookAndFeelPackage DefaultDarkLookAndFeel DefaultLightLookAndFeel; do back kdeglobals KDE $x $D $L; done
# Switching light/dark mode makes KDE keep its own copy of the theme's choices
T='=(framework\.dots\.(light\.)?desktop|breeze-rounded-dock(-light)?|nothing-dots(-light)?|FrameworkGraphite(Light)?|__aurorae__svg__framework-dots(-light)?)$'
if grep -rqsE "$T|^framework\.dots\." "$C/kdedefaults" && [ -d "$orig/kdedefaults" ] && ! grep -rqsE "$T|^framework\.dots\." "$orig/kdedefaults"; then
  cp -a "$orig/kdedefaults/." "$C/kdedefaults/"
elif [ -d "$C/kdedefaults" ]; then
  for f in "$C"/kdedefaults/*; do
    [ -f "$f" ] || continue
    if [ "$(basename "$f")" = package ]; then
      if grep -qE '^framework\.dots\.' "$f"; then lf="$(ini "$orig/kdeglobals" KDE LookAndFeelPackage || true)"; case "$lf" in ""|framework.dots.*) lf=org.kde.breeze.desktop ;; esac; printf '%s' "$lf" > "$f"; fi
    elif grep -qE "$T" "$f"; then sed -i -E "/$T/d; /^library=org\.kde\.kwin\.aurorae\$/d" "$f"
    fi
  done
fi

# ---- files ----
if [ -e "$state/kitty.conf.ours" ]; then
  if cmp -s "$state/kitty.conf.ours" "$C/kitty/kitty.conf"; then
    rm -f "$C/kitty/kitty.conf"; if [ -e "$orig/kitty/kitty.conf" ] && ! cmp -s "$orig/kitty/kitty.conf" "$state/kitty.conf.ours"; then cp -a "$orig/kitty/kitty.conf" "$C/kitty/kitty.conf"; fi
  else echo "Left kitty.conf alone, because you've edited it."; fi
else
  # The first installer always replaced kitty.conf and kept no record; these are its unedited versions
  case "$(sha256sum "$C/kitty/kitty.conf" 2>/dev/null | cut -d' ' -f1)" in
    a687bc540153b51bceec08a7db95a2af2a0d7278e399cebcbac0e692db7b52d4)
      rm -f "$C/kitty/kitty.conf"; if [ -e "$orig/kitty/kitty.conf" ]; then cp -a "$orig/kitty/kitty.conf" "$C/kitty/kitty.conf"; fi ;;
  esac
fi
for f in "$state"/*-theme.auto.conf; do if [ -e "$f" ] && cmp -s "$f" "$C/kitty/$(basename "$f")"; then rm -f "$C/kitty/$(basename "$f")"; fi; done
for w in dotboard dotmedia dotclock dotsysmon dotplaying dottimer dotkeys dotdesktops dotbatterypercent dotcenter dotlauncher dotweather dotcalendar dotnotes dotvisual dotlyrics dotdense dotnetwork dotdictate claudeusage; do rm -rf "$S/plasma/plasmoids/local.$w"; done
if [ -L "$HOME/.icons/framework-dots" ]; then rm -f "$HOME/.icons/framework-dots"; rmdir "$HOME/.icons" 2>/dev/null; fi
rm -rf "$S/plasma/wallpapers/framework.dots.wallpaper"
rm -rf "$S/icons/framework-dots" "$S/icons/nothing-dots" "$S/icons/nothing-dots-light" "$S/plasma/desktoptheme/breeze-rounded-dock" "$S/plasma/desktoptheme/breeze-rounded-dock-light"
rm -rf "$S/plasma/look-and-feel/$D" "$S/plasma/look-and-feel/$L" "$S/fonts/fd-dots" "$S/fonts/newsreader" "$S/plasma-qml/org/kde/plasma/workspace/osd"
rm -f "$S/icons/hicolor/scalable/apps"/framework-logo-dots*.svg
rmdir -p "$S/plasma-qml/org/kde/plasma/workspace" 2>/dev/null
rm -f "$S/color-schemes/FrameworkGraphite.colors" "$S/color-schemes/FrameworkGraphiteLight.colors"
[ -e "$state/keep-space-mono" ] || rm -rf "$S/fonts/space-mono"
if [ -s "$state/pictures.sha256" ]; then
  while read -r h p; do case "$p" in Pictures/Wallpapers/*) if [ "$(sha256sum "$HOME/$p" 2>/dev/null | cut -d' ' -f1)" = "$h" ]; then rm -f "$HOME/$p"; fi ;; esac; done < "$state/pictures.sha256"
fi
rm -f "$C/systemd/user/plasma-plasmashell.service.d/dot-osd.conf" "$C"/systemd/user/framework-dots-mode.path "$C"/systemd/user/framework-dots-mode.service "$C/systemd/user/framework-dots-wallpaper-fix.service" "$C/systemd/user/framework-dots-dictate.service" "$C/systemd/user/framework-dots-beat.socket" "$C/systemd/user/framework-dots-beat.service" "$C/systemd/user/framework-dots-wallaccent.path" "$C/systemd/user/framework-dots-wallaccent.service"
rmdir "$C/systemd/user/plasma-plasmashell.service.d" 2>/dev/null
for x in glow gaps; do
  [ -e "$S/kwin/scripts/framework_dots_$x" ] || continue
  kwriteconfig6 --file "$C/kwinrc" --group Plugins --key framework_dots_${x}Enabled --delete 2>/dev/null || true
  [ -n "${FD_TEST:-}" ] || busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s framework_dots_$x >/dev/null 2>&1 || true
  rm -rf "$S/kwin/scripts/framework_dots_$x"
done
# Dot Settings' glow rate and gap size
kwriteconfig6 --file "$C/kwinrc" --group Script-framework_dots_glow --key Fps --delete 2>/dev/null || true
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
  if [ "$(cat "$state/alacritty")" = created ] && [ "$(grep -cv '^\[general\]$\|framework-dots.toml' "$a" 2>/dev/null)" = 0 ]; then rm -f "$a"; else sed -i '/framework-dots.toml"\] #framework-dots$/d; /^import = \["~\/.config\/alacritty\/framework-dots.toml"\]$/d' "$a" 2>/dev/null; fi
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
    else sed -i '/^# Framework Dots (the uninstaller takes these two lines out)$/d; /^config-file = ?framework-dots.ghostty$/d' "$g" 2>/dev/null; fi ;;
  esac
fi
if [ -f "$state/konsole-default" ] && [ "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)" = "Framework Dots.profile" ]; then kwriteconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile --delete; fi
rm -rf "$S/aurorae/themes/framework-dots" "$S/aurorae/themes/framework-dots-light"
# the dotted window buttons for GTK 4 apps
rm -rf "$C/gtk-4.0/dotware-buttons.css" "$C/gtk-4.0/dotware"; [ ! -f "$C/gtk-4.0/gtk.css" ] || sed -i "/@import .dotware-buttons\.css.;/d" "$C/gtk-4.0/gtk.css"
if [ -s "$state/terminal.sha256" ]; then
  while read -r h p; do
    case "$p" in .config/*|.local/bin/*|.local/share/konsole/*) ;; *) continue ;; esac
    if [ "$(sha256sum "$HOME/$p" 2>/dev/null | cut -d' ' -f1)" = "$h" ]; then rm -f "$HOME/$p"; elif [ -e "$HOME/$p" ]; then echo "Left ~/$p alone, because it has changed."; fi
  done < "$state/terminal.sha256"
  # btop rewrites its own settings, so that file usually counts as changed
  [ ! -f "$C/btop/btop.conf" ] || sed -i -E 's/^color_theme = "framework-dots(-light)?"$/color_theme = "Default"/' "$C/btop/btop.conf"
  (cd "$S" && rmdir konsole 2>/dev/null); (cd "$C" && rmdir ghostty/themes ghostty alacritty/themes alacritty/framework-dots fastfetch/styles fastfetch fish/functions fish/conf.d fish btop/themes btop cava bat/themes bat delta lazygit eza micro/colorschemes micro nvim/colors nvim 2>/dev/null)
  if command -v bat >/dev/null; then bat cache --build >/dev/null 2>&1; fi
fi
rm -f "$HOME/.local/bin/framework-dots-wallpaper-fix" "$HOME/.local/bin/framework-dots-accent" "$S/applications/framework-dots-accent.desktop"
rm -f "$HOME/.local/bin/framework-dots-settings" "$S/applications/framework-dots-settings.desktop"
rm -f "$HOME/.local/bin/framework-dots-mode" "$HOME/.local/bin/claude-usage" "$HOME/.local/bin/framework-dots-search" "$HOME/.local/bin/framework-dots-bookmarks" "$HOME/.local/bin/framework-dots-recent" "$HOME/.local/bin/framework-dots-picks" "$HOME/.local/bin/framework-dots-clipboard" "$HOME/.local/bin/framework-dots-rates" "$HOME/.local/bin/framework-dots-answer" "$HOME/.local/bin/framework-dots-battery-report" "${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/rates.json" "$HOME/.local/bin/framework-dots-symbols" "${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/symbols.json" "$S/framework-dots/search-picks.json" "$HOME/.local/bin/framework-dots-slack" "$HOME/.local/bin/framework-dots-contacts" "$HOME/.local/bin/framework-dots-dictate" "$HOME/.local/bin/framework-dots-fan-access" "$HOME/.local/bin/framework-dots-beat" "$HOME/.local/bin/framework-dots-doctor" "$HOME/.local/bin/framework-dots-touchpad" "$HOME/.local/bin/framework-dots-wallaccent" "$S/framework-dots/wallpaper-accent-last" "$C/framework-dots/wallpaper-accent" "${XDG_CACHE_HOME:-$HOME/.cache}/framework-dots/bookmarks.json"
# Claude Code: the status line comes back out if the installer added it and it's still ours
if [ -f "$state/claude-statusline" ] && command -v python3 >/dev/null; then
  python3 -I - <<'P'
import json, os
p = os.path.expanduser("~/.claude/settings.json")
try: d = json.load(open(p))
except Exception: raise SystemExit
if d.get("statusLine") == {"type": "command", "command": "~/.local/bin/claude-usage --record"}:
    del d["statusLine"]; t = p + ".fdtmp"
    with open(t, "w") as f: json.dump(d, f, indent=2); f.write("\n")
    os.replace(t, p)
P
fi
if grep -qs 'claude-usage' "$HOME/.claude/settings.json"; then echo "Note: ~/.claude/settings.json still mentions claude-usage. Remove that statusLine yourself."; fi
# Chromium-based browsers: on = use the system title bar (KWin's dotted one), off = their own again. Skips a browser that's open.
chromium_frame() { local mode="$1"; shift; [ $# -gt 0 ] && command -v python3 >/dev/null || return 0; python3 -I - "$mode" "$@" <<'PYEOF'
import json, os, sys
mode, files = sys.argv[1], sys.argv[2:]
for p in files:
    try:
        if os.path.lexists(os.path.join(os.path.dirname(os.path.dirname(p)), "SingletonLock")): print("open\t" + p); continue
        j = json.load(open(p, encoding="utf-8")); b = j.setdefault("browser", {})
        if mode == "on": b["custom_chrome_frame"] = False
        elif b.get("custom_chrome_frame") is False: del b["custom_chrome_frame"]
        else: continue
        t = p + ".fdtmp"; json.dump(j, open(t, "w", encoding="utf-8"), separators=(",", ":")); os.replace(t, p); print("done\t" + p)
    except (OSError, ValueError) as e: print("skip\t" + p)
PYEOF
}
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
    if [ -f "$d/user.js" ]; then sed -i '/^\/\/ Dotware: lets Floorp read the theme in chrome\//{N;d}' "$d/user.js"; [ -s "$d/user.js" ] || rm -f "$d/user.js"; fi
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
  read -r -a sudo_cmd <<< "${FD_SUDO:-sudo}"
  "${sudo_cmd[@]}" sh -c "rm -f $rules; udevadm control --reload" && echo "Took out the udev rules." || echo "The udev rules stay (no password). To take them out:  sudo rm$rules"
elif [ -n "$rules" ]; then echo "The udev rules stay. To take them out:  sudo rm$rules"; fi
pk=""; [ ! -s "$state/extras-installed" ] || pk="$(sort -u "$state/extras-installed" | tr '\n' ' ')"
if [ "$ways" = 1 ]; then
  rm -f "$C/autostart/waywallen.desktop" "$S/applications/waywallen.desktop" "$HOME/Applications/waywallen.AppImage"
  kpackagetool6 --type Plasma/Wallpaper -r org.waywallen.kde >/dev/null 2>&1
  echo "Removed Waywallen. If it's still running, it stops when you log out."
fi
if [ "$ways" = 1 ] || [ ! -e "$state/waywallen" ]; then
  # Only our two; anything else in there isn't ours
  we="FrameworkDots-Wallpapers/steamapps/common/wallpaper_engine/projects/myprojects"
  rm -rf "$HOME/$we/dot-matrix-blackhole" "$HOME/$we/dot-matrix-swirl"; (cd "$HOME" && rmdir -p "$we" 2>/dev/null)
else echo "Kept ~/FrameworkDots-Wallpapers, because Waywallen is still installed."; fi
fc-cache -f "$S/fonts" 2>/dev/null
rm -f "$HOME"/.cache/plasma_theme_*.kcache "$HOME/.cache/ksvg-elements"
[ -z "$orig" ] || [ "$orig" != "$state/original" ] || cp -a "$orig" "$bak/original-settings"
if [ -e "$state/waywallen" ] && [ "$ways" = 0 ]; then find "$state" -mindepth 1 -maxdepth 1 ! -name waywallen -exec rm -rf {} +; else rm -rf "$state"; fi
if [ -z "${FD_TEST:-}" ]; then busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure >/dev/null 2>&1; systemctl --user daemon-reload 2>/dev/null; systemctl --user restart plasma-plasmashell 2>/dev/null; fi
echo
echo "Dotware is removed. Log out and back in to finish."
[ -z "$pk" ] || echo "These packages were installed for it and are still there (other apps may use them): $pk"
echo "Backups were kept in ~/.local/share/framework-dots-backup-… (safe to delete)."
