#!/usr/bin/env bash
# Dotware: downloads the theme to a temporary folder and starts its installer.
# It asks before changing anything. Options are passed on to install.sh.
set -euo pipefail

main() {
  local repo="BocchiTheRockEnjoyer/dotware" url c sha=""
  # the newest commit, so the installed version is known (Dot Settings checks for updates against it)
  sha="$(grep -m1 -o '"sha": *"[0-9a-f]\{40\}"' <<< "$(curl -fsSL --max-time 15 "https://api.github.com/repos/$repo/commits/main" 2>/dev/null)" | grep -o '[0-9a-f]\{40\}' || true)"
  url="${FD_URL:-https://github.com/$repo/archive/${sha:-refs/heads/main}.tar.gz}"
  [ -n "${FD_URL:-}" ] || [ -z "$sha" ] || export FD_COMMIT="$sha"
  [ "$(id -u)" -ne 0 ] || { echo "Run this as yourself, not with sudo."; exit 1; }
  for c in curl tar gzip; do command -v "$c" >/dev/null || { echo "Please install '$c' first."; exit 1; }; done
  if [ -n "${KDE_SESSION_VERSION:-}" ] && [ "$KDE_SESSION_VERSION" != 6 ]; then echo "This needs KDE Plasma 6. Nothing was downloaded."; exit 1; fi
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  echo "Downloading Dotware (about 6 MB) ..."
  curl -fL --progress-bar -o "$tmp/theme.tar.gz" "$url" || { echo "The download failed. Nothing was changed."; exit 1; }
  mkdir "$tmp/theme"
  tar -xzf "$tmp/theme.tar.gz" -C "$tmp/theme" --strip-components=1 || { echo "The download was damaged. Nothing was changed."; exit 1; }
  [ -f "$tmp/theme/install.sh" ] || { echo "The download is missing the installer. Nothing was changed."; exit 1; }
  # closing the terminal while the installer works doesn't delete what it's installing from
  trap '' HUP
  # When piped into bash, the keyboard has to be asked for separately
  if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then bash "$tmp/theme/install.sh" "$@" </dev/tty
  else bash "$tmp/theme/install.sh" "$@"; fi
}
# Everything is in a function, so a half-finished download can't run
main "$@"
