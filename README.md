<p align="center">
  <img src="preview/social-preview.png" alt="Dotware: a dot-matrix rice for KDE Plasma 6" width="100%">
</p>

<h3 align="center">A Nothing-inspired rice for KDE Plasma 6: dot-matrix everything, in black or white, with an accent colour of your choice.</h3>

<p align="center">
  <a href="#will-it-work-on-my-computer"><img alt="KDE Plasma 6" src="https://img.shields.io/badge/KDE_Plasma-6-F3531A?style=for-the-badge&logo=kde&logoColor=white&labelColor=1a1a1a"></a>
  <img alt="Wayland" src="https://img.shields.io/badge/Wayland-333333?style=for-the-badge&logo=wayland&logoColor=white">
  <img alt="Dark and light" src="https://img.shields.io/badge/Dark_%2B_Light-e8e8e8?style=for-the-badge&labelColor=1a1a1a">
  <a href="#install"><img alt="One-line install" src="https://img.shields.io/badge/Install-One_line-F3531A?style=for-the-badge&labelColor=1a1a1a"></a>
  <a href="LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/License-GPL--3.0-555555?style=for-the-badge&labelColor=1a1a1a"></a>
</p>

![Full desktop in dark mode](preview/desktop-dark.png)

## Install

You need **KDE Plasma 6** ([how to check](#will-it-work-on-my-computer)). Open a terminal (search the app menu for
**Konsole**), paste this and press Enter:

```
curl -fsSL https://raw.githubusercontent.com/BocchiTheRockEnjoyer/dotware/main/get.sh | bash
```

You get one page of choices. Type a number and press Enter to tick or untick it, then press Enter on its own to install.
Nothing changes until then, and only the extras marked **Needs your password once** ask for your password.

<img src="preview/installer.png" width="640" alt="The installer's page of choices in a terminal: desktop, terminal, apps, and extras that need a password">

There's no need to log out afterwards: everything reloads by itself. Your old settings are saved first, and
[one command undoes it all](#uninstall). To update, run the same command again, or use **Dot Settings** → **Updates**.

## What's included

- **Look:** dotted icons, pointer, title bars, splash screen and fonts, in dark and light, in any accent colour
- **Top bar:** workspaces, music with a visualiser and speaker presets, clock and weather, focus timer, battery with a
  24-hour graph and a charge limit, Wi-Fi, notification center, dictation and Claude Code usage
- **Dock and launcher:** a floating dotted dock and a full-screen app launcher
- **Desktop boards:** clock, music player, floating lyrics, weather, calendar, notes and a big visualiser
- **Moving wallpaper:** a black hole, swirl or dunes that move with your music, and pause behind windows
- **Windows:** they form from dots, dissolve, and pour into the dock; an optional glow follows the window you're using
- **Dot Search** (Alt+Space): apps, files, settings, bookmarks, maths and more, written out as a sentence
- **Dictation** (Super+H): talk anywhere and the words are typed for you, on your own computer
- **Terminal:** themes for Ghostty, kitty, Konsole, Alacritty, fish, fastfetch, btop and more; also Kate and Floorp
- **Dot Settings:** one window for all of the theme's options
- **Framework Laptop 13 Pro:** an optional EasyEffects preset for clearer speakers (offered only on that laptop), and
  the haptic touchpad's click force and haptic strength in Dot Settings

<details>
<summary><b>Screenshots</b></summary>

Light mode (beta):

![Full desktop in light mode](preview/desktop-light.png)

Any accent colour:

![Four desktops in green, blue, pink and purple](preview/accents.png)

Wallpapers: swirl and dunes:

![The swirl pattern of the moving dot wallpaper](preview/swirl.png)
<img src="preview/dunes.png" width="400" alt="Dunes pattern: drifting dotted haze at the foot of the screen">

Windows, terminal and launcher:

![Dotted title bars, fastfetch, a music visualiser and btop](preview/windows.png)
![Full-screen app launcher with dotted search](preview/launcher.png)

Widgets, with Dense dots on (demo notifications and London weather):

<img src="preview/weather.png" width="760" alt="Weather and calendar popup">
<img src="preview/music.png" width="330" alt="Music player popup"> <img src="preview/system.png" width="330" alt="System monitor popup">
<img src="preview/boards.png" width="420" alt="Desktop clock and media player">
<img src="preview/boards-more.png" width="640" alt="Dotted calendar, notes and visualiser boards">
<img src="preview/battery.png" width="640" alt="Battery pop-up with a dotted 24-hour charge graph, in dark and light">
<img src="preview/center.png" width="360" alt="Notification center"> <img src="preview/volume.png" width="320" alt="Volume pop-up">
<img src="preview/popups.png" width="330" alt="Notification pop-ups"> <img src="preview/timer.png" width="310" alt="Timer popup">
<img src="preview/weather-board.png" width="420" alt="Dotted weather board">
<img src="preview/visualisers.png" width="600" alt="Five dotted visualiser styles">
<img src="preview/shortcuts.png" width="640" alt="Keyboard shortcuts popup">
<img src="preview/claude.png" width="310" alt="Claude Code usage popup">

Lyrics, in dots or serif italic:

<img src="preview/lyrics.png" width="400" alt="Lyrics in dotted capitals over the dunes"> <img src="preview/lyrics-serif.png" width="400" alt="Lyrics in serif italic over the dunes">

Alt+Tab, KRunner and the pointer:

![Alt+Tab window cards](preview/alttab.png)
<img src="preview/krunner.png" width="560" alt="KRunner with a dotted search field">
<img src="preview/pointer.png" width="640" alt="Black and white dotted pointers">

Terminals, tools and icons:

![Konsole and Alacritty in the Dotware colours](preview/terminals.png)
![KWrite, delta, lazygit and eza](preview/tools.png)
![Icons](preview/icons.png)
![Folders and file types](preview/files.png)

</details>

## Using it

### Dot Settings

Open **Dot Settings** from the app menu. Changes apply straight away, and the uninstaller still undoes them.

- **Power:** Laptop (saves battery), PC (smoothest) or Auto (switches when you plug in)
- **Windows:** the glow, gaps for tiled windows, each animation, Alt+Tab cards and title bars
- **Colours:** light or dark mode, and the accent colour
- **Desktop:** the wallpaper and its pattern, speed and brightness; focus-round quiet and dimming; Dot Search options
- **Dictation:** mode, language, staying cool and the fan
- **Terminal:** the fastfetch design
- **Updates:** install a newer version, or the extras you skipped

Everything else (shortcuts, fonts, each widget's options) stays in Plasma's own settings; Dot Settings has buttons that
open the right page.

### The bar and desktop

- **Weather:** right-click the clock, choose **Configure** and type your city. Do the same for the weather board.
- **Battery:** click it for a 24-hour charge graph, power profiles and **Awake** (stops dimming and sleeping).
- **Bell:** opens the notification center. Middle-click it for quiet mode.
- **Focus timer:** during a round, Do Not Disturb is on and other windows dim a little. Both can be turned off in
  Dot Settings.
- **App launcher:** the nine dots in the dock. Start typing to search; Esc closes.
- **Lyrics board:** while a song plays, its words float on the wallpaper in time. Click a line to jump to it.
- **More boards:** right-click the desktop, choose **Add Widgets** and search for **Dot** (calendar, notes, visualiser).
  Most boards have a **Dense dots** option in their settings.
- **Move widgets:** right-click the desktop and choose **Enter Edit Mode**.
- **Remove your old panel:** right-click it, choose **Show Panel Configuration**, then **Remove**.

### Dot Search

**Alt+Space** opens it. What you type becomes a sentence, like *Open fir|efox, Web Browser.* **Tab** finishes the word,
**↑ ↓** choose and **Enter** opens. It finds:

- apps, windows, settings, files and maths (the same results as KRunner)
- recent files and folders
- bookmarks from Firefox-based browsers (Floorp, Firefox, LibreWolf, Zen), and open tabs with KDE's
  [Plasma Integration](https://addons.mozilla.org/firefox/addon/plasma-integration/) add-on
- site searches by keyword: `yt lofi`, `gh kitty`, `w`, `aw` and more (add your own in
  `~/.config/framework-dots/search-sites`)
- Slack channels and people you save in `~/.config/framework-dots/slack-links`
- your phone's contacts through KDE Connect: **Call**, **Text**, or `text sam running late`

KRunner stays on **Alt+F2**.

### Dictation

Press **Super+H** anywhere and talk. Tap to start and stop, or hold while you talk. The words are typed where your cursor
is. It runs on your computer with [whisper.cpp](https://github.com/ggml-org/whisper.cpp), so nothing is sent online.

- The first time, it downloads a speech model (about 550 MB).
- For words as you speak, click the microphone in the tray and choose **Live** (English only, a bit less accurate).
- On a Framework laptop it can start the fan while you talk: tick it on the installer's page, or press **Allow** in
  **Dot Settings** → **Dictation**.

### Window glow

Optional (tick it on the installer's page). A band of dots hugs the window you're using.

- Switch windows and it flies over like a swarm of bees.
- During a focus round it fills up like a progress ring, and bursts when time's up.
- Dots fly to new notifications, and to windows that need your attention.
- It blinks red when the battery is low.
- **Pulse to music** (Dot Settings → Windows): while music plays, it swells with each beat. On, off, or only when
  plugged in; it costs up to about 1 W more while music plays.

It costs about half a watt.

### Wallpaper

Right-click the desktop and choose **Desktop and Wallpaper** to change the pattern, speed or brightness.

- **Black hole:** a slowly turning disc of dots
- **Swirl:** dots drifting out on a spiral
- **Dunes:** dotted haze that rises and sparks with the beat
- **Black hole → Disc:** when music plays you dive into the disc, and rise back out when it stops
- **Jet:** for portrait screens (used automatically on any tall screen)
- **Weather** (beta, off by default): rain and snow where you are

It pauses when windows cover the desktop. Prefer a still picture? Pick `dot-matrix-blackhole.png` from
**Pictures → Wallpapers** (there's a light one too).

### Shortcuts

| Keys | Does |
|---|---|
| Alt+Space | Dot Search |
| Super+H | Dictation |
| Super+T | Terminal (Ghostty, kitty or Konsole) |
| Alt+Tab | Window cards |
| Super+Alt+arrows | Jump to the window in that direction |

The keyboard icon in the top bar lists the rest. Change them in System Settings → **Keyboard** → **Shortcuts**.

## Uninstall

```
bash ~/.local/share/framework-dots/uninstall.sh
```

Then log out and back in. It removes everything the theme added and puts your old settings back. Settings you've changed
yourself since installing stay. Packages the extras installed also stay (other apps may use them); it lists them for you.

## Troubleshooting

| Problem | Try this |
|---|---|
| `This needs KDE Plasma 6` | See [Will it work on my computer?](#will-it-work-on-my-computer) |
| It stopped partway | Run it again, or [uninstall](#uninstall) |
| Nothing looks different | Log out and back in |
| The bar or dock disappeared | Run `systemctl --user restart plasma-plasmashell` |
| Two bars or docks | Right-click one, **Show Panel Configuration**, and remove it |
| Lost the icons after changing the Global Theme | System Settings → **Global Theme** → **Dotware** (leave the layout option unticked) |
| Moving wallpaper is frozen | It pauses behind windows; move or minimise them. Check **Pause on battery** too |
| Volume pop-up missing after an update | Run `rm ~/.config/systemd/user/plasma-plasmashell.service.d/dot-osd.conf`, then log out and in |

Still stuck? Open an **Issue** with your distro, Plasma version and the error.

## Questions

### Will it work on my computer?

You need **KDE Plasma 6**. To check, search the app menu for **About this System** and look at **KDE Plasma Version**.

| Distro | Works? |
|---|---|
| CachyOS | Yes: made and tested on it |
| Arch, EndeavourOS, Manjaro, Garuda | Should work |
| Fedora KDE 40+, openSUSE Tumbleweed | Should work |
| KDE neon, Kubuntu 25.04+ | Should work |
| Debian 12, Ubuntu/Kubuntu 24.04 | No: still Plasma 5 (the installer stops without changing anything) |
| GNOME, XFCE, Hyprland and others | No |

If you try another distro, please open an **Issue** and say how it went.

### What has it been tested on?

One computer: a Framework Laptop 13 Pro (Intel Arc graphics) with one 2880x1920 screen at 200%, running CachyOS and
Plasma 6.8.4 on Wayland. The installer is also tested in a hidden Plasma session, including two screens and 1920x1200 at
100%.

Not tested yet: other distros, X11, NVIDIA or AMD graphics, and other Plasma 6 versions (the volume pop-up and widgets are
the likeliest to break).

### What does it change?

KDE's colours, icons, pointer, fonts, title bars, animations, splash screen, volume pop-up, some Dolphin settings, and four
shortcuts (Alt+Space, Super+H, Super+T, Super+Shift+T for Edit Tiles). Everything goes in your home folder. The only system
changes are the extras you tick: a few packages, and small udev rules that let dictation type and start a Framework fan.
The lock and login screens are left alone.

### What gets sent online?

- Your city, to [open-meteo.com](https://open-meteo.com), if you set one for the weather
- The song's title, artist and length, to [LRCLIB](https://lrclib.net), for lyrics
- A version check to GitHub, when you open **Updates** in Dot Settings
- The dictation models are downloaded once from Hugging Face

Dictation, Dot Search and the music-reactive wallpaper work entirely on your computer.

### Can I look at the code before running it?

Yes. Read [get.sh](get.sh) and [install.sh](install.sh), or download it with git and run it yourself:

```
git clone https://github.com/BocchiTheRockEnjoyer/dotware.git
cd dotware
./install.sh
```

`./install.sh --help` lists options for installing without the choices page (for example `--yes --glow --extras`).

### How does light mode work?

Everything follows KDE's light/dark switch, including the terminals and the wallpaper. Light mode is in beta: it works, but
it's less polished than dark.

### Can I change the accent colour from a terminal?

```
~/.local/bin/framework-dots-accent '#39ff14'
~/.local/bin/framework-dots-accent purple
~/.local/bin/framework-dots-accent reset
```

`~/.local/bin/framework-dots-settings --help` lists every other setting you can change from a terminal.

### What do the terminal looks include?

Themes for Ghostty, kitty, Konsole, Alacritty, fish, fastfetch (three designs), btop, cava, bat, delta, lazygit, fzf, eza,
micro and Neovim. It never replaces your own configs: for git, Alacritty and Ghostty it adds one include line, which the
uninstaller takes out. It doesn't install the programs themselves. Run `cava-dots` for a dotted music visualiser.

The terminals are slightly see-through (85%). For a solid background, set the opacity to 1 in
`~/.config/ghostty/framework-dots.ghostty`, `kitty.conf`, or Konsole's profile.

### What are the extras?

Things the installer can do with your password, if your computer is missing them:

- **Dictation:** installs whisper-cpp and ydotool, and a rule that lets ydotool type
- **Fan:** lets dictation start a Framework laptop's fan
- **Glass Dolphin:** installs Kvantum, for Dolphin's frosted-glass look
- **Dotted title bars:** installs KDE's Aurorae engine
- **Battery charge limit:** a rule that lets the battery pop-up stop charging at 80% (and on a Framework laptop, a
  kernel option that turns on the kernel's standard charge limit). If you also set a limit in the firmware setup, use one or the other.
- **Haptic touchpad:** a rule that lets Dot Settings set the touchpad's click force and haptic strength without
  `sudo` (Dotware sets them again after login and waking, since the touchpad forgets them)
- **Framework 13 Pro speakers:** installs EasyEffects, for the speaker preset (see [audio](audio/README.md))

Skipped them? **Dot Settings** → **Updates** → **Extras**.

<details>
<summary><b>Older moving wallpaper (Waywallen)</b></summary>

Before the built-in wallpaper, it ran in a free app called [Waywallen](https://github.com/waywallen/waywallen). That uses
several times more power, so the built-in one is better for most people.

1. Run the installer with `--wallpaper waywallen` (or `./wallpaper-setup.sh` from a git download). It downloads about 235 MB.
2. Open **Waywallen**, click the **puzzle piece**, and install `web-wallpaper-plugin.zip` from your **Downloads** folder.
3. Under **Wallpapers**, click the **drive icon**, add the **FrameworkDots-Wallpapers** folder from your home folder
   (choose **Workshop** if asked), and refresh.
4. Right-click the desktop, choose **Desktop and Wallpaper**, set **Wallpaper type** to **Waywallen**, then pick
   **Dot Matrix Black Hole** in Waywallen.

</details>

### For tinkerers

`sources` has the scripts that drew the icons and the wallpaper's shader code. The colours: orange `#F3531A`, boards
`#0C0C0C`, outline `#4A4A4A`, graphite `#252525` and `#1A1A1A`.

## Credits and licence

- Design inspired by [Nothing](https://nothing.tech)'s dot-matrix style
- The lyrics board and dunes wallpaper are inspired by [seg6](https://github.com/seg6)'s
  [folio shell](https://github.com/seg6/dotfiles). The code here is our own.
- Made with help from [Claude Code](https://claude.com/claude-code)
- [KDE](https://kde.org): Plasma and Breeze. `osd/OsdItem.qml` is modified from Plasma (GPL-2.0-or-later)
- Fonts: [Space Mono](https://fonts.google.com/specimen/Space+Mono), [Newsreader](https://github.com/productiontype/Newsreader)
  by Production Type, and **FD Dots**, modified from [Doto](https://github.com/oliverlalan/Doto) by Óliver Lalan. All SIL Open
  Font License; see each folder in `fonts`.
- Framework logo shape from [Simple Icons](https://simpleicons.org)
- The Framework 13 Pro speaker preset is tuned from [stirlingsilver](https://github.com/stirlingsilver/fw13pro-customizations)'s
  V2 Loudness preset, shared on r/framework for others to build on

Licensed GPL-3.0-or-later, except where noted above. Not affiliated with Framework, Nothing, KDE or Anthropic.
