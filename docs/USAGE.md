# Using Dotware

The longer guides for Dotware's bigger features. For installing, see the [README](../README.md).

## Dot Search

**Alt+Space** opens it, with the apps you use most in a row and your latest files under them. The **arrow keys** choose and
**Enter** opens. Once you type, it lists what matches, and **Tab** finishes the word. Beside the list is a preview: the picture
itself, a text file's first lines, a PDF's first page (with `pdftoppm`), or what's in a folder. Keys, password files and hidden files are never opened for it.
The apps, the files and the preview can each be turned off in **Dot Settings** → **Desktop**. It finds:

- apps, windows, settings and maths (the same results as KRunner). A typing slip (`fierfox`) or the initials (`ss` for System
  Settings) will do, and an app's own actions come with it: `firefox private` opens a private window
- any file or folder in your home, by name. It looks when you type, so nothing runs in the background. Hidden files and
  network drives are left out
- one kind of file: `pic beach`, `pdf invoice`, `doc taxes`, `video`, `song`, `sheet`, `slides`, `zip`, `folder music`. A space and
  nothing more (`pic `) lists the latest
- files by when they changed: `yesterday`, `pdf last month`, `invoice this week`, `pic last friday`, `doc march`. Anything that's *called*
  that comes first
- what's inside files: `in: poster` finds the notes, text files, PDFs (with `pdftotext` installed) and Word or LibreOffice
  documents with that word, and the preview shows where
- bookmarks from Firefox-based browsers (Floorp, Firefox, LibreWolf, Zen), and open tabs with KDE's
  [Plasma Integration](https://addons.mozilla.org/firefox/addon/plasma-integration/) add-on
- site searches by keyword: `yt lofi`, `gh kitty`, `w`, `aw` and more (add your own in
  `~/.config/framework-dots/search-sites`)
- Slack channels and people you save in `~/.config/framework-dots/slack-links`
- your phone's contacts through KDE Connect: **Call**, **Text**, or `text sam running late`
- your clipboard history: `clip` lists what you copied lately, `clip` and a word finds one, and **Enter** copies it again
- money: `10 usd in eur`, `€25 to gbp` or `50 chf`, with the European Central Bank's daily rates (fetched only when
  you type money, and kept for the day). Unit conversions like `5 km in miles` work too, rounded to read well
- Do Not Disturb: `quiet 1h`, `quiet 30m`, `quiet until 3pm`, `quiet tomorrow` or `quiet off`
- timers on the Dot Focus Timer widget: `timer 10m tea`, `timer 30s`, `focus 50`, `focus break`, `stopwatch`, and `timer stop`
- open windows on every desktop: `win` lists them, most recent first; `win` and a word finds one, and **Enter** goes there
- your looks: `look` lists them, and `look night` switches to one ([more about looks](#looks))
- quick answers from this computer (**Enter** copies them): `ip`, `uptime`, `disk`, `battery`, `memory`, `cpu` (or
  `temp`), `version` and `wifi`
- colours: `#f3531a`, `rgb(243, 83, 26)` or `hsl(16, 90%, 53%)` shows it, copies it in any of the three, or makes it the accent
- `quit firefox` (or `kill`, `close`) asks a program to close, every window and process of it

**→** (or a right click) on a result shows what else you can do with it: show a file in its folder (**Ctrl+Enter**), copy its
path (**Ctrl+C**), open it with another app, or use an app's own actions. **←** goes back. **Ctrl+P** pins an app, file, folder or
bookmark to the start screen (up to six), and takes it off again. **Shift+Enter**, or a click on the preview, makes it as big as
the screen: the arrows go through the results, and **Esc** goes back. **↑** before you type brings back your
last searches, one at a time.

It learns: whatever you open after typing something comes first the next time you type the same start. The list stays
on your computer and fades over a few weeks; **Dot Settings** → **Desktop** → **Forget it all** clears it, and your last searches.

KRunner stays on **Alt+F2**.

## Looks

A look is your whole setup under one name: light or dark, the accent colour, the wallpaper pattern with its speed and
brightness, the glow, gaps, animations, title bars, the board style, dense dots, the layouts of the boards and pop-ups, and what the bar's pop-ups show. **Dot Settings** →
**Looks** has four to start with (Dotware, Tide, Phosphor and Quiet).

- **Save yours:** set things up how you like, type a name and press **Save**. The same name again replaces it.
- **Switch:** click one, or type `look` and its name in Dot Search. **Undo** goes back to how things were before.
- **Share:** each look is a small file in `~/.config/framework-dots/looks`. Send one to somebody, or press **Add…** for one
  you were given. A look can only change the settings above, so a file from somebody else can't do anything more.
- What a look leaves alone: power settings, Dot Search, dictation, wallpaper pictures of your own, and which widgets you have. Two of
  the same board with different layouts keep them too.
- From a terminal: `framework-dots-settings look save Work`, `look use Work`, `look undo`, `look list`.

The uninstaller puts your saved looks in its backup folder.

### Looks that switch by themselves

**Dot Settings** → **Looks** → **By itself** switches looks for you: between two times, while a monitor is plugged in (on a
computer without its own screen, a second one), or on battery. If more than one applies, the highest in the list is used.
When none does, everything goes back to how it was before, except what you changed yourself in the meantime.

### Light by day, dark by night

**Dot Settings** → **Colours** → **Switch by itself** changes between light and dark mode at sunrise and sunset, or at
times you pick. It's Plasma's own switch (6.5 or newer), so it waits until you've paused for a few seconds, and Night Light
uses the same times. Sunrise and sunset are for the city your clock shows the weather of. Picking Dark or Light yourself
turns it off. While it's on, looks leave light and dark to it.

## Dictation

Press **Super+H** anywhere and talk. Tap to start and stop, or hold while you talk. The words are typed where your cursor
is. It runs on your computer with [whisper.cpp](https://github.com/ggml-org/whisper.cpp), so nothing is sent online.

- The first time, it downloads a speech model (about 550 MB).
- For words as you speak, click the microphone in the tray and choose **Live** (English only, a bit less accurate).
- On a Framework laptop it can start the fan while you talk: tick it on the installer's page, or press **Allow** in
  **Dot Settings** → **Dictation**.

## Window glow

Optional (tick it on the installer's page). A band of dots hugs the window you're using.

- Switch windows and it flies over like a swarm of bees.
- Drag a window and the bees break loose and chase it, then settle back round it when you let go.
- Swipe to another desktop and they follow your fingers to the window waiting there.
- During a focus round it fills up like a progress ring, and bursts when time's up.
- Dots fly to new notifications, and to windows that need your attention.
- It blinks red when the battery is low.
- **Pulse to music** (Dot Settings → Windows): while music plays, it swells with each beat. On, off, or only when
  plugged in; it costs up to about 1 W more while music plays.

It costs about half a watt.

## Wallpaper

Right-click the desktop and choose **Desktop and Wallpaper** to change the pattern, speed or brightness.

- **Black hole:** a slowly turning disc of dots
- **Swirl:** dots drifting out on a spiral
- **Dunes:** dotted haze that rises and sparks with the beat
- **Black hole → Disc:** when music plays you dive into the disc, and rise back out when it stops
- **Life:** Conway's Game of Life: dots that are born, spread and die by simple rules, with new ones landing on the beat
- **Jet:** for portrait screens (used automatically on any tall screen)
- **Weather** (beta, off by default): rain and snow where you are

It pauses when windows cover the desktop. Prefer a still picture? Pick `dot-matrix-blackhole.png` from
**Pictures → Wallpapers** (there's a light one too).
