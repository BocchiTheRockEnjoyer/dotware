import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page
    property string cfg_Pattern
    property string cfg_PatternDefault
    property string cfg_SceneTime; property string cfg_SceneTimeDefault
    property string cfg_SceneSeason; property string cfg_SceneSeasonDefault
    property string cfg_SceneWeather; property string cfg_SceneWeatherDefault
    property string cfg_SceneTable; property string cfg_SceneTableDefault
    property alias cfg_SceneAnimals: animals.checked; property bool cfg_SceneAnimalsDefault
    property alias cfg_SceneCars: cars.checked; property bool cfg_SceneCarsDefault
    property string cfg_ScenePaint; property string cfg_ScenePaintDefault
    readonly property bool scenery: !film && ["lake", "train"].indexOf(cfg_Pattern) >= 0        // patterns with seasons and weather of their own
    readonly property bool painted: scenery || !film && ["houses", "riverwalk", "reef", "deepsea"].indexOf(cfg_Pattern) >= 0      // and those with colours of their own
    property alias cfg_Speed: speed.value
    property alias cfg_Brightness: bright.value
    property alias cfg_Fps: fps.value
    property alias cfg_PauseCovered: covered.checked
    property alias cfg_PauseBattery: battery.checked
    property alias cfg_FollowMode: follow.checked
    property alias cfg_ReactPointer: pointer.checked
    property bool cfg_ReactPointerDefault
    property alias cfg_HearMusic: hear.checked
    property alias cfg_AutoTall: autoTall.checked
    property alias cfg_ShowWeather: sky.checked
    property bool cfg_ShowWeatherDefault
    property alias cfg_FollowDay: day.checked
    property bool cfg_FollowDayDefault
    property alias cfg_DotClock: dotClock.checked; property bool cfg_DotClockDefault
    property string cfg_DotClockStyle; property string cfg_DotClockStyleDefault
    property string cfg_DotClockHours; property string cfg_DotClockHoursDefault
    property string cfg_DotClockPlace; property string cfg_DotClockPlaceDefault
    property string cfg_DotClockSize; property string cfg_DotClockSizeDefault
    property alias cfg_Welcome: welcome.checked; property bool cfg_WelcomeDefault
    property alias cfg_Party: party.checked; property bool cfg_PartyDefault
    property alias cfg_Charging: charging.checked; property bool cfg_ChargingDefault
    property string cfg_ChargeLook; property string cfg_ChargeLookDefault
    property int cfg_PartyYear; property int cfg_PartyYearDefault
    property string cfg_Show; property string cfg_ShowDefault
    readonly property bool dotted: !film || cfg_VideoLook === "dots"
    property alias cfg_Lyrics: lyrics.checked
    property bool cfg_LyricsDefault
    property string cfg_LyricsPlace; property string cfg_LyricsPlaceDefault
    property alias cfg_LyricsSize: lsize.value; property int cfg_LyricsSizeDefault
    property string cfg_LyricsStyle; property string cfg_LyricsStyleDefault
    property alias cfg_LyricsBack: lback.value; property int cfg_LyricsBackDefault
    property alias cfg_LyricsOffset: loffset.value; property int cfg_LyricsOffsetDefault
    property bool cfg_AutoTallDefault
    property bool cfg_HearMusicDefault
    property int cfg_SpeedDefault; property int cfg_BrightnessDefault; property int cfg_FpsDefault
    property bool cfg_PauseCoveredDefault; property bool cfg_PauseBatteryDefault; property bool cfg_FollowModeDefault

    property alias cfg_ShowVideo: showVideo.checked; property bool cfg_ShowVideoDefault
    property alias cfg_Video: video.text; property string cfg_VideoDefault
    property string cfg_VideoLook; property string cfg_VideoLookDefault
    property string cfg_VideoColour; property string cfg_VideoColourDefault
    property string cfg_VideoDots; property string cfg_VideoDotsDefault
    property string cfg_VideoMove; property string cfg_VideoMoveDefault
    property string cfg_VideoFit; property string cfg_VideoFitDefault
    property string cfg_VideoKeep; property string cfg_VideoKeepDefault
    property alias cfg_PauseGame: pauseGame.checked; property bool cfg_PauseGameDefault
    property alias cfg_Volume: volume.value; property int cfg_VolumeDefault
    property alias cfg_SoundYields: yields.checked; property bool cfg_SoundYieldsDefault
    property alias cfg_VideoSound: videoSound.checked; property bool cfg_VideoSoundDefault
    property bool cfg_VideoLevel; property bool cfg_VideoLevelDefault
    property alias cfg_VideoPauseBattery: videoBattery.checked; property bool cfg_VideoPauseBatteryDefault

    property string cfg_VideoError; property string cfg_VideoErrorDefault
    property int cfg_ShuffleEnd; property int cfg_ShuffleEndDefault         // shuffle's, not a choice here
    property int cfg_VideoFrom; property int cfg_VideoFromDefault          // the part that plays: set in Dot Settings
    property int cfg_VideoTo; property int cfg_VideoToDefault
    property int cfg_Contrast; property int cfg_ContrastDefault           // colour: set in Dot Settings
    property int cfg_Saturation; property int cfg_SaturationDefault
    property int cfg_Warmth; property int cfg_WarmthDefault
    property int cfg_Blur; property int cfg_BlurDefault
    property int cfg_WebCost; property int cfg_WebCostDefault
    property bool cfg_WebBlank; property bool cfg_WebBlankDefault
    property int cfg_WebOptions; property int cfg_WebOptionsDefault
    property alias cfg_ShowWeb: showWeb.checked; property bool cfg_ShowWebDefault
    property alias cfg_Web: webPage.text; property string cfg_WebDefault
    property alias cfg_WebOnline: webOnline.checked; property bool cfg_WebOnlineDefault
    property alias cfg_WebSound: webSound.checked; property bool cfg_WebSoundDefault
    property alias cfg_WebPauseBattery: webBattery.checked; property bool cfg_WebPauseBatteryDefault
    property bool cfg_Smooth; property bool cfg_SmoothDefault
    property string cfg_SmoothLook; property string cfg_SmoothLookDefault
    property alias cfg_WebSong: webSong.checked; property bool cfg_WebSongDefault
    property alias cfg_WebSlowBattery: webSlow.checked; property bool cfg_WebSlowBatteryDefault
    property alias cfg_WebFps: webFps.value; property int cfg_WebFpsDefault
    readonly property bool film: showVideo.checked || paged
    readonly property bool lettered: cfg_VideoLook === "letters"
    readonly property bool drawn: lettered || cfg_VideoLook === "dots"
    readonly property bool living: showVideo.checked && drawn && /\.(gif|webp|png|jpe?g|bmp|avif|jxl)$/i.test(video.text)
    readonly property bool paged: showWeb.checked || showScene.checked
    property alias cfg_ShowScene: showScene.checked; property bool cfg_ShowSceneDefault
    property alias cfg_Scene: scene.text; property string cfg_SceneDefault

    QQC2.CheckBox { id: showVideo; onToggled: if (checked) showWeb.checked = showScene.checked = false; Kirigami.FormData.label: "My video or picture:"; text: "Show it instead of the moving dots" }
    RowLayout {
        visible: showVideo.checked
        QQC2.TextField { id: video; placeholderText: "Choose a video or a picture"; Layout.preferredWidth: Kirigami.Units.gridUnit * 16 }
        QQC2.Button { icon.name: "document-open"; text: "Choose…"; onClicked: pick.open() }
        FileDialog {
            id: pick
            nameFilters: ["Videos and pictures (*.mp4 *.m4v *.webm *.mkv *.mov *.avi *.wmv *.gif *.webp *.png *.jpg *.jpeg *.bmp *.avif *.jxl *.MP4 *.MOV *.PNG *.JPG *.JPEG)", "All files (*)"]
            onAccepted: video.text = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, ""))
        }
    }
    QQC2.CheckBox { id: showWeb; onToggled: if (checked) showVideo.checked = showScene.checked = false; Kirigami.FormData.label: "Web page:"; text: "Show a web page instead of the moving dots" }
    RowLayout {
        visible: showWeb.checked
        QQC2.TextField { id: webPage; onTextEdited: webOnline.checked = false; placeholderText: "Choose a page (.html)"; Layout.preferredWidth: Kirigami.Units.gridUnit * 16 }
        QQC2.Button { icon.name: "document-open"; text: "Choose…"; onClicked: pickPage.open() }
        FileDialog {
            id: pickPage
            nameFilters: ["Web pages (*.html *.htm)"]
            // another page starts offline: tick the box again if you trust this one too
            onAccepted: { var was = webPage.text; webPage.text = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")); if (webPage.text !== was) webOnline.checked = false }
        }
    }
    QQC2.CheckBox { id: showScene; onToggled: if (checked) showVideo.checked = showWeb.checked = false; Kirigami.FormData.label: "Scene:"; text: "Show a Wallpaper Engine scene instead of the moving dots" }
    RowLayout {
        visible: showScene.checked
        QQC2.TextField { id: scene; placeholderText: "Choose a scene (scene.pkg)"; Layout.preferredWidth: Kirigami.Units.gridUnit * 16 }
        QQC2.Button { icon.name: "document-open"; text: "Choose…"; onClicked: pickScene.open() }
        FileDialog {
            id: pickScene
            nameFilters: ["Scenes (*.pkg scene.json)"]
            onAccepted: scene.text = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, ""))
        }
    }
    QQC2.SpinBox { id: webFps; visible: page.paged; Kirigami.FormData.label: "Frames per second:"; from: 10; to: 60 }
    QQC2.CheckBox { id: webOnline; visible: showWeb.checked; text: "Let it use the internet (only for pages you trust)" }
    QQC2.CheckBox { id: webSound; visible: page.paged; text: "Play its sound" }
    QQC2.CheckBox { id: webBattery; visible: page.paged; text: "Pause it on battery" }
    QQC2.CheckBox { id: webSong; visible: page.paged; text: "Show the song playing" }
    QQC2.CheckBox { id: webSlow; visible: page.paged && !webBattery.checked; text: "At most 15 frames a second on battery" }
    QQC2.ComboBox {
        visible: page.film
        textRole: "text"; valueRole: "value"
        model: [{ text: "As it is", value: "plain" }, { text: "Drawn in dots", value: "dots" }, { text: "Drawn in letters", value: "letters" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_VideoLook))
        onActivated: page.cfg_VideoLook = currentValue
    }
    QQC2.ComboBox {
        visible: page.film && page.drawn
        textRole: "text"; valueRole: "value"
        model: [{ text: "In your accent colour", value: "accent" }, { text: "In the video's own colours", value: "own" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_VideoColour))
        onActivated: page.cfg_VideoColour = currentValue
    }
    QQC2.ComboBox {
        visible: page.film && page.drawn; Kirigami.FormData.label: page.lettered ? "Letter density:" : "Dot density:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Low", value: "low" }, { text: "Normal", value: "normal" }, { text: "High", value: "high" }, { text: "Highest", value: "highest" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_VideoDots))
        onActivated: page.cfg_VideoDots = currentValue
    }
    QQC2.ComboBox {
        visible: page.living; Kirigami.FormData.label: "Movement:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Still", value: "still" }, { text: "Ripple", value: "ripple" }, { text: "With the music", value: "music" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_VideoMove))
        onActivated: page.cfg_VideoMove = currentValue
    }
    QQC2.ComboBox {
        visible: showVideo.checked; Kirigami.FormData.label: "Fit:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Fill the screen", value: "fill" }, { text: "Show all of it", value: "fit" }, { text: "Stretch", value: "stretch" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_VideoFit))
        onActivated: page.cfg_VideoFit = currentValue
    }
    QQC2.ComboBox {
        visible: showVideo.checked && page.cfg_VideoFit === "fill"; Kirigami.FormData.label: "Keep:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Middle", value: "middle" }, { text: "Top", value: "top" }, { text: "Bottom", value: "bottom" }, { text: "Left", value: "left" }, { text: "Right", value: "right" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_VideoKeep))
        onActivated: page.cfg_VideoKeep = currentValue
    }
    QQC2.CheckBox { id: videoSound; visible: showVideo.checked; text: "Play its sound" }
    RowLayout { visible: showVideo.checked ? videoSound.checked : page.paged && webSound.checked; Kirigami.FormData.label: "Volume:"; QQC2.Slider { id: volume; from: 0; to: 100; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 12 } QQC2.Label { text: volume.value + "%" } }
    QQC2.CheckBox { id: yields; visible: showVideo.checked ? videoSound.checked : page.paged && webSound.checked; text: "Quiet while other sound plays" }
    QQC2.CheckBox { id: videoBattery; visible: showVideo.checked; text: "Pause it on battery" }
    QQC2.ComboBox {
        visible: !page.film
        Kirigami.FormData.label: "Pattern:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Black hole", value: "blackhole" }, { text: "Swirl", value: "swirl" },
                { text: "Dunes (livelier while music plays)", value: "dunes" },
                { text: "Black hole → Disc (dives into the accretion disc while music plays)", value: "dive" },
                { text: "Jet (for tall screens: a black hole firing jets up and down)", value: "jet" },
                { text: "Life (dots that live, spread and die by simple rules)", value: "life" },
                { text: "Rain (drops and ripples on wet ground)", value: "rain" }, { text: "Starfield (a slow drift through the stars)", value: "stars" },
                { text: "Ocean waves (swells rolling in under a low sun)", value: "waves" },
                { text: "Old brick houses (the neighbours, from dusk till late)", value: "houses" },
                { text: "Riverwalk (a city across the river, and the sun and moon in the water)", value: "riverwalk" },
                { text: "Reef (fish, kelp and corals)", value: "reef" },
                { text: "Deep sea (jellyfish and anglerfish)", value: "deepsea" },
                { text: "Lake camp (a tent by the water, in every season and weather)", value: "lake" },
                { text: "Train window (a long ride past fields, villages and mountains)", value: "train" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_Pattern))
        onActivated: page.cfg_Pattern = currentValue
    }
    QQC2.ComboBox {
        visible: !page.film && ["houses", "riverwalk"].indexOf(page.cfg_Pattern) >= 0 || page.scenery; Kirigami.FormData.label: "Time of day:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "As it is outside", value: "day" }, { text: "Always night", value: "night" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_SceneTime))
        onActivated: page.cfg_SceneTime = currentValue
    }
    QQC2.ComboBox {
        visible: page.scenery; Kirigami.FormData.label: "Season:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "The real one", value: "real" }, { text: "Spring", value: "spring" }, { text: "Summer", value: "summer" }, { text: "Autumn", value: "autumn" }, { text: "Winter", value: "winter" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_SceneSeason))
        onActivated: page.cfg_SceneSeason = currentValue
    }
    QQC2.ComboBox {
        visible: page.scenery; Kirigami.FormData.label: "Weather:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "The real one (needs the Dot Board Weather widget)", value: "real" }, { text: "Clear", value: "clear" }, { text: "Cloudy", value: "cloudy" }, { text: "Rain", value: "rain" },
                { text: "Storm", value: "storm" }, { text: "Snow", value: "snow" }, { text: "Fog", value: "fog" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_SceneWeather))
        onActivated: page.cfg_SceneWeather = currentValue
    }
    QQC2.CheckBox { id: animals; visible: page.scenery; Kirigami.FormData.label: "Animals:"; text: "Those of the season" }
    QQC2.CheckBox { id: cars; visible: page.scenery && page.cfg_Pattern === "train"; Kirigami.FormData.label: "Roads:"; text: "With cars on them" }
    QQC2.ComboBox {
        visible: page.painted; Kirigami.FormData.label: "Colours:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Your colour", value: "yours" }, { text: "Soft paint", value: "soft" }, { text: "Full paint", value: "full" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_ScenePaint))
        onActivated: page.cfg_ScenePaint = currentValue
    }
    GridLayout {
        id: table
        visible: page.scenery && page.cfg_Pattern === "train"; Kirigami.FormData.label: "On the table:"; columns: 3
        Repeater {
            model: [["mug", "Mug of tea"], ["teapot", "Teapot"], ["books", "Books"], ["laptop", "Laptop"], ["plant", "Plant"], ["headphones", "Headphones"],
                    ["cat", "Sleeping cat"], ["lamp", "Lamp"], ["scone", "Scone"], ["phone", "Phone"], ["bottle", "Water bottle"]]
            QQC2.CheckBox {
                required property var modelData
                text: modelData[1]; checked: page.cfg_SceneTable.split(",").indexOf(modelData[0]) >= 0
                onToggled: { var on = page.cfg_SceneTable.split(",").filter(k => k && k !== "none" && k !== modelData[0]); if (checked) on.push(modelData[0]); page.cfg_SceneTable = on.join(",") || "none" }
            }
        }
    }
    RowLayout { visible: !page.paged; Kirigami.FormData.label: "Speed:"; QQC2.Slider { id: speed; from: 25; to: 200; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 12 } QQC2.Label { text: speed.value + "%" } }
    RowLayout { Kirigami.FormData.label: "Brightness:"; QQC2.Slider { id: bright; from: 40; to: 250; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 12 } QQC2.Label { text: bright.value + "%" } }
    QQC2.SpinBox { id: fps; visible: !page.film || page.living && page.cfg_VideoMove !== "still"; Kirigami.FormData.label: "Frames per second:"; from: 10; to: 60 }
    QQC2.CheckBox { id: covered; Kirigami.FormData.label: "Pause:"; text: "When windows cover the desktop (maximised, full screen or side by side)" }
    QQC2.CheckBox { id: battery; visible: !page.film; text: "On battery" }
    QQC2.CheckBox { id: pauseGame; text: "Pause while a game is full screen" }
    QQC2.CheckBox { id: autoTall; visible: !page.film; Kirigami.FormData.label: "Tall screens:"; text: "Auto: show the Jet on tall (portrait) screens" }
    QQC2.CheckBox { id: sky; visible: !page.film && !page.scenery && ["reef", "deepsea"].indexOf(page.cfg_Pattern) < 0; Kirigami.FormData.label: "Weather:"; text: "Rain and snow where you are (beta; needs the Dot Board Weather widget)" }
    QQC2.CheckBox { id: day; visible: !page.film || page.drawn && page.cfg_VideoColour !== "own"; Kirigami.FormData.label: "Day and night:"; text: "Follow the day: warmer dots at dawn and dusk, dimmer and cooler ones at night" }
    QQC2.CheckBox { id: dotClock; visible: page.dotted; Kirigami.FormData.label: "Clock in the dots:"; text: "The wallpaper's own dots tell the time" }
    QQC2.ComboBox {
        visible: page.dotted; enabled: dotClock.checked; Kirigami.FormData.label: "Clock style:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Woven in: the digits glow through the picture", value: "woven" }, { text: "Starlings: a flock that forms the time", value: "starlings" }, { text: "Fireflies: they drift, blink and form the time", value: "fireflies" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_DotClockStyle))
        onActivated: page.cfg_DotClockStyle = currentValue
    }
    QQC2.ComboBox {
        visible: page.dotted; enabled: dotClock.checked; Kirigami.FormData.label: "Clock place:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Top", value: "top" }, { text: "Centre", value: "centre" }, { text: "Lower third", value: "low" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_DotClockPlace))
        onActivated: page.cfg_DotClockPlace = currentValue
    }
    QQC2.ComboBox {
        visible: page.dotted; enabled: dotClock.checked; Kirigami.FormData.label: "Clock size:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "Small", value: "small" }, { text: "Medium", value: "medium" }, { text: "Large", value: "large" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_DotClockSize))
        onActivated: page.cfg_DotClockSize = currentValue
    }
    QQC2.ComboBox {
        visible: page.dotted; enabled: dotClock.checked; Kirigami.FormData.label: "Clock hours:"
        textRole: "text"; valueRole: "value"
        model: [{ text: "As KDE has it", value: "auto" }, { text: "12 hours", value: "12" }, { text: "24 hours", value: "24" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_DotClockHours))
        onActivated: page.cfg_DotClockHours = currentValue
    }
    QQC2.CheckBox { id: welcome; visible: page.dotted; Kirigami.FormData.label: "Welcome back:"; text: "After unlocking the screen, the dots fly in and form the picture" }
    QQC2.CheckBox { id: party; visible: page.dotted; Kirigami.FormData.label: "Fireworks:"; text: "At New Year, and when a countdown on the desktop ends" }
    QQC2.CheckBox { id: charging; visible: page.dotted; Kirigami.FormData.label: "Charging:"; text: "Plug in, and the dots show how full the battery is" }
    QQC2.ComboBox {
        visible: page.dotted && charging.checked; textRole: "text"; valueRole: "value"; Kirigami.FormData.label: "Charging animation:"
        model: [{ text: "Surprise me", value: "surprise" }, { text: "Big number", value: "number" }, { text: "Quiet", value: "quiet" }, { text: "Counter", value: "counter" }, { text: "Plant", value: "plant" }, { text: "Treasure chest", value: "chest" }, { text: "Pump", value: "pump" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_ChargeLook))
        onActivated: page.cfg_ChargeLook = currentValue
    }
    QQC2.CheckBox { id: hear; visible: !page.film || page.living && page.cfg_VideoMove === "music"; Kirigami.FormData.label: "Music:"; text: (page.film ? "Move with the beat (" : "Move with the beat: all but the black hole and Swirl (") + "listens only while music plays and you can see the desktop)" }
    QQC2.CheckBox { id: lyrics; Kirigami.FormData.label: "Lyrics:"; text: "Show the playing song's lyrics (from lrclib.net)" }
    QQC2.ComboBox {
        enabled: lyrics.checked
        textRole: "text"; valueRole: "value"
        model: [{ text: "In the middle", value: "middle" }, { text: "Beside boards on the left", value: "beside" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_LyricsPlace))
        onActivated: page.cfg_LyricsPlace = currentValue
    }
    QQC2.ComboBox {
        enabled: lyrics.checked
        textRole: "text"; valueRole: "value"
        model: [{ text: "Dots (FD Dots)", value: "dots" }, { text: "Serif italic (Newsreader)", value: "serif" }, { text: "Plain (your system font)", value: "plain" }]
        Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_LyricsStyle))
        onActivated: page.cfg_LyricsStyle = currentValue
    }
    RowLayout { enabled: lyrics.checked; QQC2.Label { text: "Size" } QQC2.Slider { id: lsize; from: 60; to: 160; stepSize: 10; Layout.preferredWidth: Kirigami.Units.gridUnit * 8 } QQC2.Label { text: lsize.value + "%" } }
    RowLayout { enabled: lyrics.checked; QQC2.Label { text: "Quiet the dots behind" } QQC2.Slider { id: lback; from: 0; to: 100; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 8 } QQC2.Label { text: lback.value + "%" } }
    RowLayout { enabled: lyrics.checked; QQC2.Label { text: "Timing" } QQC2.SpinBox { id: loffset; from: -5000; to: 5000; stepSize: 250 } QQC2.Label { text: "ms (more shows lines later)"; opacity: 0.7 } }
    QQC2.Label { text: "To place the lyrics anywhere, or on another wallpaper, add the Dot Board Lyrics widget instead: these step aside while it's there."; opacity: 0.7; wrapMode: Text.Wrap; Layout.maximumWidth: Kirigami.Units.gridUnit * 24 }
    QQC2.CheckBox { id: pointer; visible: page.paged; Kirigami.FormData.label: "Pointer:"; text: "Let it follow the mouse, if it was made to" }
    QQC2.CheckBox { id: follow; visible: !page.painted; Kirigami.FormData.label: "Colours:"; text: "Follow the desktop: light on a light Plasma theme (Dotware's own stays dark)" }
    QQC2.Label { text: "The dots use your accent colour."; opacity: 0.7 }
}
