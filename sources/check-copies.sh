#!/usr/bin/env bash
# Dotware: every Plasma widget has to be a package of its own, so a few shared pieces are copied into each widget that
# uses them. This makes sure the copies stay the same, so a fix in one reaches all of them.
#   sources/check-copies.sh           lists any copy that differs from its master (exit 1 if one does)
#   sources/check-copies.sh --sync    copies each master over its copies
# Each group below starts with the master: change that one, then run --sync.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
P=plasmoids
groups=(
  "$P/local.dotbatterypercent/contents/ui/DotIcon.qml $P/local.dotcenter/contents/ui/DotIcon.qml $P/local.dotclock/contents/ui/DotIcon.qml $P/local.dotdictate/contents/ui/DotIcon.qml $P/local.dotkeys/contents/ui/DotIcon.qml $P/local.dotlauncher/contents/ui/DotIcon.qml $P/local.dotmenu/contents/ui/DotIcon.qml $P/local.dotplaying/contents/ui/DotIcon.qml $P/local.dottimer/contents/ui/DotIcon.qml"
  "$P/local.dotbatterypercent/contents/ui/DotBar.qml $P/local.dotsysmon/contents/ui/DotBar.qml $P/local.dottimer/contents/ui/DotBar.qml"
  "$P/local.dotcenter/contents/ui/Tile.qml $P/local.dotdictate/contents/ui/Tile.qml"
  "$P/local.dotcenter/contents/ui/PlugWatch.qml $P/local.dotlauncher/contents/ui/PlugWatch.qml"
  "$P/local.dotmedia/contents/ui/ArtCache.qml $P/local.dotplaying/contents/ui/ArtCache.qml wallpapers/plugin/framework.dots.wallpaper/contents/ui/ArtCache.qml"
  "$P/local.dotlyrics/contents/ui/Lyrics.qml wallpapers/plugin/framework.dots.wallpaper/contents/ui/Lyrics.qml"
  "$P/local.dotboard/contents/ui/BoardLook.qml $(for w in dotcalendar dotcountdown dotmedia dotnotes dotphone dotplaying dotsystem dotvisual dotweather; do printf "%s " "$P/local.$w/contents/ui/BoardLook.qml"; done)"
  "$P/local.dotboard/contents/ui/StyleBox.qml $(for w in dotcalendar dotcountdown dotmedia dotnotes dotphone dotsystem dotvisual dotweather; do printf "%s " "$P/local.$w/contents/ui/StyleBox.qml"; done)"
  "$P/local.dotmedia/contents/ui/CoverSampler.qml $P/local.dotplaying/contents/ui/CoverSampler.qml"
  "$P/local.dotsysmon/contents/ui/Cores.js $P/local.dotsystem/contents/ui/Cores.js"
  "$P/local.dotboard/contents/ui/DotFont.js $P/local.dotcalendar/contents/ui/DotFont.js $P/local.dotcountdown/contents/ui/DotFont.js $P/local.dotphone/contents/ui/DotFont.js $P/local.dotsystem/contents/ui/DotFont.js $P/local.dotweather/contents/ui/DotFont.js $P/local.dotmedia/contents/ui/DotFont.js $P/local.dotnotes/contents/ui/DotFont.js"
  "$P/local.dotcalendar/contents/ui/BoardFace.qml $P/local.dotcountdown/contents/ui/BoardFace.qml $P/local.dotphone/contents/ui/BoardFace.qml $P/local.dotsystem/contents/ui/BoardFace.qml $P/local.dotnotes/contents/ui/BoardFace.qml"
  "$P/local.dotcalendar/contents/shaders/face.frag.qsb $P/local.dotcountdown/contents/shaders/face.frag.qsb $P/local.dotphone/contents/shaders/face.frag.qsb $P/local.dotsystem/contents/shaders/face.frag.qsb $P/local.dotclock/contents/shaders/face.frag.qsb $P/local.dotnotes/contents/shaders/face.frag.qsb"
)
sync=""; [ "${1:-}" = --sync ] && sync=1
bad=0
for g in "${groups[@]}"; do
  read -r -a files <<< "$g"
  master="${files[0]}"
  [ -e "$master" ] || { echo "missing master: $master"; bad=1; continue; }
  for f in "${files[@]:1}"; do
    cmp -s "$master" "$f" && continue
    if [ -n "$sync" ]; then cp "$master" "$f"; echo "updated $f"
    else echo "differs: $f (master: $master)"; bad=1; fi
  done
done
[ "$bad" = 0 ] && [ -z "$sync" ] && echo "All shared copies match."
[ "$bad" = 0 ] || echo "Run sources/check-copies.sh --sync after changing a master (the first file of its group)."
exit "$bad"
