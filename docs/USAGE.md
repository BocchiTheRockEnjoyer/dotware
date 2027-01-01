# Using Dotware

Tips and longer guides for Dotware's features. For installing, see the [README](../README.md).

Where a terminal command here starts with `set`, put `~/.local/bin/framework-dots-settings` in front of it.

## The bar and desktop

- **Weather:** right-click the clock, choose **Configure** and type your city. Do the same for the weather board. When rain is coming
  in the next hour, the clock tells you once and shows falling dots next to the time until it's over.
- **Battery:** **Charge to full this time** lifts the 80% limit until the battery is full, then puts it back by itself. On a Framework
  laptop the switch isn't there: its controller only obeys the firmware setup's limit (press F2 while it starts, then **Advanced** →
  **Battery Charge Limit**).
- **Wi-Fi:** when your network has more than one band, the bottom of its pop-up switches it: 2.4 GHz reaches further, 5 and 6 GHz are
  faster. If the band you pick won't connect, it goes back to Auto.
- **Cup** (next to the battery): keeps the computer awake while it's lit.
- **Bell:** middle-click it for quiet mode.
- **Focus timer:** during a round, Do Not Disturb is on and other windows dim a little. Its **Today** tab is screen time, kept on your
  computer.
- **App menu:** right-click an app to add it to your favorites. **Dot Settings** → **Bar** has its five layouts, and KDE's own menu.
- **More boards:** right-click the desktop, choose **Add Widgets** and search for **Dot**. Right-click a board and choose **Configure**
  for its layouts, its style (card, bare dots, paper or round) and **Dense dots**.
- **System board:** a city with a building for each processor core, whose windows light up as it works. The cars are your network
  traffic.
- **Notes board:** a checklist, one note to a line. Click a note to tick it and the pencil to write; right-click to remove the ticked
  ones.
- **Phone board:** needs a phone paired in KDE Connect. Click **RING** to find it.
  - **BLUETOOTH** means the two aren't linked over Wi-Fi, so ringing may not get through. Put them on the same network, with any VPN on
    the phone off (or allowing local devices).
  - **ROUGHLY** means KDE Connect's battery reading is stuck, so it's Bluetooth's, which comes in coarse steps.
  - If the phone only rings once you open it (Android 14 or newer), allow KDE Connect **Full screen notifications** and **Display over
    other apps** (both under **Special app access** in Android's settings), and background activity.
- **Doctor** (in Dot Settings): checks every part is installed and running, says why a wallpaper won't play, and shows how hard the wallpaper and widgets work the graphics chip. It also tells you if the laptop never reaches real hardware
  sleep, which an HDMI or DisplayPort card often stops.

## Dot Search

**Alt+Space** opens it, with the apps you use most in a row and your latest files under them. The **arrow keys** choose and
**Enter** opens. Once you type, it lists what matches, and **Tab** finishes the word. Beside the list is a preview: the picture
itself, a text file's first lines, a PDF's first page (with `pdftoppm`), or what's in a folder. Keys, password files and hidden files are never opened for it.
The apps, the files and the preview can each be turned off in **Dot Settings** → **Dot Search**. It finds:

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
- your wallpapers: `wallpaper` lists your favourites and then the rest from Wallpaper Engine, `wallpaper blue` narrows them by
  name, `next wallpaper` (or `shuffle`) changes to another favourite, and `wallpaper dots` goes back to the moving dots. A favourite
  turns up by its name alone too
- quick answers from this computer (**Enter** copies them): `ip`, `uptime`, `disk`, `battery`, `memory`, `cpu` (or
  `temp`), `version` and `wifi`
- colours: `#f3531a`, `rgb(243, 83, 26)` or `hsl(16, 90%, 53%)` shows it, copies it in any of the three, or makes it the accent
- `quit firefox` (or `kill`, `close`) asks a program to close, every window and process of it

**→** (or a right click) on a result shows what else you can do with it: show a file in its folder (**Ctrl+Enter**), copy its
path (**Ctrl+C**), open it with another app, or use an app's own actions. **←** goes back. **Ctrl+P** pins an app, file, folder or
bookmark to the start screen (up to six), and takes it off again. **Shift+Enter**, or a click on the preview, makes it as big as
the screen: the arrows go through the results, and **Esc** goes back. **↑** before you type brings back your
last searches, one at a time.

**Search box entrance** (**Dot Settings** → **Dot Search**) is how it comes in. With **Gather** the [window glow](#window-glow)'s dots
lift off your window, settle round the box, and go back when you close it; on an empty desktop they come from round about. With **Pop**,
or with the window glow off, it only grows a little. Both send one soft ripple through a wallpaper drawn in dots. **Off** has neither.
None of them makes it open later, and with KDE's animations set to instant there's nothing. (`framework-dots-settings set
w.dotlauncher.entrance gather`, `pop` or `off`)

It learns: whatever you open after typing something comes first the next time you type the same start. The list stays
on your computer and fades over a few weeks; **Dot Settings** → **Dot Search** → **Forget it all** clears it, and your last searches.

KRunner stays on **Alt+F2**.

## Apps that match

**Dot Settings** → **Colours** → **Apps that match** has a switch for each app Dotware has themed: terminals first, then
the command-line tools and the browser theme. On, the app follows the accent colour and light or dark mode. Off, Dotware
leaves its colours alone: you get back the theme you had before (or the app's own), and a theme you pick then is yours to
keep, through updates, switching back on and off again, and uninstalling. kitty gets your old `kitty.conf` back whole if
you had one. From a terminal: `framework-dots-settings set match.kitty off`.

## Looks

A look is your whole setup under one name: light or dark, the accent colour, the wallpaper pattern with its speed and
brightness, the glow, gaps, animations, title bars, the board style, dense dots, the layouts of the boards and pop-ups, and what the bar's pop-ups show. **Dot Settings** →
**Looks** has four to start with (Dotware, Tide, Phosphor and Quiet).

- **Save yours:** set things up how you like, type a name and press **Save**. The same name again replaces it. A look
  remembers which video, web page or scene you had, and its settings, on this computer only.
- **Switch:** click one, or type `look` and its name in Dot Search. **Undo** goes back to how things were before.
- **Share:** each look is a small file in `~/.config/framework-dots/looks`. Send one to somebody, or press **Add…** for one
  you were given. A look can only change the settings above, so a file from somebody else can't do anything more.
  If the wallpaper is from Wallpaper Engine's Workshop, the file says its name and Workshop number, nothing else about it
  (switch **Name its wallpaper** off before saving, or `look save --no-name NAME`). Whoever has that item gets it too;
  otherwise the rest of the look applies and Dot Settings offers its Workshop page. Nothing is downloaded.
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

**Back up and move:** Dot Settings → **Updates** → **Save…** puts your settings, saved looks and their times, favourites, what each
wallpaper is set to and your day and night wallpapers in one file. **Load…** brings them back on another computer or after a reinstall, and
**Undo** puts back how it was. The file names your wallpaper files, so keep it to yourself (to share a setup, send a look). Wallpaper files
aren't in it, nor your city, searches, notes or this computer's own settings (charge limit, touchpad, screen, size), and web pages must be
allowed the internet again. From a terminal: `framework-dots-settings backup save FILE`, `backup load FILE`, `backup undo`.

## Dictation

Press **Super+H** anywhere and talk. Tap to start and stop, or hold while you talk. The words are typed where your cursor
is. It runs on your computer with [whisper.cpp](https://github.com/ggml-org/whisper.cpp), so nothing is sent online.

- The first time, it downloads a speech model (about 570 MB).
- For words as you speak, click the microphone in the tray and choose **Live** (English only, a bit less accurate; its own model is about 190 MB).
- On a Framework laptop it can start the fan while you talk: tick it on the installer's page, or press **Allow** in
  **Dot Settings** → **Dictation**.

## Window glow

Optional (tick it on the installer's page). A band of dots hugs the window you're using.

- Switch windows and it flies over like a swarm of bees.
- Minimise or close a window and the swarm flies off to the sides of the screen. Bring it back and they fly in again. When you maximise
  a window, they ride out on its edge.
- Drag or resize a window and the bees break loose and chase it, then settle back round it when you let go. To keep them on the
  edge while you resize, set **While resizing** to **Stay** (Dot Settings → Windows).
- Swipe to another desktop and they follow your fingers to the window waiting there. If that desktop is empty, they fly off to the sides, and
  come back in when you return.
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
- **Rain:** drops falling on wet ground, each leaving a ripple. With **Weather** on, it falls harder when it
  really rains where you are
- **Starfield:** a slow drift through the stars, with the Milky Way behind them
- **Ocean waves:** swells rolling in from the horizon under a low sun
- **Old brick houses:** two houses across the street, or more on a wide screen. At dusk the windows light up one by one, with somebody
  cooking, a cat, a fish tank or a dance behind them; late in the evening they go dark, and a few stay on. Other neighbours are in every
  night, and on every screen. The dancers move with your music. **Time of day** makes it follow the day outside (Night Light's place or your clock's city; without either, 7:00 to 19:00) or
  keeps it always night: `set wp.SceneTime night`.
- **Riverwalk:** a city across a river, with cars, trees and lamps along the wall and a boat going by. The sun and the moon cross the sky as
  they do outside and glitter on the water, and the windows light up at dusk. The bass ripples the water.
  **Time of day** works here too.
- **Reef:** fish swimming over a sandy floor with swaying kelp, sea grass and corals, and a crab; light falls in from above. A crowd
  of garden eels stands in the sand: they duck into their holes now and then, and when the pointer comes near
- **Deep sea:** five kinds of jellyfish, anglerfish with their lamps, tube worms, sea lilies, glass sponges, corals that flash blue, and smoking vents on the dark sea floor. In both seas the fish come to
  see the pointer when it moves over the desktop, and swim a little faster with your music. No rain or snow falls there.
- **Lake camp:** two people in camping chairs by a fire, with a tent, a lake and mountains. It has the season and the weather you're having,
  and everybody dresses for it: T-shirts in summer, raincoats and umbrellas in the rain, bobble hats in the snow, and in a storm they shelter in
  the tent. Two more paddle a canoe; in winter the lake freezes over and somebody fishes through the ice. Animals of the season come by: ducks and a rabbit, a deer
  with its fawn, a fox and geese, a white hare and a snowy owl. The season goes by the date (and your half of the world, if you've
  set a city), the weather by your weather board, without which it's clear. Or pick one: `set wp.SceneSeason winter`, `set wp.SceneWeather snow`;
  `set wp.SceneAnimals off` leaves the animals out. **Time of day** is as for the houses. Its rain and snow are its own, so the
  **Weather** switch below isn't there for it.
- **Train window:** a seat by the window on a long ride: countryside, villages, highlands, and back to where it
  began, about two and a half minutes each, one turning slowly into the next. The train goes faster while music plays. It has the day, the season and
  the weather you're having, or the ones you pick: `set wp.SceneTime night`, `set wp.SceneSeason autumn`, `set wp.SceneWeather rain`;
  `set wp.SceneAnimals off` leaves out the sheep and birds. A road runs beside the line and another along the hills, with a level crossing now and
  then; **Roads and cars** (`set wp.SceneCars off`) takes them away. **On the table** says what you have with you:
  `set wp.SceneTable mug,books,cat` (`mug teapot books laptop plant headphones cat lamp scone phone bottle`, or `none`). Its rain and snow are its own,
  so the **Weather** switch below isn't there for it.
- **Colours**, for the six above that show a place (from Old brick houses to Train window): all in your colour, in **Full paint** (everything its own
  colour) or in **Soft paint** (those mixed with yours): `set wp.ScenePaint full`. These six stay dark in light mode too
- **Jet:** for portrait screens. A tall screen shows it whichever pattern you pick; turn off **Jet on tall screens** (`set wp.AutoTall off`) to see your own there
- **Weather** (beta, off by default): rain and snow where you are

**Follow the day** (off by default): the dots turn warmer and softer at dawn and dusk and dimmer and cooler at night; around midday they're
plainly your accent. It goes for the moving dots, and for videos, pictures, pages and scenes drawn in dots or letters of your accent; anything else stays
as it is. Sunrise and sunset are worked out on your computer: from the times or place you gave Night Light or **Switch by itself**, or else
the city of your clock or weather board. Without any of those, the day is from 7:00 to 19:00. Turn it on in Dot Settings → **Wallpaper**, or with
`set wp.FollowDay on`.

**Clock in the dots** (off by default): the wallpaper's own dots tell the time, on the moving patterns and on anything drawn in dots. **Woven in**
lets the digits glow through the picture. With **Starlings** and **Fireflies** the dots scatter when the minute changes, fly for a few seconds (as one
flock, or drifting and blinking) and come together as the new time, which then stands still until the next minute. Choose where it goes (top, centre
or lower third; while a song's lyrics show in the middle, a clock there makes way), how big it is and 12 or 24 hours in Dot Settings → **Wallpaper**, or with `set wp.DotClock on`, `wp.DotClockStyle starlings`,
`wp.DotClockPlace low`, `wp.DotClockSize large` and `wp.DotClockHours 24`. With animations set to instant, or while the wallpaper is paused on
battery, the time simply changes. If the wallpaper's lyrics are in the middle too, put the clock at the top.

**Welcome back** (on by default): after you unlock the screen, the dots fly in from everywhere and form the picture, in about two seconds.
Not when windows cover the desktop, while the wallpaper is paused, with animations set to instant, or on Plasma 6.3. The lock screen itself isn't
touched. `set wp.Welcome off` turns it off. On a wallpaper that isn't in dots, neither of these does anything.

**Fireworks** (on by default): rockets in dots at midnight on New Year's Eve, with the new year under them. If you can't see your desktop then, they wait
until the first time you do on New Year's Day. A countdown on the desktop gets some too when it ends. `set wp.Party off` turns them off.

**Charging** (on by default): plug in the charger, and the dots show how full the battery is. There are six animations: a **Big number** that fills up,
**Quiet** (one ripple from the bottom and a small number), a **Counter** that rolls up, a **Plant** that grows, and a little battery guy who opens
a **Treasure chest** or **Pump**s the number up. **Surprise me** plays another one each time. Choose with **Charging animation**, or `set wp.ChargeLook chest`.
`set wp.Charging off` turns it all off.
Both are for wallpapers in dots, and never play behind windows that cover the desktop. **Try it** in Dot Settings shows them right away.

**My video:** in Dot Settings → **Wallpaper**, set **Kind of wallpaper** to **My video or picture**. Pick one of your Wallpaper Engine videos or any other video
file, and choose whether it's shown as it is or drawn in dots or in letters, in your accent colour or its own, with four steps of density. Its sound is off until you turn it on, and then has its own **Volume**.
Videos, pages and scenes you choose
or drop yourself join that list, with a picture taken from the video (needs ffmpeg); the bin on one takes it off the list and leaves the file alone.
**Same loudness** (on unless you turn it off) measures each video once and turns quiet ones up and loud ones down, so they all play about equally loud,
with Volume on top; it needs ffmpeg. It
pauses behind windows that cover the desktop and while the screen is locked; **Pause on battery** is a switch. It needs Qt Multimedia
(`qt6-multimedia` and `qt6-multimedia-ffmpeg` on Arch); without it, the dots stay.
If you turn its sound on (this goes for web pages and scenes too), it keeps quiet while any other program plays sound and comes back a few
seconds after that stops; **Quiet while other sound plays** turns that off.
**Fit** says what happens to a video that isn't your screen's shape: it fills the screen (and **Keep** picks the part that stays), shows all of
it with bars around, or stretches. While a game is full screen, the wallpaper on every screen pauses, the moving dots too;
**Pause while a game is full screen** turns that off.

**My picture:** choose or drop a photo or drawing (PNG, JPEG, WebP, GIF, BMP, AVIF or JPEG XL) the same way. It can be drawn in dots or letters, and has the same
fit, colour settings, favourites and shuffle as a video. It's drawn once, so it uses no power afterwards (unless you let it move). Shuffle's **When the video ends** gives it half an hour.

**In letters:** under Picture, set **Look** to **In letters** and your picture, video, page or scene is typed in characters from light to dense
(`. : - = + * # % @`), like old ASCII art. **Letter density** sets how many: fewer are bigger and easier to read, more show more detail. The
colours, movement and other settings are the same as for dots. From a terminal: `set wp.VideoLook letters` (or `dots`, `plain`).

**Living pictures:** a still picture drawn in dots or letters can move. Under Picture, set **Movement** to **Ripple** (slow, gentle waves pass through the
dots or letters; **Speed** sets how slow) or **With the music** (they swell with it, a ring spreads on the beat, and without music they rest). It's kept
for each picture. With the music needs **Move with the beat** on, and listens only while music plays and you can see the desktop. It moves at the
moving dots' **Frames per second**, uses about as much power as they do, and stops while windows cover the desktop, a game is full screen or the
screen is locked, and on battery if you turn on **Pause on battery**. From a terminal: `set wp.VideoMove ripple` (or `music`, `still`).

**Moving pictures:** an animated GIF or WebP is a video here too: the same list, fit, speed, looks, favourites, shuffle and pausing. It
has no sound and plays all of itself. It doesn't need Qt Multimedia (WebP needs `qt6-imageformats` on Arch). It takes several times as much
processor as the same clip as an mp4, so big ones are marked **Heavy**, and very big ones (beyond 4096 × 2304, or about 1440p at 30 frames a
second) aren't taken.

**Web page:** the same, with one of your Wallpaper Engine web pages or any `.html` in a folder of its own. It's a stranger's code, so it's kept
apart: it can only read its own folder, and the internet is off until you turn on **Use the internet**. (That stops ordinary requests; a page
built to get round it could still send a few bytes out, through WebRTC or by only opening a connection, but the only thing of yours it has is the song playing, below.) Pages made for it follow the mouse, and clicks on empty desktop
reach them (**Follow the mouse** turns both off). Some
pages are heavy: Dot Settings shows what yours costs after a minute, and it pauses on battery unless you say otherwise. It needs Qt WebEngine
(`qt6-webengine` on Arch). If you let a page or scene play on battery, it draws at most 15 frames a second while unplugged (**Fewer frames on battery**).

**Scene:** your Wallpaper Engine scenes, playing live: clocks keep time and visualisers follow the music. You need Wallpaper Engine from Steam
with the scenes downloaded, and Qt WebEngine. Scenes are kept apart like web pages, and never get the internet. Most work, but some have parts
missing, and clicks don't reach them.

**Drop a file in:** drag a video, a picture, a web page (.html), a Wallpaper Engine scene (scene.pkg) or a whole Wallpaper Engine folder from Dolphin
onto Dot Settings and it becomes your wallpaper. A dropped web page doesn't get the internet unless you've
allowed that page before. From a terminal: `framework-dots-settings drop FILE`.

**Choosing one:** the list can be sorted by favourites first, newest (when it came to this computer) or name. Videos marked **Heavy** are 4K,
or as much work as that (1440p at 60 frames a second); this needs ffprobe, from ffmpeg. Scenes and web pages aren't marked, as their files
don't say what they cost to play.
**Part to play:** to skip an intro or a logo, choose where a video starts and ends (**Part to play**, under Picture). It's kept for each
video; from a terminal, `set wp.VideoFrom 12000` and `set wp.VideoTo 90000` (milliseconds; 0 is the very start or end).

**Colour:** contrast, saturation, warmth and a gentle blur are under **Colour** on the Wallpaper page, kept for each video, web page and
scene, with **Reset** to go back. In dots or letters of your accent, only contrast and blur show. A plain video can also be brighter than 100%. From a
terminal: `set wp.Contrast 120` (50-150), `wp.Saturation` (0-200), `wp.Warmth` (-100 cooler to 100 warmer), `wp.Blur` (0-100). Changing
any of them, or going above 100%, uses a little more of the graphics chip.

**Smooth changes:** going from one video, web page or scene to another (or to and from the dots), the old picture stays until the new one is
ready, then breaks into dots that let it through. Sound stops at once, and only one of the two ever runs. A wallpaper that's slow to start keeps
the old picture for six seconds at most. Turn it off with **Smooth changes** (`set wp.Smooth off`); it's also off with KDE's animations set to instant.
**Change effect** chooses how the old one goes: **Dots** (from the middle outwards), **Wipe** (an edge sweeps across), **Spiral** (turning arms),
**Honeycomb** (six-sided cells) or **Surprise me** (another one each time). From a terminal: `set wp.SmoothLook dots`, `wipe`, `spiral`, `honeycomb` or `surprise`.

**Favourites and shuffle:** keep the pictures, videos, web pages and scenes you like best as favourites, and let shuffle go through them: every 30
minutes, every hour (both count only while the computer is awake) or once a day. They come in random order, each once before any comes
round again. Shuffle only works while one of those is your wallpaper (with the dots or the black hole picture it waits), and rests while that's
paused on battery. Screens with different wallpapers each move on by themselves. Each video, page and scene keeps its own look, brightness,
speed, sound and volume, frames per second, mouse following and **Use the internet**, so a page you haven't allowed starts offline. From a terminal: `framework-dots-settings fav add FILE`,
`set shuffle hour`, `shuffle next`. For a key that does the same, turn on **Super+Shift+W for the next one** under Shuffle (it's off to begin
with; `set wallpaper.key on`).

**When the video ends:** instead of a time, shuffle can wait for the video to finish (or to reach the end you chose under **Part to
play**). A short one repeats until it has played for at least 1, 5, 15 or 30 minutes (5 to start with), counting only while it really plays.
Pictures, web pages and scenes have no end: they change after that time or 30 minutes, whichever is longer. From a terminal: `set shuffle end`,
`set shuffle.min 15`.

**Playlists:** group favourites under names such as Calm or Anime, and let shuffle keep to one group. In **Dot Settings → Wallpaper**, open
your favourites and choose **Playlists** to make, rename or delete one; each picture then has a list button to tick the playlists it's in.
**Shuffle from** picks the one in use, and **Next** follows it. In Dot Search, `playlist calm` switches to it and shows its next wallpaper.
Deleting a playlist keeps your favourites. From a terminal: `framework-dots-settings playlist new Calm`, `playlist add Calm FILE`,
`set shuffle.list Calm` (or `all`); also `playlist list`, `rename`, `remove` and `delete`.

**Day and night wallpapers:** switch this on and light mode and dark mode each remember their own wallpaper: whatever you choose in one
belongs to it, and comes back when the mode changes, by hand or by itself. From a terminal: `framework-dots-settings set wallpaper.modes on`.

**On battery or with a monitor:** choose another wallpaper for while the laptop runs on battery, and one for while a monitor is plugged in (on
a computer without its own screen, a second one). Both start as **No change**. Pick a pattern, the black hole picture or a favourite; for any
other wallpaper, show it first and pick **The one showing now**. It takes a few seconds to change, and needs Dotware's battery widget, the
bell or Dot Search in a bar: they notice the charger and the screens (as for looks). Who wins:

- With a monitor plugged in and on battery, the monitor's wallpaper is used
- It goes over a look's. If a look switches by itself meanwhile, its wallpaper is the one that comes back afterwards
- Choose another wallpaper yourself meanwhile and yours is used. It stays afterwards too, and the next time the choice applies again
- Shuffle waits, and goes on afterwards. **Next** still works: that's choosing one yourself
- With **Day and night** on, light and dark mode change which wallpaper comes back. **Follow the day** goes on as usual

From a terminal: `framework-dots-settings set wallpaper.battery rain`, `set wallpaper.monitor FILE`, `now`, `picture` or `off`.

**The song playing:** web pages and scenes made to show it get its title, artist, album and cover (**Show the song playing**). A page
you've let use the internet never gets it, as it could pass on what you listen to. Pages that sign in to Spotify themselves don't use this.

**Their own settings:** many web pages and scenes come with settings, like a clock to switch off or a colour to pick. **Settings**, next to
**Change** in Dot Settings, lists them. Changes show while it plays and are kept for each wallpaper; **Put back** undoes them all. You can
choose pictures, videos and folders of your own there too. The page gets only those, and isn't told where they are; think twice before choosing
something private for a page that may use the internet. Keyboard shortcuts aren't there, and what you've set in Wallpaper Engine itself isn't picked up.

**Two screens or more:** **Screen**, at the top of the wallpaper settings, gives a screen a wallpaper of its own, with its own settings, and lists
what each one shows. With a screen chosen, **Change**, **Next** and the settings below are for that screen only; **Same on all** puts one screen's
wallpaper on every screen again. A screen you unplug gets its own wallpaper back when you plug it in, and a screen never seen before starts with the
first screen's. Each screen plays its own video, page or scene (so two cost about twice as much) and pauses by itself when covered. Only one screen
makes sound at a time: the leftmost of those with sound on that are playing. While screens differ, Dot Search's wallpaper commands change the screen
it's open on. One file on two screens can have different settings; the last you changed is what's remembered for it. A page's or scene's
**Settings** go with the wallpaper, so they're the same wherever it shows. A saved look holds one wallpaper, and using it puts that on every screen.
From a terminal: `framework-dots-settings --screen 1 shuffle next`, `--screen 1 set wallpaper same`.

**Matching colours:** with **Match my wallpaper** on (Dot Settings → **Colours**), the accent takes the main colour of your picture, video, web
page or scene. Pages and scenes go by their maker's preview picture, or without one by what the wallpaper shows. With the moving dots, or a
picture with no colour to take, the accent stays as it was.

**Lyrics:** change their spot, size and lettering in the wallpaper's settings. To place them anywhere, or on another wallpaper, add the
**Dot Board Lyrics** widget (click a line there to jump to it). The wallpaper's own lyrics step aside while it's there.

It pauses when windows cover the desktop. Prefer a still picture? Pick `dot-matrix-blackhole.png` from
**Pictures → Wallpapers** (there's a light one too).

## Updates

**Dot Settings** → **Updates** looks for a newer version and installs it. Your settings stay.

- **What's new:** after an update, a small window shows the new features, or a notification says what was fixed. It comes once, and waits
  while something is full screen. **Tell me what's new** switches it off
- **Go back a version** puts back the one you had before the last update, in case something broke (3.0 or newer). Your
  settings stay, but ones the older version doesn't know yet may be forgotten. From a terminal: `framework-dots-settings update back`
- **Early versions** gets you new things before everyone else, when there are any. They've been tested less. Switch it off and **Updates**
  offers the normal version again

## If Plasma keeps crashing

When Plasma's desktop crashes three times within 10 minutes while a Dotware wallpaper is up, **safe mode** shows a still picture instead
and switches the window glow off, in case one of them was why. A notification says so, and **Put both back** there, in **Dot Settings** →
**Wallpaper** or on the **Doctor** page puts them back exactly as they were. Restarting Plasma, updating and logging out don't count.
Nothing changes the wallpaper by itself while it's on. It needs Plasma to be started by systemd, which is the normal way everywhere. From
a terminal: `framework-dots-settings safe off`.

**The Doctor** also looks once a week, while plugged in, and tells you only if something needs a look that was fine the last time. It uses no
internet. To switch that off: **Dot Settings** → **Doctor** → **Check once a week**.

## On your distro

Everything not listed here works the same as on Arch.

| Distro | What's different |
|---|---|
| NixOS | Extras can't be installed by a program there, so **Dot Settings** → **Updates** → **Extras** writes a file for your configuration. Import it, rebuild, and it switches the rest on. The volume pop-up stays KDE's own |
| Fedora KDE | MP4 videos are an extra. There's no package for dictation's speech program, so Dot Settings builds it |
| Bazzite | Extras finish after a restart. Dictation's speech program is built, as on Fedora |
| Kubuntu 26.04 | Nothing |
| openSUSE Tumbleweed | MP4 videos are an extra. If you pick only a part of one to play, all of it may play instead; WebM is fine. There's no package for dictation's speech program, so Dot Settings builds it |
| Debian 13 | It has no packages for dictation's speech program and `ydotool`, so Dot Settings builds both. The volume pop-up stays KDE's own |

To build dictation's speech program, tick it in **Dot Settings** → **Updates** → **Extras**. It takes a few minutes, needs the internet, and
comes from [whisper.cpp](https://github.com/ggml-org/whisper.cpp)'s own code. Uninstalling Dotware removes it again.
