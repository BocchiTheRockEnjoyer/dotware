#!/bin/sh
# Checks the file Dot Settings writes for NixOS (system-extras.sh --nix) with Nix itself: it loads in a configuration, its rules
# pass NixOS's own check, and the parts are where Dotware looks for them. Run in the nixos/nix image by GitHub's checks.
#   sources/nixos.sh DOTWARE.NIX
set -eu
dir="$(mktemp -d)"; cp "$1" "$dir/dotware.nix"
cat > "$dir/configuration.nix" <<'N'
{ pkgs, ... }: {
  imports = [ ./dotware.nix ];
  fileSystems."/" = { device = "/dev/vda"; fsType = "ext4"; }; boot.loader.grub.enable = false; system.stateVersion = "26.05";
  services.desktopManager.plasma6.enable = true;
  environment.systemPackages = [ pkgs.hello ];      # yours and ours have to go together
}
N
export NIX_PATH="nixpkgs=channel:nixos-unstable:nixos-config=$dir/configuration.nix"
echo "Loading it in a configuration ..."
nix-instantiate '<nixpkgs/nixos>' -A config.system.path >/dev/null
echo "Building the rules ..."
rules="$(nix-build --no-out-link '<nixpkgs/nixos>' -A 'config.environment.etc."udev/rules.d".source')"
grep -q 'KERNEL=="uinput".*uaccess' "$rules/70-dotware.rules"
[ -e "$rules/73-seat-late.rules" ]       # what "uaccess" needs to come before
echo "Looking for the parts ..."
there() {      # PACKAGE FILE: in the package as NixOS's cache has it, without downloading it
  out="$(nix-instantiate --eval --raw -E "(import <nixpkgs> {}).lib.getBin (import <nixpkgs> {}).$1")"
  nix --extra-experimental-features nix-command store ls --recursive --store https://cache.nixos.org "$out" | grep -q "$2" || { echo "FAILED: $1 has no $2"; exit 1; }
}
there kdePackages.qtstyleplugin-kvantum 'lib/qt-6/plugins/styles/libkvantum.so$'
there kdePackages.aurorae 'lib/qt-6/plugins/[^/]*/org.kde.kwin.aurorae.so$'
there whisper-cpp 'bin/whisper-cli$'
there ydotool 'bin/ydotoold$'
there wl-clipboard 'bin/wl-copy$'
there easyeffects 'bin/easyeffects$'
there kdePackages.qtwebengine 'lib/qt-6/qml/QtWebEngine/qmldir$'
there kdePackages.qtwebsockets 'lib/qt-6/qml/QtWebSockets/qmldir$'
there ffmpeg 'bin/ffprobe$'
there fastfetch 'bin/fastfetch$'
echo "All good."
