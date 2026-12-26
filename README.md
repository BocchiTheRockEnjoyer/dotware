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

## Install

You need **KDE Plasma 6** ([how to check](#will-it-work-on-my-computer)). Open a terminal (search the app menu for
**Konsole**), paste this and press Enter:

```
curl -fsSL https://raw.githubusercontent.com/BocchiTheRockEnjoyer/dotware/main/get.sh | bash
```

A window opens with a live picture of your desktop, which changes as you pick: a ready-made look or your own colour and
wallpaper, light or dark windows (or both, by the sun or at set times), how big everything is, where the bar goes and
what's in it, the app menu, the apps in the dock, which widgets you want, and a 12 or 24-hour clock. You can keep your own
icons, fonts and pointer. It also shows Dotware's shortcuts, and which of them something else is using already.

Your desktop starts empty. Widgets you have now are taken off unless you untick that, and uninstalling puts them back.
Nothing changes until you press **Install**, and only the extras ask for your password.

<img src="preview/installer.png" width="100%" alt="The installer's window: a live picture of the desktop on the left, and wallpapers, their speed and brightness, and song lyrics to pick from on the right">

Prefer the terminal? Add `-s -- --text` to the end of the command. You get the same choices as a numbered page there, and
also when the window can't open (it needs `qt6-declarative`, or `qml-qt6` on Debian and Ubuntu).

Your own panels stay unless you tick **Take off my old panel**. If you have more than one, you pick which. Uninstalling puts
them back as they were.

There's no need to log out afterwards: everything reloads by itself. Your old settings are saved first. If you don't like
it, press **Put it all back** on the last page, or [uninstall it](#uninstall) later. To update, run the same command again, or use **Dot Settings** → **Updates**. It shows
what's new first, and keeps the style you have and anything you've changed since, like your fonts, icons or
shortcuts.

**Same setup on another computer?** Press **Copy my setup** on the last page, or **Copy command** in **Dot Settings** →
**Updates**. That gives you one command with all your choices in it, except your city.

## Features

- **Look:** dotted icons, pointer, title bars, splash screen and fonts, in dark and light, in any accent colour. The
  dotted window buttons reach GTK 4 apps, Firefox-based browsers and Chrome-based ones too
- **Top bar:** an app menu in five layouts, workspaces, music with a visualiser and speaker presets, clock and weather, focus timer, battery with a
  24-hour graph and a charge limit, Wi-Fi, notification center, dictation, and Claude Code and Codex usage
- **Dock and launcher:** a floating dotted dock and a full-screen app launcher
- **Desktop boards:** clock, music player, weather, calendar, notes, a countdown, your phone's battery (with a
  button that rings it), system graphs and a big visualiser
- **Moving wallpaper:** a black hole, swirl, dunes or a Game of Life that move with your music, with the song's lyrics floating in
  time, and pause behind windows
- **Windows:** they form from dots, dissolve, and pour into the dock; an optional glow follows the window you're using
- **Dot Search** (Alt+Space): apps, files, settings, bookmarks, maths and more, with a preview beside the results
- **Dictation** (Super+H): talk anywhere and the words are typed for you, on your own computer
- **Terminal:** themes for Ghostty, kitty, Konsole, Alacritty, fish, fastfetch, btop, Neovim and more; also Kate,
  Floorp, Firefox, LibreWolf and Waterfox. It never replaces your own configs, and doesn't install the programs. `cava-dots` is a dotted visualiser
- **Looks:** save your whole setup under a name, switch with one click and share it as a small file. They can also
  switch by themselves: at set times, with a monitor plugged in, or on battery
- **Dot Settings:** one window for all of the theme's options, with light by day and dark by night if you like
- **Framework Laptop 13 Pro:** an optional EasyEffects preset for clearer speakers (offered only on that laptop), and
  the haptic touchpad's click force and haptic strength in Dot Settings

## Screenshots

<details>
<summary><b>More screenshots</b> (widgets shown with Dense dots on, demo notifications and London weather)</summary>

<table>
<tr><td colspan="2" align="center" valign="top"><img src="preview/menu.png" width="100%" alt="The app menu in three of its layouts: Rail, Search first and Index"><br><sub>App menu: Rail, Search first and Index</sub></td></tr>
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

## Using it

### Dot Settings

Open **Dot Settings** from the app menu. Changes apply straight away, and the uninstaller still undoes them.

- **Looks:** save everything under a name, switch between setups with one click or let them switch by
  themselves, and share them as small files
- **Power:** Laptop (saves battery), PC (smoothest) or Auto (switches when you plug in), and 60 Hz on battery (about half
  a watt, half an hour a charge)
- **Windows:** the glow, gaps for tiled windows, each animation, Alt+Tab cards and title bars
- **Colours:** light or dark mode (or switching by itself at sunrise and sunset), and the accent colour (or match it to your wallpaper picture)
- **Desktop:** the wallpaper and its pattern, speed and brightness; the boards' style and the layouts of the weather, notes, system and phone boards; focus-round quiet and dimming; Dot Search options,
  each of its extras on or off (clipboard, money, quick answers, quit, windows, timers, quiet, contacts, recent files)
  and how many site searches it lists
- **Bar:** the app menu (Dot Menu in five layouts, or KDE's own) and what each pop-up shows. Battery: the pop-up's layout (Tiles, Cell, Dial or Small), the graph, this week, last sleep, busiest now (and how many), health, the
  low-battery glow and its level, and measuring sleep. Clock and weather: °C, °F or both, 12 or 24 hours, the date in the bar,
  the sun's path, the hourly and seven-day forecast, wind, humidity, UV and air pressure.
  Focus Timer: the pop-up's layout (Candle, Dial, Hourglass, Big time or Small), the three round lengths, the break and the week's tally. Wi-Fi: the band switch and VPN name.
  Notification center: each quick button. System monitor: the pop-up's layout (Tiles, Dials, Chip, Skyline or Small) and each part. Only widgets you have are listed
- **Dictation:** mode, language, staying cool and the fan
- **Terminal:** the fastfetch design, and its logo: your system's own, or a dotted Framework, TUXEDO, System76 or ThinkPad one.
  It keeps its own colours until you pick an accent colour
- **Touchpad:** click force and haptic strength (Framework Laptop 13 Pro's haptic touchpad)
- **Updates:** install a newer version, or the extras you skipped. After updating, the Doctor checks everything and
  only tells you if something needs a look (that can be turned off)
- **Doctor:** checks every part is installed and running, with a fix button where there is one and a report to copy.
  It also checks that your charge limit is in force, and what sleeping costs: if the laptop never reaches real
  hardware sleep (an HDMI or DisplayPort card often stops it), it says so

Anything Plasma, a pop-up or a widget's own **Configure** already changes (shortcuts, fonts, your city,
hiding things from the bar) stays there; Dot Settings has buttons that open the right page.

### The bar and desktop

- **Weather:** right-click the clock, choose **Configure** and type your city. Do the same for the weather board, which also has eight layouts there.
  When rain is coming in the next hour, the clock tells you once ("Rain in about 20 min") and shows falling dots
  next to the time until it's over (untick it in the same place).
- **Battery:** click it for a 24-hour charge graph, your average draw on battery this week (and how long a charge
  lasts at it), what the last sleep cost, what's busiest right now (click for the top five), power profiles and a
  switch to stop charging at 80%. **Charge to full this time** lifts the limit until the battery is full, for a
  long day out, then puts it back by itself. On a Framework laptop the switch isn't there: its controller only obeys
  the firmware setup's limit (press F2 while it starts, then **Advanced** → **Battery Charge Limit**).
- **Wi-Fi:** when your network has more than one band, the bottom of its pop-up switches it: Auto, 2.4 GHz (reaches
  further), 5 GHz or 6 GHz (faster). If the band you pick won't connect, it goes back to Auto.
- **Cup** (next to the battery): click it to keep the computer awake (no dimming or sleeping); it lights up while it's on.
- **Bell:** opens the notification center. Middle-click it for quiet mode.
- **Focus timer:** during a round, Do Not Disturb is on and other windows dim a little. Both can be turned off in
  Dot Settings. Under the timer, a column of dots a day tallies your rounds for the week, with your streak. Its
  **Today** tab is screen time: the apps you used most today, counted while the screen is unlocked and kept on your
  computer (untick it there to stop counting).
- **App menu:** the first button in the bar, or the **Super** key. Type to search, or use the arrow keys; right-click an app
  to add it to your favorites. It has five layouts, and **Dot Settings** → **Bar** also switches back to KDE's own menu.
- **App launcher:** the nine dots in the dock. Start typing to search; Esc closes.
- **Lyrics:** while a song plays, the moving wallpaper shows its words in time. Change their spot, size and lettering
  in the wallpaper's settings. To place them anywhere, or on another wallpaper, add the **Dot Board Lyrics** widget
  instead (click a line there to jump to it); the wallpaper's own lyrics step aside while it's there.
- **More boards:** right-click the desktop, choose **Add Widgets** and search for **Dot** (calendar, notes, visualiser,
  countdown, phone and system).
- **System board:** a city with a building for each processor core, whose windows light up as it works; the cars are your
  network traffic. Its settings have four more layouts: right-click it and choose **Configure**.
- **Notes board:** a checklist, one note to a line. Click a note to tick it and the pencil to write; right-click to remove the
  ticked ones. Its settings also have a receipt, sticky notes, a garden and plain text.
- **Phone board:** shows the battery and signal of a phone paired in KDE Connect. Click **RING** on it to find the phone.
  Its settings have five layouts: right-click it and choose **Configure**.
  If it says **BLUETOOTH**, the two aren't linked over Wi-Fi: put them on the same network, with any VPN
  on the phone off (or allowing local devices), or ringing may not get through.
  **ROUGHLY** means KDE Connect's battery reading is stuck, so it's Bluetooth's, which comes in coarse steps.
  If the phone only rings once you open it (Android 14 or newer), allow KDE Connect these in Android's settings: **Full
  screen notifications** and **Display over other apps** (both under **Special app access**), and background activity.
  Every board can be a card, bare dots, paper or round (Dot Settings → Desktop → **Board style**, or each board's own settings).
  Every board has a **Dense dots** option in its settings, and Dot Settings → Desktop has one for the bar's meters and pop-ups.
- **Move widgets:** right-click the desktop and choose **Enter Edit Mode**.
- **Remove your old panel:** right-click it, choose **Show Panel Configuration**, then **Remove**.

### Dot Search

**Alt+Space** opens it, with the apps you use most and your latest files. Type to find apps, windows, settings, any file (`pic beach`, or `in: poster` to look inside them), bookmarks, open tabs, maths, site searches, your
phone's contacts, your clipboard history (`clip`), money (`10 usd in eur`), Do Not Disturb (`quiet 1h`), timers
(`timer 10m tea`), your open windows (`win`), your looks (`look`), quick answers (`ip`, `disk`, `uptime`...) and `quit <app>`, with a
preview beside the list. KRunner stays on **Alt+F2**.
[More about Dot Search](docs/USAGE.md#dot-search)

### Dictation

Press **Super+H** anywhere and talk; the words are typed where your cursor is. It runs on your computer with
[whisper.cpp](https://github.com/ggml-org/whisper.cpp), so nothing is sent online.
[More about dictation](docs/USAGE.md#dictation)

### Window glow

Optional. A band of dots hugs the window you're using. It swarms across when you switch windows, chases windows you
drag, follows your desktop swipes, fills up during focus rounds and can pulse to music. It costs about half a watt.
[More about the glow](docs/USAGE.md#window-glow)

### Wallpaper

Six moving dot patterns (black hole, swirl, dunes, jet, life and weather), most of them moving with your music. They pause
behind windows.
Right-click the desktop and choose **Desktop and Wallpaper** to change them.
[More about the wallpaper](docs/USAGE.md#wallpaper)

### Shortcuts

| Keys | Does |
|---|---|
| Alt+Space | Dot Search |
| Super+H | Dictation |
| Super+T | Terminal (Ghostty, kitty or Konsole) |
| Alt+Tab | Window cards |
| Super+Alt+arrows | Jump to the window in that direction |
| Super+Shift+T | Edit Tiles |

The keyboard icon in the top bar lists the rest. Change them in System Settings → **Keyboard** → **Shortcuts**.

## Uninstall

```
bash ~/.local/share/framework-dots/uninstall.sh
```

Or press **Remove…** in **Dot Settings** → **Updates**. A window shows what goes, what comes back and what stays before
anything happens (add `--text` to do it in the terminal).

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

Still stuck? In **Dot Settings** → **Doctor**, press **Copy report**, then [open an issue](https://github.com/BocchiTheRockEnjoyer/dotware/issues/new/choose): the form asks for what it needs.

## FAQ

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

- Your city, to [open-meteo.com](https://open-meteo.com), if you set one for the weather (and for sunrise and sunset, if you let light and dark mode
  switch by themselves)
- The song's title, artist and length, to [LRCLIB](https://lrclib.net), for lyrics
- A version check to GitHub, when you open **Updates** in Dot Settings or run the installer again
- The dictation models are downloaded once from Hugging Face
- A request for the day's exchange rates to the [European Central Bank](https://www.ecb.europa.eu), when you type an
  amount of money in Dot Search (at most twice a day; what you typed isn't sent)

Dictation, the rest of Dot Search and the music-reactive wallpaper work entirely on your computer.

### Can I look at the code before running it?

Yes. Read [get.sh](get.sh) and [install.sh](install.sh), or download it with git and run it yourself:

```
git clone https://github.com/BocchiTheRockEnjoyer/dotware.git
cd dotware
./install.sh
```

`./install.sh --help` lists options for installing without any questions (for example `--yes --layout --look Tide --glow`).

### How does light mode work?

The windows turn a soft grey, and the desktop, bars, boards and pop-ups stay dark, so it's easy on the eyes. It follows
KDE's light/dark switch, including the terminals. Light mode is in beta: it works, but it's less polished than dark.

### Can I change the accent colour from a terminal?

```
~/.local/bin/framework-dots-accent '#39ff14'
~/.local/bin/framework-dots-accent purple
~/.local/bin/framework-dots-accent reset
```

`~/.local/bin/framework-dots-settings --help` lists every other setting you can change from a terminal.

### Can I make everything bigger?

Yes. Pick **Large** or **Larger** while installing, or later in Dot Settings under **Desktop**. It raises KDE's own
display scaling, so your apps get bigger too, and uninstalling puts it back.

### Can I make the terminals solid?

They're slightly see-through (85%). For a solid background, set the opacity to 1 in
`~/.config/ghostty/framework-dots.ghostty`, `kitty.conf`, or Konsole's profile.

### What are the extras?

Things the installer can do with your password, if your computer is missing them:

- **Dictation:** installs whisper-cpp, ydotool and wl-clipboard, and a rule that lets ydotool type
- **Fan:** lets dictation start a Framework laptop's fan
- **Glass Dolphin:** installs Kvantum, for Dolphin's frosted-glass look
- **Dotted title bars:** installs KDE's Aurorae engine
- **Battery charge limit:** a rule that lets the battery pop-up stop charging at 80%. Not offered on a Framework laptop,
  whose controller ignores the kernel's limit; set it in the firmware setup instead. (Older versions turned the kernel's
  limit on there anyway; running this extra once takes that back out.)
- **Haptic touchpad:** a rule that lets Dot Settings set the touchpad's click force and haptic strength without
  `sudo` (Dotware sets them again after login and waking, since the touchpad forgets them)
- **fastfetch:** installs it, for the terminal looks
- **Framework 13 Pro speakers:** installs EasyEffects, for the speaker preset (see [audio](audio/README.md))

Skipped them? **Dot Settings** → **Updates** → **Extras**.

### For tinkerers

`sources` has the scripts that drew the icons and the wallpaper's shader code. The colours: orange `#F3531A`, boards
`#0C0C0C`, outline `#4A4A4A`, graphite `#252525` and `#1A1A1A`.

## Credits and license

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
