<p align="center">
  <img src="preview/banner.png" alt="Dotware: a dot-matrix rice for KDE Plasma 6" width="100%">
</p>

<h3 align="center">A Nothing-inspired rice for KDE Plasma 6: dot-matrix everything, in black or white, with an accent colour of your choice.</h3>

<p align="center">
  <a href="#will-it-work-on-my-computer"><img alt="KDE Plasma 6" src="https://img.shields.io/badge/KDE_Plasma-6-F3531A?style=for-the-badge&logo=kde&logoColor=white&labelColor=1a1a1a"></a>
  <img alt="Wayland" src="https://img.shields.io/badge/Wayland-333333?style=for-the-badge&logo=wayland&logoColor=white">
  <a href="https://github.com/BocchiTheRockEnjoyer/dotware/releases"><img alt="Latest version" src="https://img.shields.io/github/v/release/BocchiTheRockEnjoyer/dotware?style=for-the-badge&label=Version&color=e8e8e8&labelColor=1a1a1a"></a>
  <a href="#install"><img alt="One-line install" src="https://img.shields.io/badge/Install-One_line-F3531A?style=for-the-badge&labelColor=1a1a1a"></a>
  <a href="LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/License-GPL--3.0-555555?style=for-the-badge&labelColor=1a1a1a"></a>
</p>

<p align="center">
  <a href="#install"><b>Install</b></a> ·
  <a href="#features"><b>Features</b></a> ·
  <a href="#screenshots"><b>Screenshots</b></a> ·
  <a href="docs/USAGE.md"><b>Guide</b></a> ·
  <a href="#faq"><b>FAQ</b></a> ·
  <a href="#uninstall"><b>Uninstall</b></a>
</p>

> [!NOTE]
> **Made with AI.** Dotware was built with [Claude Code](https://claude.com/claude-code). Claude wrote most of the code in this repo and helped create icons and documentation. I designed it, decided what to keep and trim and add feature wise. I
> use this primarily every day on my Framework 13 Pro. But I will be soon focusing on my desktop. 

![Full desktop in dark mode](preview/desktop-dark.png)

<p align="center">
  <img src="preview/desktop-light.png" width="32%" alt="Full desktop in light mode">
  <img src="preview/accents.png" width="32%" alt="Four desktops in green, blue, pink and purple">
  <img src="preview/launcher.png" width="32%" alt="Full-screen app launcher with dotted search">
</p>
<p align="center"><sub>Light mode (beta) · any accent colour · the app launcher</sub></p>

> [!TIP]
> **Really like it?** Please give the repo a ⭐. It helps other people find it.

## Install

You need **KDE Plasma 6** ([will it work on my computer?](#will-it-work-on-my-computer)). Paste this in a terminal:

```
curl -fsSL https://raw.githubusercontent.com/BocchiTheRockEnjoyer/dotware/main/get.sh | bash
```

A window opens where you pick everything, with a live picture of your desktop. Nothing changes until you press **Install**, and
only the extras ask for your password.

<img src="preview/installer.png" width="100%" alt="The installer's window: a live picture of the desktop on the left, and wallpapers, their speed and brightness, and song lyrics to pick from on the right">

- **Your things are safe:** your old settings are saved first, and [uninstalling](#uninstall) puts them back. Your own panels stay
  unless you say otherwise. Widgets on your desktop are taken off unless you untick that.
- **Update:** run the same command again, or use **Dot Settings** → **Updates**. It keeps your choices and your own changes.
- **In the terminal instead:** add `-s -- --text` to the end of the command.
- **Same setup on another computer:** press **Copy my setup** on the installer's last page, or **Copy command** in **Dot Settings** →
  **Updates**.

## Features

- **Look:** dotted icons, pointer, title bars, splash screen and fonts, in dark and light, in any accent colour
- **Top bar:** app menu, workspaces, music, clock and weather, focus timer, battery, Wi-Fi, notifications, and Claude Code and Codex
  usage
- **Dock and launcher:** a floating dotted dock and a full-screen app launcher
- **Desktop boards:** clock, music, weather, calendar, notes, countdown, phone, system and a visualiser
- **Moving wallpaper:** a black hole, swirl, dunes, jet, Game of Life or the weather. Most move with your music, with the song's lyrics
  in time
- **Windows:** they form from dots, dissolve, and pour into the dock, with an optional [glow](docs/USAGE.md#window-glow) around the one
  you're using
- **[Dot Search](docs/USAGE.md#dot-search):** apps, files and what's inside them, settings, bookmarks, maths, timers and more, with a
  preview
- **[Dictation](docs/USAGE.md#dictation):** talk anywhere and the words are typed for you, on your own computer
- **Terminals and apps:** themes for Ghostty, kitty, Konsole, Alacritty, fish, fastfetch, btop, Neovim, Kate, Firefox-based browsers and
  more. It never replaces your own configs
- **[Looks](docs/USAGE.md#looks):** save your whole setup under a name, switch with one click, or share it as a small file
- **Dot Settings:** one window for all of it
- **Framework Laptop 13 Pro:** clearer speakers, and the touchpad's click force and haptics

<img src="preview/search.png" width="100%" alt="Dot Search: typing black lists matching files, apps and settings, with a preview of the picture beside them">
<p align="center"><sub>Dot Search</sub></p>

## Screenshots

<details>
<summary><b>More screenshots</b> (widgets shown with Dense dots on, demo notifications and London weather)</summary>

<table>
<tr><td colspan="2" align="center" valign="top"><img src="preview/menu.png" width="100%" alt="The app menu in three of its layouts: Rail, Search first and Index"><br><sub>App menu: Rail, Search first and Index</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/search-start.png" width="100%" alt="Dot Search before you type"><br><sub>Dot Search before you type</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/swirl.png" width="100%" alt="Swirl wallpaper"><br><sub>Swirl wallpaper</sub></td><td width="50%" align="center" valign="top"><img src="preview/dunes.png" width="100%" alt="Dunes wallpaper"><br><sub>Dunes wallpaper</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/life.png" width="100%" alt="Life wallpaper"><br><sub>Life wallpaper</sub></td><td width="50%" align="center" valign="top"><img src="preview/phone.png" width="100%" alt="Phone board"><br><sub>Phone board</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/lyrics.png" width="100%" alt="Lyrics in dots"><br><sub>Lyrics in dots</sub></td><td width="50%" align="center" valign="top"><img src="preview/lyrics-serif.png" width="100%" alt="Lyrics in serif italic"><br><sub>Lyrics in serif italic</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/windows.png" width="100%" alt="Title bars, fastfetch, visualiser and btop"><br><sub>Title bars, fastfetch, visualiser and btop</sub></td><td width="50%" align="center" valign="top"><img src="preview/tools.png" width="100%" alt="KWrite, delta, lazygit and eza"><br><sub>KWrite, delta, lazygit and eza</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/weather.png" width="100%" alt="Weather and calendar"><br><sub>Weather and calendar</sub></td><td width="50%" align="center" valign="top"><img src="preview/krunner.png" width="100%" alt="KRunner"><br><sub>KRunner</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/music.png" width="100%" alt="Music player"><br><sub>Music player</sub></td><td width="50%" align="center" valign="top"><img src="preview/system.png" width="100%" alt="System monitor"><br><sub>System monitor</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/center.png" width="100%" alt="Notification center"><br><sub>Notification center</sub></td><td width="50%" align="center" valign="top"><img src="preview/claude.png" width="100%" alt="Claude Code usage"><br><sub>Claude Code usage</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/boards.png" width="100%" alt="Clock and music boards"><br><sub>Clock and music boards</sub></td><td width="50%" align="center" valign="top"><img src="preview/battery.png" width="100%" alt="Battery, dark and light"><br><sub>Battery, dark and light</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/timer.png" width="100%" alt="Focus timer"><br><sub>Focus timer</sub></td><td width="50%" align="center" valign="top"><img src="preview/popups.png" width="100%" alt="Notifications"><br><sub>Notifications</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/weather-board.png" width="100%" alt="Weather board"><br><sub>Weather board</sub></td><td width="50%" align="center" valign="top"><img src="preview/icons.png" width="100%" alt="Icons"><br><sub>Icons</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/boards-more.png" width="100%" alt="Calendar and notes boards"><br><sub>Calendar and notes boards</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/boards-new.png" width="100%" alt="System and countdown boards"><br><sub>System and countdown boards</sub></td><td width="50%" align="center" valign="top"><img src="preview/looks.png" width="100%" alt="Looks in Dot Settings"><br><sub>Looks in Dot Settings</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/shortcuts.png" width="100%" alt="Keyboard shortcuts"><br><sub>Keyboard shortcuts</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/alttab.png" width="100%" alt="Alt+Tab window cards"><br><sub>Alt+Tab window cards</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/terminals.png" width="100%" alt="Konsole and Alacritty"><br><sub>Konsole and Alacritty</sub></td></tr>
<tr><td width="50%" align="center" valign="top"><img src="preview/pointer.png" width="100%" alt="Pointers"><br><sub>Pointers</sub></td><td width="50%" align="center" valign="top"><img src="preview/files.png" width="100%" alt="Folders and file types"><br><sub>Folders and file types</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/visualisers.png" width="100%" alt="Five visualiser styles"><br><sub>Five visualiser styles</sub></td></tr>
<tr><td colspan="2" align="center" valign="top"><img src="preview/volume.png" width="50%" alt="Volume pop-up"><br><sub>Volume pop-up</sub></td></tr>
</table>

</details>

## Shortcuts

| Keys | Does |
|---|---|
| Alt+Space | Dot Search |
| Super+H | Dictation |
| Super+T | Terminal |
| Super+Alt+arrows | Jump to the window in that direction |
| Super+Shift+T | Edit Tiles |

The keyboard icon in the top bar lists the rest. The [guide](docs/USAGE.md) has tips for the bar, the boards and everything else.

## Uninstall

Press **Remove…** in **Dot Settings** → **Updates**, or run:

```
bash ~/.local/share/framework-dots/uninstall.sh
```

Then log out and back in. It shows what goes, what comes back and what stays before anything happens. Settings you've changed yourself
since installing stay, and so do packages the extras installed (it lists them for you).

## Troubleshooting

| Problem | Try this |
|---|---|
| It stopped partway | Run it again |
| Nothing looks different | Log out and back in |
| The bar or dock disappeared | Run `systemctl --user restart plasma-plasmashell` |
| Lost the icons after changing the Global Theme | System Settings → **Global Theme** → **Dotware** (leave the layout option unticked) |
| Moving wallpaper is frozen | It pauses behind windows; move or minimise them. Check **Pause on battery** too |

Still stuck? In **Dot Settings** → **Doctor**, press **Copy report**, then [open an issue](https://github.com/BocchiTheRockEnjoyer/dotware/issues/new/choose).

## FAQ

### Will it work on my computer?

Search the app menu for **About this System** and look at **KDE Plasma Version**: it has to be 6.

| Distro | Works? |
|---|---|
| CachyOS | Yes: made and tested on it |
| Arch, EndeavourOS, Manjaro, Garuda, Fedora KDE 40+, openSUSE Tumbleweed, KDE neon, Kubuntu 25.04+ | Should work |
| Debian 12, Ubuntu/Kubuntu 24.04 | No: still Plasma 5 |

It's been tested on one computer: a Framework Laptop 13 Pro (Intel Arc graphics, 2880x1920 at 200%) with Plasma 6.8.4 on Wayland, and
in a hidden Plasma session with two screens and at 1920x1200. Other distros, X11, and NVIDIA or AMD graphics haven't been tested yet. If
you try one, please [open an issue](https://github.com/BocchiTheRockEnjoyer/dotware/issues/new/choose) and say how it went.

### What does it change?

KDE's colours, icons, pointer, fonts, title bars, animations, splash screen, volume pop-up, some Dolphin settings, and four
shortcuts (all in the table above except Super+Alt+arrows). Everything goes in your home folder. The only system changes are the extras you
tick. The lock and login screens are left alone.

### What gets sent online?

- Your city, to [open-meteo.com](https://open-meteo.com), if you set one for the weather (and for sunrise and sunset, if you let light and dark mode
  switch by themselves)
- The song's title, artist and length, to [LRCLIB](https://lrclib.net), for lyrics
- A version check to GitHub, when you open **Updates** in Dot Settings or run the installer again
- The dictation models are downloaded once from Hugging Face
- A request for the day's exchange rates to the [European Central Bank](https://www.ecb.europa.eu), when you type an
  amount of money in Dot Search (at most twice a day; what you typed isn't sent)

Everything else, dictation included, stays on your computer.

### Can I look at the code before running it?

Yes. Read [get.sh](get.sh) and [install.sh](install.sh), or clone the repo and run `./install.sh` yourself. `./install.sh --help` lists
options for installing without any questions.

### How does light mode work?

The windows turn a soft grey, while the desktop, bars, boards and pop-ups stay dark. It's in beta: it works, but it's less polished than
dark.

### Can I change settings from a terminal?

```
~/.local/bin/framework-dots-accent '#39ff14'
~/.local/bin/framework-dots-settings --help
```

### Can I make the terminals solid?

Set the opacity to 1 in `~/.config/ghostty/framework-dots.ghostty`, `kitty.conf`, or Konsole's profile.

### What are the extras?

Things the installer can do with your password, if your computer is missing them. Skipped them? **Dot Settings** → **Updates** → **Extras**.

- **Dictation:** installs whisper-cpp, ydotool and wl-clipboard, and a rule that lets ydotool type
- **Fan:** lets dictation start a Framework laptop's fan
- **Glass Dolphin:** installs Kvantum, for Dolphin's frosted-glass look
- **Dotted title bars:** installs KDE's Aurorae engine
- **Battery charge limit:** a rule that lets the battery pop-up stop charging at 80%. Not on Framework laptops, which only obey the
  [firmware's own limit](docs/USAGE.md#the-bar-and-desktop)
- **Haptic touchpad:** a rule that lets Dot Settings set the touchpad's click force and haptic strength
- **fastfetch:** installs it, for the terminal looks
- **Framework 13 Pro speakers:** installs EasyEffects, for the speaker preset (see [audio](audio/README.md))

## Credits and license

- Design inspired by [Nothing](https://nothing.tech)'s dot-matrix style
- The lyrics board and dunes wallpaper are inspired by [seg6](https://github.com/seg6)'s
  [folio shell](https://github.com/seg6/dotfiles). The code here is our own.
- [KDE](https://kde.org): Plasma and Breeze. `osd/OsdItem.qml` is modified from Plasma (GPL-2.0-or-later)
- Fonts: [Space Mono](https://fonts.google.com/specimen/Space+Mono), [Newsreader](https://github.com/productiontype/Newsreader)
  by Production Type, and **FD Dots**, modified from [Doto](https://github.com/oliverlalan/Doto) by Óliver Lalan. All SIL Open
  Font License; see each folder in `fonts`.
- Framework logo shape from [Simple Icons](https://simpleicons.org)
- The Framework 13 Pro speaker preset is tuned from [stirlingsilver](https://github.com/stirlingsilver/fw13pro-customizations)'s
  V2 Loudness preset, shared on r/framework for others to build on

Licensed GPL-3.0-or-later, except where noted above. Not affiliated with Framework, Nothing, KDE or Anthropic.
