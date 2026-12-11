# Dotware

A **Nothing-inspired rice** for your Linux desktop (**KDE Plasma 6**): dot-matrix everything, in black or white, with
grey and orange.

**Dark**

![Full desktop in dark mode](preview/desktop-dark.png)

**Light (beta)**

![Full desktop in light mode](preview/desktop-light.png)

**Any accent colour**

![Four desktops in green, blue, pink and purple](preview/accents.png)

**Moving wallpaper: black hole, swirl, dunes, black hole → disc, or a jet for tall screens**

![The swirl pattern of the moving dot wallpaper](preview/swirl.png)

| Dunes (livelier while music plays) |
|:---:|
| <img src="preview/dunes.png" width="400" alt="Dunes pattern: drifting dotted haze at the foot of the screen"> |

**Windows and terminal**

![Dotted title bars, fastfetch, a music visualiser and btop](preview/windows.png)

**App launcher**

![Full-screen app launcher with dotted search](preview/launcher.png)

### Widgets

Pictures use demo music and notifications, London weather, and sample Claude usage and slider levels.

**Clock, calendar and weather**

<img src="preview/weather.png" width="760" alt="Weather and calendar popup">

| Music player | System monitor |
|:---:|:---:|
| <img src="preview/music.png" width="330" alt="Music player popup"> | <img src="preview/system.png" width="330" alt="System monitor popup"> |

**Desktop clock and player**

<img src="preview/boards.png" width="420" alt="Desktop clock and media player">

**More boards: calendar, notes and visualiser** (add them from Add Widgets; click the visualiser for another style)

<img src="preview/boards-more.png" width="640" alt="Dotted calendar, notes and visualiser boards">

**Keyboard shortcuts**

<img src="preview/shortcuts.png" width="640" alt="Keyboard shortcuts popup in two columns">

**Visualiser styles** in the bar: Bars, Mirror, Peaks, Wave and Sparkle. Click the visualiser to switch.

<img src="preview/visualisers.png" width="600" alt="Five dotted visualiser styles">

**Battery**: charge over the last 24 hours, power profiles and keep awake

<img src="preview/battery.png" width="640" alt="Battery pop-up with a dotted 24-hour charge graph, in dark and light">

| Notification center | Volume pop-up |
|:---:|:---:|
| <img src="preview/center.png" width="360" alt="Notification center with toggles, sliders, accent colours and notifications"> | <img src="preview/volume.png" width="320" alt="Volume pop-up"> |

| Notification pop-ups | Focus timer, timer and stopwatch |
|:---:|:---:|
| <img src="preview/popups.png" width="330" alt="Notification pop-ups"> | <img src="preview/timer.png" width="310" alt="Timer popup on the stopwatch tab"> |

**Weather board**

<img src="preview/weather-board.png" width="420" alt="Dotted weather board">

**Lyrics board**

| Dot lettering | Serif italic option |
|:---:|:---:|
| <img src="preview/lyrics.png" width="400" alt="Lyrics in dotted capitals floating over the dunes wallpaper"> | <img src="preview/lyrics-serif.png" width="400" alt="Lyrics in serif italic floating over the dunes wallpaper"> |

**Alt+Tab**

![Alt+Tab window cards](preview/alttab.png)

**KRunner**

<img src="preview/krunner.png" width="560" alt="KRunner with a dotted search field">

**Pointer**

<img src="preview/pointer.png" width="640" alt="Black and white dotted pointers">

**Konsole and Alacritty**

![Konsole and Alacritty in the Dotware colours](preview/terminals.png)

**Editor and terminal tools**

![KWrite, delta, lazygit and eza](preview/tools.png)

**Claude Code usage**

<img src="preview/claude.png" width="310" alt="Claude Code usage popup">

## Features

| | |
|---|---|
| **Light and dark** | Everything follows KDE's light/dark switch (light mode is in beta) |
| **Any accent colour** | Pick one in Dot Settings; it recolours icons, widgets, windows, terminal and wallpapers |
| **Top bar** | Workspaces, keyboard shortcuts, system monitor, music with five visualiser styles, clock, focus timer with countdown timer and stopwatch tabs, Claude Code usage, battery (a green wave runs through it while charging; click for a 24-hour charge graph, power profiles and keep awake), a network icon that a VPN kill switch can't confuse, dictation (Super+H) and notification center |
| **Dock** | Floating, dotted, with one-dot indicators for open apps |
| **App launcher** | Full screen, with search, categories and favorites |
| **Desktop boards** | Dotted clock, music player, timed lyrics, animated weather with a five-day view, calendar, notes and a big visualiser |
| **Notification center** | Quick toggles, volume and brightness sliders and notification history |
| **Pop-ups** | Matching notifications and a dotted volume/brightness pop-up |
| **Windows** | Dotted title bars (close, maximise and minimise fill red, green and yellow on hover) and Alt+Tab cards |
| **Animations** | Windows form from dots, dissolve when closed, break into dots when maximised, and pour into the dock when minimized; switching desktops sweeps them out and in, following your fingers on a three- or four-finger swipe |
| **Window glow** | Optional: a narrow dotted band around the window you're using; switch windows and it flies over like a swarm of bees |
| **Dot Search** (Alt+Space) | A search that reads as a sentence, floating over the dimmed desktop: "Open fir\|efox, Web Browser." Same results as KRunner: apps, windows, settings, maths, files, plus your browser's bookmarks and open tabs, recent files and folders, site search by keyword (`yt cats`), Slack channels and people, and calling or texting your phone's contacts through KDE Connect. Optionally opens when you type on the desktop too |
| **Dictation** (Super+H) | Talk anywhere and the text is typed where you are. Hold the keys while you talk, or tap to start and stop. Runs on your computer with whisper.cpp; a live mode shows your words as you talk |
| **Pointer** | Black and white dots, with animated busy pointers |
| **Icons** | Dotted system, tray, folder, file-type and device icons |
| **Fonts** | Space Mono, FD Dots for dotted text, and Newsreader as a lyrics option |
| **Terminal** | Ghostty, kitty, Konsole, Alacritty (all with a frosted-glass background), fish, fastfetch, btop, cava, bat, delta, lazygit, fzf, eza, micro and Neovim |
| **Editors** | Kate and KWrite themes |
| **Browser** | Optional Floorp theme |
| **Wallpapers** | A moving dotted black hole, swirl or dunes, or a black hole that dives into its disc while music plays (and a jet for portrait screens), that pauses behind windows (in light mode the hole stays dark), plus stills in dark and light |
| **Splash screen** | Dotted, in dark and light |
| **Dot Settings** | One window for the window glow, gaps, animations, accent colour, light/dark, wallpaper, typing on the desktop, dictation and fastfetch; for the rest it says where Plasma keeps it |
| **Installer** | One command and one page of choices; saves your settings first, with an uninstaller. Only the extras you tick (dictation's packages, Kvantum, Aurorae) ask for your password, once |

The lock and login screens are left alone. Everything installs in your home folder, so no system files are changed, except
the extras you tick under **Needs your password once**: a few packages, and small rules that let dictation type and start a
Framework laptop's fan.

New to Linux? This guide assumes no experience. Copy each grey box into a terminal and press Enter.

1. [Will it work on my computer?](#1-will-it-work-on-my-computer)
2. [Install the theme](#2-install-the-theme)
3. [Add the bar, dock and widgets](#3-add-the-bar-dock-and-widgets) (optional)
4. [Set the wallpaper](#4-set-the-wallpaper)
5. [Undo everything](#5-undo-everything)
6. [Something went wrong](#6-something-went-wrong)

---

## 1. Will it work on my computer?

You need **KDE Plasma 6**. To check, open the app menu, search for **About this System**, and look for
**KDE Plasma Version**. If it starts with 6, you're fine. It won't work on GNOME, Cinnamon or XFCE.

### Which distros?

The installer doesn't use a package manager. It only copies files into your home folder and uses KDE's own tools, so
what matters is having **Plasma 6**, not which distro you run.

| Distro | Works? |
|---|---|
| CachyOS | Yes: it was made and tested on it |
| Arch, EndeavourOS, Manjaro, Garuda | Should work (Plasma 6, same layout as CachyOS) |
| Fedora KDE 40 or newer, openSUSE Tumbleweed | Should work |
| KDE neon, Kubuntu 25.04 or newer | Should work |
| Debian 12, Ubuntu or Kubuntu 24.04 LTS | No: they still have Plasma 5. The installer stops without changing anything |
| Anything without KDE (GNOME, XFCE, Hyprland and so on) | No, though the still wallpapers are just pictures |

Only CachyOS has actually been tried. If you use another one, please say how it went in an **Issue**.

### Tested on

I built this on **one computer**, and that's the only one it has been used on:

| | |
|---|---|
| **Computer** | Framework Laptop 13 Pro (Intel Core Ultra X7 358H, Intel Arc B390 graphics, 32 GB RAM) |
| **Screen** | One built-in screen, 2880x1920 at 200% scale |
| **Distro** | CachyOS (based on Arch), kernel 7.3.8 |
| **Desktop** | KDE Plasma 6.8.4 on Wayland (Qt 6.12, KDE Frameworks 6.32) |
| **Moving wallpaper** | Built in. The optional Waywallen version: Waywallen 0.6.1, KDE plugin 0.4.6, web wallpaper plugin 0.3.4 |

**Not tested:**

| | What to expect |
|---|---|
| Other distros | Should work with Plasma 6; see [Which distros?](#which-distros) |
| Other Plasma 6 versions | Most things should work. The volume pop-up and widgets are the likeliest to break |
| X11 | Unknown |
| Several screens | Tried on two hidden test screens: the bar, dock and desktop boards go on the main screen, and every screen gets the moving wallpaper (each pauses by itself). Portrait screens get the Jet |
| 100% or 125% scale | Looked right on a hidden 1920x1200 test screen. At 100%, small icons are more like lines than dots |
| NVIDIA or AMD graphics | Should be fine, but only Intel graphics have been tried. For the Waywallen version, see Waywallen's notes on NVIDIA |
| Plasma 5, GNOME, XFCE, Hyprland and others | Won't work, though the still wallpapers are just pictures |

The installer and uninstaller were also tested in a fresh, hidden Plasma session on the same computer, but not yet by a real
new user.
If you try it on something else, please open an **Issue** and say how it went.

## 2. Install the theme

**Open a terminal:** open the app menu, type `konsole`, and press Enter. Any terminal will do.

**Copy this in and press Enter:**

```
curl -fsSL https://raw.githubusercontent.com/BocchiTheRockEnjoyer/dotware/main/get.sh | bash
```

It downloads the theme and shows one page of choices: the bar and dock, the wallpaper, the window glow, the terminal looks,
the Floorp theme if you use Floorp, and the extras your computer is missing (dictation, the glass Dolphin, the dotted title
bars). Type a number and press Enter to tick or untick it; press Enter on its own to install. Nothing changes until then.
Only the extras under **Needs your password once** ask for your password, all in one go; untick them and it never asks.
Don't put `sudo` in front. When it says **Done**, it's ready: the bar, widgets, glow and
animations reload by themselves, so there's no need to log out. Reopen any apps that were open to see the new fonts and
colours in them. Updating works the same way (run the same command again, or use **Dot Settings** → **Updates**), and keeps what you changed in **Dot Settings**.

<details>
<summary><b>Rather look before you run it?</b> Download it with git instead</summary>

Running a script straight from the internet means trusting whoever wrote it. You can read [get.sh](get.sh) and
[install.sh](install.sh) first, or download everything and run it yourself.

Install git:

| System | Command |
|---|---|
| Arch, CachyOS, EndeavourOS, Manjaro | `sudo pacman -S git` |
| Fedora | `sudo dnf install git` |
| Ubuntu, Kubuntu, KDE neon, Debian | `sudo apt install git` |

It asks for your password. Nothing appears while you type it; that's normal. Then:

```
cd ~
git clone https://github.com/BocchiTheRockEnjoyer/dotware.git
cd dotware
./install.sh
```

`./install.sh --help` lists options for skipping the questions.

</details>

> **What it changes:** KDE colours, icons, pointer, fonts, four keyboard shortcuts (Alt+Space moves from KRunner to Dot Search, Super+H dictates), the network icon in the tray, title bars, window animations, splash screen, the volume pop-up and some Dolphin (file manager) settings,
> plus your **kitty** terminal settings if you say yes. It saves your old ones first, in
> `~/.local/share/framework-dots-backup-…`, so you can [undo it](#5-undo-everything).
> `~` means your home folder.

## 3. Add the bar, dock and widgets

Optional: it's the first line on the installer's page. If you unticked it, run the installer again and tick it; it won't add a second set. Afterwards:

- **Remove your old panel:** right-click it, choose **Show Panel Configuration**, then **Remove** or **Delete**.
- **Keep apps in the dock:** open an app, right-click it in the dock, choose **Pin to Task Manager**.
- **Lyrics board:** while a song plays, its words float on the wallpaper in time. The line being sung is bright and the
  others fade. Click a line to jump to it (if the player allows). It hides itself when nothing is playing, or when the song
  has no timed lyrics. With the **Black hole → Disc** wallpaper it only shows once you've dived into the disc: its dots
  rise out of the horizon with the disc's flow and gather into the words, and drop back into it, drifting right, when the music stops or you zoom out (turn that off in its settings). Lyrics come from [LRCLIB](https://lrclib.net), a free lyrics library, so the song's title, artist and
  length are sent there. Resize it to change the size of the words. Right-click it and choose **Configure** to change the
  lettering (dots, serif italic or your system font), how much it quiets the wallpaper behind the words, or the timing.
- **Turn on weather:** right-click the clock in the top bar, choose **Configure**, and type your city. Do the same for the
  **weather board** on the desktop. Click the board to see the next five days.
  Your city is sent to [open-meteo.com](https://open-meteo.com); without one, nothing is sent.
- **Move the desktop widgets:** right-click the desktop, choose **Enter Edit Mode**, and drag them.

The bell opens the **notification center**: Wi-Fi, Bluetooth, quiet mode, night light and dark mode, plus volume and
brightness. Middle-click it for quiet mode. To hide KDE's own bell, right-click the tray arrow, choose
**Configure System Tray**, then **Entries**, and set **Notifications** to **Always hidden**. Pop-ups still appear.

While the laptop charges, a green wave runs through the battery icon. Click the **battery** for your charge over the last 24 hours (orange where it was charging), the power profile
(**Saver**, **Balanced** or **Fast**) and **Awake**, which stops the laptop dimming, locking and sleeping. The coffee cup next
to the battery does the same: it lights up while it's on. Power profiles need `power-profiles-daemon`, which most distros have.

The right end of the bar reads, from the corner: Show Desktop, the battery, Wi-Fi, Bluetooth, the bell, dictation, the
Claude usage, the focus timer, and the tray's arrow, which holds every other tray icon. The **Wi-Fi** icon is the theme's own (**Dot Network**). It shows your Wi-Fi signal, with a lock while a VPN
is on, and click it to switch networks. It replaces KDE's network icon, which shows "no network" while a VPN kill switch
(Proton VPN's, for example) is on. The uninstaller puts KDE's back.

**Dictation:** press **Super+H** (the Windows-logo key and H) anywhere and talk. Tap it to start and tap again to finish, or hold it while you talk and
let go. The text is pasted where you're typing. A dotted level meter shows in the tray while it listens. Speech is turned
into text on your computer by [whisper.cpp](https://github.com/ggml-org/whisper.cpp), so nothing is sent online. It needs
the `whisper-cpp` and `ydotool` packages: tick **Dictation** on the installer's page (or later in **Dot Settings** →
**Updates** → **Extras**) and it installs them, plus the rule ydotool needs to type, if your system lacks it. The first time, it downloads
the speech model (about 550 MB). For words as you talk, click the microphone in the tray (or find it under the tray's
arrow) and choose **Live**: a bubble shows what you're saying, and the text is ready sooner when you finish. Live
text uses a smaller English-only model (about 190 MB), so it's a little less accurate.

**On a Framework laptop**, tick the fan on the installer's page (or press **Allow** in **Dot Settings** → **Dictation**), and
the fan starts while you talk, so it's already moving when whisper makes the CPU hot (a steady 40%; change it with `fan=60`
and so on, or `fan=no`); afterwards the laptop's own fan curve takes over again. From a terminal it's
`sudo framework-dots-fan-access` (and `--remove` to undo it). For hardly any heat at about half the speed, put `cool=yes` in the settings
file below (power-saver mode while it works). Change the shortcut in **System Settings → Keyboard → Shortcuts → Dotware** (KDE lists Super as Meta there). To
pick a language instead of detecting it, use **Dot Settings** → **Dictation** (it also has the mode, staying cool and the fan),
or put `language=en` (or another code) in `~/.config/framework-dots/dictate`.

The nine dots in the dock open the **app launcher**. Just start typing to search, or use the arrow keys, **Tab** for the next
category, **Enter** to open and **Esc** to close. Right-click an app to add it to your favorites.
If your dock was made by an older version, right-click its nine dots, remove them, then add **Dot Launcher** from **Add Widgets**.

You can also add single widgets: right-click the desktop, **Add Widgets**, and search for **Dot**. Three boards aren't added
by default: **Dot Board Calendar**, **Dot Board Notes** (click it and type; it saves by itself) and **Dot Board Visualiser**
(it moves while music plays; click it for another style).

Most boards (the clock, calendar, notes, weather, media and visualiser) have a **Dense dots** setting: right-click the board,
**Configure**, and tick it for four times the dots (same pictures and digits, finer dots, and finer letters on the clock,
calendar and weather). An older **Dense Dot Clock** on your desktop becomes a Dot Board Clock with Dense dots when you update.

### Dot Settings

Open **Dot Settings** from the app menu (or run `framework-dots-settings`) to change the theme's own options without a
terminal. Changes apply straight away, and the uninstaller still undoes them.

- **Power:** **Laptop** (easy on the battery: the wallpaper at 20 frames a second and paused on battery, the glow
  updating twice a second), **PC** (smoothest: 60 frames a second, never paused for the battery, the glow 8 times a second),
  or **Auto**, which switches to Laptop a few seconds after you unplug and to PC when you plug in.
- **Windows:** the window glow and how often it updates once settled, gaps for tiled windows and their size, each dotted animation (switch one off and KDE's
  own takes its place), and the dotted Alt+Tab cards and title bars.
- **Colours:** light or dark mode, and the accent colour (the presets, any #rrggbb, or the colour picker). While the colour
  changes, a dithered loading wheel of dots covers the screen, since KDE repaints everything a few times on the way.
- **Desktop:** the moving dots or the black hole picture; the wallpaper's pattern, frames per second, speed, brightness,
  pausing on battery, moving with the beat and weather (for every screen at once); Dense dots on every board; quiet focus
  rounds (on unless you switch it off: a **Focus Timer** round turns on Do Not Disturb until it ends, and the break turns it off again);
  dimming during focus rounds (on unless you switch it off: the windows you're not using fade a little); KDE's own
  bell in the tray; whether typing on the desktop opens Dot Search; and the Slack and contacts lists Dot Search uses.
- **Dictation:** Accurate or Live, the language, staying cool, and the fan (on a Framework laptop).
- **Terminal:** the fastfetch design (dots, compact or minimal).
- **Updates:** whether a newer version is on GitHub, and a button that installs it (or run `framework-dots-settings update now`).

Shortcuts, fonts, icons, the pointer, each widget's own options and different wallpaper settings per screen stay in
Plasma's own settings, which handle them best. Dot Settings says where each one is, with a button that opens the right page.

From a terminal: `framework-dots-settings get` lists everything, and `framework-dots-settings set glow off` (or
`gap 14`, `fx.desktops off`, `accent purple`, `wp.Pattern swirl`, `mode light`, ...) changes one. `framework-dots-settings --help` lists the rest.

### Light and dark mode

> **Light mode is in beta.** Dark mode is the main look and the one that gets the most care. Light mode works, but
> it's less polished and can be harsh on the eyes, so expect rough edges.

Both are included and follow KDE's light/dark switch. That includes Ghostty, kitty, btop, the terminal looks and the Floorp
theme; btop changes the next time you open it. You can also pick **Dotware** or **Dotware Light** in
System Settings → **Global Theme** (leave the layout option unticked).
The moving wallpaper switches too (untick **Follow light and dark mode** in its settings to stop that).
Still pictures don't; there's a light one called `dot-matrix-blackhole-light.png`.

### Accent colour

Don't want orange? Open **Dot Settings** → **Colours** and pick one of the presets, any #rrggbb, or one from the colour picker.
Or use a terminal:

```
~/.local/bin/framework-dots-accent '#39ff14'
~/.local/bin/framework-dots-accent purple
~/.local/bin/framework-dots-accent reset
```

It recolours the icons, widgets, windows, terminal looks, wallpapers and Floorp theme. Everything changes within a few seconds, without restarting. Open apps such as
Floorp and btop need reopening. Very dark colours are lightened so you can see them on black.

### Alt-Tab and editors

**Alt+Tab** shows the windows on your desktop as cards; keep holding Alt and press Tab to move along. **Super+Alt+arrow keys** jump to
the window in that direction, and **Alt+\`** goes through the windows of the same app. The keyboard icon in the top bar lists the rest.
To change Alt+Tab, go to System Settings → **Window Management** → **Task Switcher**.

**Super+T** opens a terminal: Ghostty if you have it, then kitty, otherwise Konsole. KDE's **Edit Tiles** moves to **Super+Shift+T**. The installer
only does this if both are still KDE's defaults, and the uninstaller puts them back. Change them in System Settings → **Keyboard** → **Shortcuts**.
Kate and KWrite pick up the matching editor theme by themselves, unless you've chosen one.

To open the app launcher with the **Super** (Windows-logo) key: right-click its nine dots, choose **Configure**, then **Keyboard Shortcuts**,
click the button and press Super (KDE calls it Meta). Say yes to reassigning it. **Alt+F1** still opens KDE's menu.

### Dot Search, KRunner and the pointer

**Alt+Space** opens **Dot Search**: what you type becomes a sentence, like *Open fir|efox, Web Browser.*, with the rest of the
best match in faint italics (**Tab** finishes the word). Below it are the other matches, each labelled with where it came from:
an app, an open window ("Go to …"), a setting, a file, or maths (*Copy 12\*7 = 84.*). **↑ ↓** choose, **Enter** opens,
**Esc** closes. It uses KRunner's own search, so the results are the same. The last row searches the web in your
browser; with a Firefox-based one (Floorp, Firefox, LibreWolf, Zen) it uses the browser's own search engine. The dock's grid button still opens the full launcher.

With a Firefox-based browser, Dot Search also finds your **bookmarks** (by title or address; nothing to set up). To find
**open tabs** and jump straight to one, add KDE's [Plasma Integration](https://addons.mozilla.org/firefox/addon/plasma-integration/)
add-on to the browser (it also puts the browser's media and downloads in KDE's controls).

It also knows your **recent files and folders** (whatever KDE recorded as opened: Dolphin, the file picker, Gwenview and
so on). Before you type, the latest few are listed; as you type, matching folders and files join the results. Folders
open in Dolphin, files in their usual app.

Below the web search are rows that search a site directly (YouTube, Amazon, GitHub, Reddit, Spotify, eBay, Wikipedia,
the Arch Wiki). Each has a keyword that puts it first: `yt lofi`, `am usb c hub`, `gh kitty`, `r`, `sp`, `eb`, `w`, `aw`.
To choose your own, write them in `~/.config/framework-dots/search-sites`, one per line: a keyword, a name, and the
address with `%s` where the words go, e.g. `ik  IKEA  https://www.ikea.com/us/en/search/?q=%s`.

With the Slack app installed, your **Slack workspaces** show up too, and you can add **channels and people**: in Slack,
right-click one, choose **Copy link**, and put a name and the link on a line in `~/.config/framework-dots/slack-links`
(e.g. `standup  https://myteam.slack.com/archives/C0123ABCD`). Typing the name opens it straight in the app.

With a phone paired through **KDE Connect** (over Wi-Fi, or Bluetooth where the network keeps devices apart), its
**contacts** show up: type a name for **Call** (the phone opens its dialer with the number) or **Text**, or write
`text sam running late` to send that text through the phone (only when you press Enter on it). The phone's KDE
Connect app needs permission to read contacts, and to send texts. If the contacts never arrive (KDE Connect's Bluetooth
link can't carry a long contact list), export them from the phone's Contacts app as a `.vcf` file and put it in
`~/.local/share/framework-dots/contacts/`; calls and texts still go through the phone.

KRunner itself stays, on **Alt+F2** and the Search key. The installer also asks whether **typing on the desktop** should open
Dot Search instead of KRunner (off unless you say yes; add `--desktop-search` to choose it without the question). If yes,
a small helper answers in KRunner's place; KRunner isn't changed or removed, and uninstalling brings it back. Then Alt+F2
opens Dot Search too.

The dotted highlight also appears in KDE's own pop-up lists.
To change the pointer or its size, go to System Settings → **Cursors**. Switching between light and dark sets the dotted one again.

### Window animation

Windows form from dots when they open, dissolve when they close, break into dots while they grow or shrink when maximised,
and pour into the dock when minimized. Switching desktops sweeps the old windows away as dots and forms the new ones behind.
Switch any of them off in **Dot Settings** → **Windows**, and KDE's own takes its place. Or go to System Settings →
**Window Management** → **Desktop Effects**, and pick another under
**Window Open/Close Animation**, another maximize or minimize effect under **Appearance**, or another **Virtual Desktop Switching Animation**.

### Window glow

The installer asks about this; it's off unless you say yes.

- A narrow dithered band of dots in your accent colour hugs the window you're using, drawn above your other windows.
- When you switch windows it lifts off as a swarm of dots, gathers into a swirling ball, and settles round the new
  window, like bees moving house. It takes under a second.
- When you drag or resize a window, the band breaks into dots that chase it like a trailing swarm, then settle back
  into the band when you let go.
- While a **Focus Timer** round (or its countdown timer) runs, the band fills up clockwise from the window's top-left corner like a progress ring
  (the part still to go is faint), and when the time is up the dots burst out and settle back in.
- When a notification pops up, a small stream of dots flies out from under the bell and lands round it.
- When a window in the background asks for attention (a finished download, a chat message), a stream of dots flies to it,
  or to its button in the dock if it's minimised or on another desktop.
- When the battery falls to 10%, the band blinks red twice and bursts once.
- It stays under the top bar, the dock, tray pop-ups, menus and notifications, and hides while a window fills the
  screen.
- Windows you tile with **Super + arrow keys** get a 10 px gap, so the glow has room. Tiles you set up yourself with
  **Super+T** keep their own padding.
- Once settled it updates twice a second (change it in **Dot Settings** → **Windows**, or pick **PC** under **Power**).
- It costs about half a watt on a Framework 13 (8.3 W → 8.9 W at idle, so roughly 7% shorter battery life when idle).
- It's two small KWin scripts, **Dot Glow** and **Dot Gaps**. Switch either on or off, or change the gap, in
  **Dot Settings** → **Windows**.

## 4. Set the wallpaper

The installer asks about this. Say yes to the **moving dot wallpaper**, or no to get the still picture instead.

### Moving dot wallpaper

A dotted black hole that slowly turns, drawn by your graphics card. Its gas orbits by Kepler's law, and its bending of light shows the far side of the disc over the top. (A real disc would also be brighter on the side coming towards you; it's kept evenly lit because it looks better as a wallpaper.) It's built into the theme, so there's nothing to download.

- It **pauses by itself** when windows cover the desktop: a maximised or full-screen window, or windows side by side.
- It follows **light and dark mode** and your **accent colour**.
- **Weather (beta, off by default):** it can show the weather where you are: grey streaks of rain (heavier when it pours,
  with faint lightning in a storm) or slowly drifting snowflakes. It takes the weather from the **Dot Board Weather**
  widget, so that needs to be on your desktop with your city set. Turn it on with **Weather** in the wallpaper settings.
- To change it, right-click the desktop and choose **Desktop and Wallpaper**. Here you can pick another pattern, and change the
  speed, brightness and frames per second. You can also pause it on battery.
  - **Swirl:** dots drifting out on a tilted spiral.
  - **Dunes:** drifting dotted haze at the foot of the screen. While music plays the dunes rise, glow and churn faster, and
    embers drift up out of them. They also move with the music itself: the bass lifts and brightens them, and every kick,
    snare or clap makes the crests flare and sends a spray of sparks up out of them. To hear it, a small script taps the sound going to your speakers through
    `parec` (part of PipeWire's Pulse support), only while music plays and at least half of the desktop shows. It keeps no
    sound and sends nothing anywhere; it only passes loudness, bass and hits to the wallpaper. Turn it off with
    **Move with the beat** in the wallpaper settings.
  - **Black hole → Disc:** the black hole, until music has played for a second and a half; then you dive into the bottom of its
    glowing ring, which flattens into a horizon as you close in, and come out level with it, inside the accretion disc:
    glowing gas streaming sideways as it orbits, sheared into long filaments. With music the gas flows faster and glows
    brighter, the horizon pulses with the bass, and every kick, snare or clap sets off a flare and sends a ripple across
    the disc towards you (real discs flare like this). When the music has
    been stopped for 4 seconds, you rise back out. Gaps between songs and quick play/pause presses don't set it off,
    and if the music changes its mind halfway, the move just turns round.
  - **Jet:** for tall (portrait) screens. A black hole seen from the side, its disc a thin glowing band across the middle,
    firing a jet straight up and down out of its poles, as real ones do (M87's is about 5,000 light-years long). Bright
    knots drift out along the beams. With music the jets swell and stream faster, and every kick, snare or clap flashes
    the core and fires a bright knot up and down them.
  - **Tall screens: Auto** (on by default) shows the Jet on any portrait screen, whatever you picked for the wide ones.
    So a laptop with a vertical monitor beside it gets the black hole on the laptop and the jet on the monitor.

To turn it on later: right-click the desktop, choose **Desktop and Wallpaper**, set **Wallpaper type** to **Dotware**, and
click **Apply**.

### Still picture

1. Right-click the desktop and choose **Desktop and Wallpaper**.
2. Click **Add Image** and open **Pictures → Wallpapers** in your home folder.
3. Pick **dot-matrix-blackhole.png** and click **Apply**.

Or use one command:

```
plasma-apply-wallpaperimage ~/Pictures/Wallpapers/dot-matrix-blackhole.png
```

<details>
<summary><b>Older moving version with Waywallen</b> (reacts to music; uses more battery)</summary>

Before the built-in one, the moving black hole ran in a free app called [Waywallen](https://github.com/waywallen/waywallen).
It can react to music, but it runs a web browser in the background, so it uses several times more power. You **don't** need
Steam or Wallpaper Engine.

**Step 1. Get the apps.** Run the installer with `--wallpaper waywallen` (or run `./wallpaper-setup.sh` if you used git).
It downloads about 235 MB and checks that the files are genuine. The taskbar disappears for a moment; that's normal.
(It's for ordinary Intel and AMD computers; on ARM, use Waywallen's own guide.)

**Step 2. Add the wallpaper plugin.**
Open **Waywallen** from the app menu. Click the **puzzle piece** at the bottom left, choose to install a plugin, and pick
`web-wallpaper-plugin.zip` in your **Downloads** folder.
Waywallen warns that plugins can access your files, so only add ones you trust. This one comes from Waywallen's makers.

**Step 3. Show it where the wallpapers are.**
Go to **Wallpapers** and click the **drive icon** at the top right. Add the **FrameworkDots-Wallpapers** folder in your home
folder. If it asks what kind, choose **Workshop** or **Wallpaper Engine**. Then click **refresh**.

**Step 4. Turn it on.**
Right-click the desktop, choose **Desktop and Wallpaper**, change **Wallpaper type** to **Waywallen**, and click **Apply**.
Then, in Waywallen, click **Dot Matrix Black Hole** and apply it.

**To save battery:** in Waywallen's settings (the gear), pause it when a window is **maximised** or when **on battery**.

</details>

## 5. Undo everything

```
bash ~/.local/share/framework-dots/uninstall.sh
```

Then log out and back in. If it says **No such file**, you have an older version:

```
curl -fsSL https://raw.githubusercontent.com/BocchiTheRockEnjoyer/dotware/main/uninstall.sh -o /tmp/fd-uninstall.sh && bash /tmp/fd-uninstall.sh
```

**What it does:** removes the theme, its widgets, and the bar and dock, and puts back the settings the theme changed.
Anything you've changed yourself since installing stays as it is. If there'd be no panel left, it adds KDE's standard one.

It also removes dictation and its speech models, and puts KDE's own network icon back in the tray.

It takes the Floorp theme out again (putting back your own `userChrome.css` if you had one) and the Claude Code status
line it added. If the extras added rules for typing or the fan, it offers to take them out (that asks for your password).
Packages it installed stay, because other apps may use them; it lists them so you can remove them yourself.

**What it can't do:** bring back a panel you removed yourself. Copies of your old settings stay in
`~/.local/share/framework-dots-backup-…`.

## 6. Something went wrong

| Problem | Try this |
|---|---|
| `curl: command not found` or `git: command not found` | Install it the way [step 2](#2-install-the-theme) shows for git |
| `This needs KDE Plasma 6` | See [Will it work on my computer?](#1-will-it-work-on-my-computer) |
| It stopped partway | Run it again, or [undo it](#5-undo-everything) |
| `Permission denied` | Run `chmod +x *.sh` in the theme's folder, then try again |
| `No such file or directory` | Run `cd ~/dotware` first |
| Nothing looks different | Log out and back in |
| I changed the Global Theme and lost the icons | System Settings → **Global Theme** → **Dotware** or **Dotware Light** (don't tick the layout option) |
| The top bar or dock disappeared | Run `systemctl --user restart plasma-plasmashell` |
| I have two bars or docks | Right-click one, **Show Panel Configuration**, and remove it |
| Dots behind the top bar | In its panel configuration, set **Opacity** to **Opaque** |
| Dock dots look uneven | In its panel configuration, set the height to **60** |
| Volume pop-up missing after an update | Run `rm ~/.config/systemd/user/plasma-plasmashell.service.d/dot-osd.conf`, then log out and back in |
| Moving wallpaper is frozen | It pauses while windows cover the desktop: move them, or minimise them. Pausing on battery may be on in its settings. With Waywallen, wait 30 seconds or run `~/.local/bin/framework-dots-wallpaper-fix 0` |
| Waywallen shows no wallpapers | Check you added **FrameworkDots-Wallpapers** itself, then refresh or restart Waywallen |
| Waywallen won't open | Run `~/Applications/waywallen.AppImage` in a terminal and read the message |

Still stuck? Open an **Issue** at the top of this page. Say which system and Plasma version you have, and paste the error.

---

## More pictures

![Icons](preview/icons.png)
![Folders and file types](preview/files.png)

## Optional extras

- **Floorp browser:** if you use Floorp, the installer's page has it ticked: it puts the theme in your Floorp profile and
  turns on the setting that lets Floorp read it (through `user.js`). Restart Floorp to see it. Your own `userChrome.css`, if
  you had one, is kept and comes back when you uninstall.
- **Terminal looks:** the installer can add a fastfetch logo, a [fish](https://fishshell.com) prompt, and themes for
  [btop](https://github.com/aristocratos/btop), [cava](https://github.com/karlstav/cava), bat, delta, lazygit, fzf, eza, micro,
  Neovim, Ghostty, Konsole and Alacritty. For delta it adds one line to your git settings, for Alacritty one `import` line to
  `alacritty.toml`, and for [Ghostty](https://ghostty.org) one `config-file` line to `config.ghostty`; the uninstaller takes
  them out. Ghostty's settings live in `~/.config/ghostty/framework-dots.ghostty`: change them there. Konsole gets a **Framework Dots** profile, made the default only if you
  haven't picked one. Ghostty and Alacritty follow light/dark mode straight away; Konsole uses the new mode in new windows. It doesn't
  install those programs, and never replaces your own configs. Run `cava-dots` for a dotted music visualiser.
- **Glass terminals:** Ghostty, kitty, Konsole and Alacritty get a slightly see-through background that KWin blurs,
  at 85% opacity (solid enough to read over a white window). For a fully solid one set it to 1: `background-opacity` in `framework-dots.ghostty`, `background_opacity` in
  `kitty.conf`, `opacity` in Alacritty's `framework-dots-dark.toml` and `-light.toml`, or Konsole's profile settings.
- **Glass Dolphin:** with Kvantum installed (tick **Glass Dolphin** on the installer's page, or in **Dot Settings** →
  **Updates** → **Extras**), Dolphin gets a frosted-glass
  sidebar and toolbar in the theme's colours, following light/dark mode. Only Dolphin uses it; every other app keeps its
  usual look. It works through a small `~/.local/bin/dolphin` launcher, which the uninstaller removes.
- **Fastfetch designs:** the installer asks which one you want: **dots** (big dotted logo and the full list), **compact**
  (small logo and the essentials) or **minimal** (no logo, a short list). With `--yes`, add `--fastfetch compact` (or
  `dots`, `minimal`). All three are in `~/.config/fastfetch/styles`; to try one, run `fastfetch -c ~/.config/fastfetch/styles/compact.jsonc`.
- **Claude Code usage widget:** shows tokens by itself. For plan limits too, leave **Claude Code widget** ticked on the
  installer's page: it sets Claude Code's status line (only if you don't have one) to `~/.local/bin/claude-usage --record`.
  It only reads files on your computer.
- **Colours:** orange `#F3531A`, boards `#0C0C0C`, outline `#4A4A4A`, graphite `#252525` and `#1A1A1A`.
- **For tinkerers:** `sources` has the rough scripts that drew the icons, and the wallpaper's shader code (`sources/wallpaper`).

## Credits and licence

- Design inspired by [Nothing](https://nothing.tech)'s dot-matrix style
- The lyrics board and the dunes wallpaper are inspired by [seg6](https://github.com/seg6)'s
  [folio shell](https://github.com/seg6/dotfiles): words floating on the wallpaper, and dots that drift with the music and part
  around the pointer. The code here is our own.
- Made with help from [Claude Code](https://claude.com/claude-code), which helped write the
  code, draw the icons and write this guide
- [KDE](https://kde.org): Plasma and Breeze. `osd/OsdItem.qml` is modified from Plasma (GPL-2.0-or-later)
- [Space Mono](https://fonts.google.com/specimen/Space+Mono): SIL Open Font License, in `fonts/space-mono/OFL.txt`
- [Newsreader](https://github.com/productiontype/Newsreader) by Production Type, the lyrics board's serif option: SIL Open
  Font License, in `fonts/newsreader/OFL.txt`
- **FD Dots**, the dotted font: a modified version of [Doto](https://github.com/oliverlalan/Doto) by Óliver Lalan, SIL Open
  Font License, in `fonts/fd-dots/OFL.txt`
- Framework logo shape from [Simple Icons](https://simpleicons.org)

Licensed GPL-3.0-or-later, except where noted above. The optional older moving wallpaper uses
[Waywallen](https://github.com/waywallen), a separate project that isn't included here.

Not affiliated with Framework, Nothing, KDE or Anthropic. Their names and logos are their own.
