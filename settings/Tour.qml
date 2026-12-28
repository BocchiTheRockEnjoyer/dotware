// A short look round Dotware, one thing a page. The installer opens it after the first install, and Dot Settings has a
// button for it (or: framework-dots-settings tour). It changes nothing by itself; only picking a look does.
// With "news" (framework-dots-settings news) it's what's new in 3.0 instead: the installer opens that once after updating.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

QQC2.ApplicationWindow {
    id: app
    readonly property bool news: Qt.application.arguments.indexOf("news") >= 0
    title: news ? "What's new in Dotware" : "Welcome to Dotware"
    width: 820; height: 580
    minimumWidth: 720; minimumHeight: 540
    visible: false                    // shown once named, below
    color: Kirigami.Theme.backgroundColor
    font.family: "Space Mono"

    readonly property color ink: Kirigami.Theme.textColor
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color accentText: Kirigami.Theme.backgroundColor.hslLightness > 0.5 ? Qt.darker(accent, 1.55) : accent
    readonly property string tool: '"$HOME/.local/bin/framework-dots-settings"'
    property int page: 0
    property var looks: []
    property string using: ""           // the look being switched to
    property bool altSpace: true        // Alt+Space opens Dot Search here
    property bool whisper: true         // dictation has what it needs

    P5Support.DataSource {
        id: sh
        engine: "executable"
        property var cbs: ({})
        onNewData: (src, d) => { var cb = cbs[src]; delete cbs[src]; disconnectSource(src); if (cb) cb(d["exit code"], String(d.stdout || "")) }
    }
    function run(cmd, cb) { sh.cbs[cmd] = cb || null; sh.connectSource(cmd) }
    Component.onCompleted: {
        Qt.application.domain = "dots.framework"; Qt.application.name = "Dot Settings"      // its name in the dock (see Main.qml)
        visible = true
        run(tool + " look json", (code, out) => { try { looks = JSON.parse(out).filter(l => l.ready) } catch (e) {} })
        run('[ -e "${XDG_DATA_HOME:-$HOME/.local/share}/framework-dots/alt-space" ]', code => altSpace = code === 0)
        run("command -v whisper-cli >/dev/null", code => whisper = code === 0)
    }

    // each page: its picture, its title, what it says, and rows of [what to press, what it does]
    readonly property var pages: news ? fresh : tour
    // what's new: rows of [title, what it is, the Dot Settings page it's on]
    readonly property var fresh: [
        { art: "news", title: "New in 3.0: wallpapers", text: "Your desktop can show much more than dots.", rows: [], items: [
            ["Videos, web pages and scenes", "Drop a video or web page on Dot Settings, or pick from your list. Scenes are Wallpaper Engine's, from your own Steam copy.", "Wallpaper"],
            ["Playlists and shuffle", "Favourites in groups that take turns, each breaking into dots as the next appears. Super+Shift+W can show the next one; turn it on under Shuffle.", "Wallpaper"],
            ["One for each screen", "With two screens or more, each can have its own wallpaper and settings.", "Wallpaper"],
            ["Day and night", "Light and dark mode can each keep their own wallpaper.", "Wallpaper"]] },
        { art: "news", title: "Looks and looking after it", text: "Keeping your setup, and finding out what's wrong.", rows: [], items: [
            ["Looks remember the wallpaper", "A saved look brings back the very video, page or scene, with its settings. A shared one names a Workshop wallpaper.", "Looks"],
            ["Back up and move", "Settings, looks and favourites in one file, for another computer or a reinstall.", "Updates"],
            ["Doctor", "Says why a wallpaper won't play, and how hard the wallpaper and widgets work the graphics chip.", "Doctor"]] },
        { art: "news", title: "Dot Settings", text: "Easier to find your way round, and room for more.", rows: [], items: [
            ["A new layout", "Pages down the left in four groups, with a search box over them.", "Looks"],
            ["Smaller size", "Fits more on the screen: bar, widgets and apps. It's under Windows, Size.", "Windows"]] }
    ]
    readonly property var tour: [
        { art: "hole", title: "Welcome to Dotware", text: "Your desktop is made of dots now. This takes about a minute and shows you what isn't obvious at first sight.",
          rows: [["Next", "or the → key goes on, ← goes back"], ["Esc", "leaves; the tour stays in Dot Settings, under Updates"]] },
        { art: "search", title: "Dot Search", text: altSpace ? "Press Alt+Space anywhere and type. Tab finishes the word, Enter opens it. It does more than find apps:"
                                                             : "Click the nine dots in the dock and type. Tab finishes the word, Enter opens it. It does more than find apps:",
          rows: [["10 usd in eur", "money, units and maths"], ["timer 10m tea", "starts a timer in the bar"], ["win", "finds a window you have open"], ["clip", "what you copied lately"], ["quiet 1h", "Do Not Disturb for an hour"]] },
        { art: "looks", title: "Looks", text: "A look is the whole setup under one name. Click one to try it; you can come back to this one any time.", rows: [] },
        { art: "bar", title: "The bar", text: "Most things up there open or switch something when you click them.",
          rows: [["Clock", "calendar and weather (right-click it, Configure, to set your city)"], ["Battery", "a day's graph, what's using power, and power profiles"], ["Hourglass", "focus rounds, and today's screen time"], ["Bell", "notifications; middle-click for quiet mode"], ["Cup", "keeps the screen awake"]] },
        { art: "mic", title: "Dictation", text: "Press Super+H anywhere and talk. The words are typed where your cursor is, and nothing leaves your computer.",
          rows: [["Tap", "to start, and again to stop"], ["Hold", "to talk only while it's down"], ["First time", whisper ? "it downloads a speech model, about 550 MB" : "install its parts in Dot Settings, under Updates"]] },
        { art: "boards", title: "The desktop", text: "The wallpaper is alive: some patterns move with your music, and it shows the words of the song that's playing.",
          rows: [["More boards", "right-click the desktop, Add Widgets, search for Dot"], ["Move them", "right-click the desktop, Enter Edit Mode"], ["Patterns", "in Dot Settings, under Wallpaper"]] },
        { art: "wall", title: "Your own wallpaper", text: "A video, a web page or a Wallpaper Engine scene can be your wallpaper too, as it is or drawn in dots.",
          rows: [["Choose one", "in Dot Settings, under Wallpaper"], ["Favourites", "star the ones you like, and they can take turns"], ["In Dot Search", "wallpaper and a name, or next wallpaper"]] },
        { art: "done", title: "That's it", text: "Dot Settings, in the app menu, has all the switches. If something looks off, its Doctor page checks every part.",
          rows: [["Undo it all", "bash ~/.local/share/framework-dots/uninstall.sh"]] }
    ]
    readonly property var art: ({
        search: ["...#####.......", "..#.....#......", ".#.......#.....", ".#.......#.....", ".#.......#.....", ".#.......#.....", ".#.......#.....", "..#.....#......", "...#####.#.....", "..........#....", "...........#...", "............#.."],
        bar:    ["###############", "#.#.#.....#.#.#", "###############", "...............", "....#######....", "....#.....#....", "....#.###.#....", "....#.....#....", "....#.###.#....", "....#.....#....", "....#######...."],
        mic:    [".....###.....", "....#####....", "....#####....", "....#####....", "....#####....", ".#..#####..#.", ".#..#####..#.", ".#...###...#.", "..#.......#..", "...#######...", "......#......", "......#......", "....#####...."],
        wall:   ["#################", "#...............#", "#..##...........#", "#.####......#...#", "#.####.....###..#", "#..##.....#####.#", "#.....#..######.#", "#....###.########", "#...#############", "#..##############", "#################"],
        boards: ["#######.#######", "#.....#.#.....#", "#.#.#.#.#.###.#", "#.....#.#.....#", "#######.#######", "...............", "#######.#######", "#.....#.#.....#", "#.###.#.#.#.#.#", "#.....#.#.....#", "#######.#######"],
        done:   ["............#", "...........##", "..........##.", ".........##..", "#.......##...", "##.....##....", ".##...##.....", "..##.##......", "...###.......", "....#........"]
    })
    function go(n) { if (page + n >= 0 && page + n < pages.length) page += n; else if (n > 0) Qt.quit() }
    function show_(where) { run("setsid " + tool + " open " + where + " >/dev/null 2>&1 &") }
    Shortcut { sequences: ["Right", "PgDown"]; onActivated: if (app.page < app.pages.length - 1) app.go(1) }
    Shortcut { sequences: ["Left", "PgUp"]; onActivated: app.go(-1) }
    Shortcut { sequence: "Escape"; onActivated: Qt.quit() }

    ColumnLayout {
        anchors { fill: parent; margins: 32 }
        spacing: 0
        Item {
            id: body
            Layout.fillWidth: true; Layout.fillHeight: true
            readonly property var now: app.pages[app.page]
            // the pages change with a short fade
            opacity: 1
            Connections { target: app; function onPageChanged() { fade.restart() } }
            NumberAnimation { id: fade; target: body; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad }
            RowLayout {
                anchors.fill: parent; spacing: 36
                Rectangle {
                    Layout.preferredWidth: 230; Layout.fillHeight: true; Layout.bottomMargin: 24
                    visible: body.now.art !== "looks" && !app.news
                    radius: 8; color: "#0c0c0c"; border.width: 1; border.color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.14)
                    LookPicture { anchors { fill: parent; margins: 1 } visible: body.now.art === "hole"; set: ({ mode: "dark", "wp.Pattern": "dive", wallpaper: "dots" }) }
                    DotGlyph { anchors.centerIn: parent; visible: rows.length > 0; rows: app.art[body.now.art] || []; dot: 9; color: app.accent }
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.bottomMargin: 24; spacing: 14
                    QQC2.Label { text: body.now.title; font.pixelSize: 26; font.bold: true }
                    QQC2.Label { text: body.now.text; Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.8; lineHeight: 1.15 }
                    GridLayout {
                        visible: body.now.rows.length > 0
                        columns: 2; columnSpacing: 18; rowSpacing: 12; Layout.topMargin: 8; Layout.fillWidth: true
                        Repeater {
                            model: body.now.rows.reduce((a, r) => a.concat(r), [])
                            QQC2.Label {
                                required property string modelData
                                required property int index
                                text: modelData; textFormat: Text.PlainText; wrapMode: Text.Wrap
                                Layout.fillWidth: index % 2 === 1; Layout.alignment: Qt.AlignTop
                                font.bold: index % 2 === 0; color: index % 2 === 0 ? app.accentText : app.ink; opacity: index % 2 === 0 ? 1 : 0.8
                            }
                        }
                    }
                    QQC2.ScrollView {      // what's new; it scrolls if the letters are too big for the window
                        id: list
                        visible: app.news
                        Layout.fillWidth: true; Layout.fillHeight: true; contentWidth: availableWidth; clip: true
                        ColumnLayout {
                            width: list.availableWidth; spacing: 16
                            Repeater {
                                model: body.now.items || []
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true; spacing: 18
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 3
                                        QQC2.Label { text: modelData[0]; font.bold: true; color: app.accentText; Layout.fillWidth: true; wrapMode: Text.Wrap }
                                        QQC2.Label { text: modelData[1]; opacity: 0.8; Layout.fillWidth: true; wrapMode: Text.Wrap }
                                    }
                                    QQC2.Button {
                                        text: "Show me"; Accessible.name: "Show " + modelData[0]
                                        onClicked: app.show_(modelData[2])
                                        Keys.onReturnPressed: clicked(); Keys.onEnterPressed: clicked()
                                    }
                                }
                            }
                        }
                    }
                    Flow {
                        visible: body.now.art === "looks"
                        Layout.fillWidth: true; spacing: 14
                        Repeater {
                            model: app.looks
                            QQC2.AbstractButton {
                                id: card
                                required property var modelData
                                width: 340; height: 146; hoverEnabled: true; enabled: app.using === ""
                                Accessible.name: modelData.name
                                onClicked: { app.using = modelData.name; app.run(app.tool + " look use '" + modelData.name.replace(/'/g, "'\\''") + "'", () => app.using = "") }
                                background: Rectangle {
                                    radius: 6; color: Qt.rgba(app.ink.r, app.ink.g, app.ink.b, card.hovered ? 0.08 : 0.04)
                                    border.width: 1; border.color: app.using === card.modelData.name || card.visualFocus ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.14)
                                }
                                contentItem: Item {
                                    LookPicture { x: 6; y: 6; width: parent.width - 12; height: 100; set: card.modelData.set }
                                    QQC2.Label { anchors { left: parent.left; bottom: parent.bottom; margins: 10 } text: app.using === card.modelData.name ? "Switching…" : card.modelData.name; textFormat: Text.PlainText }
                                }
                            }
                        }
                    }
                    RowLayout {
                        visible: body.now.art === "done"; spacing: 10; Layout.topMargin: 8
                        QQC2.Button { text: "Open Dot Settings"; onClicked: app.run("setsid " + app.tool + " open Looks >/dev/null 2>&1 &", () => leave.start()) }
                        QQC2.Button { text: "Run the Doctor"; onClicked: app.run("setsid " + app.tool + " open Doctor >/dev/null 2>&1 &", () => leave.start()) }
                        Timer { id: leave; interval: 1200; onTriggered: Qt.quit() }
                    }
                    Item { Layout.fillHeight: true; visible: !app.news }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            Row {
                spacing: 8
                Accessible.name: "Page " + (app.page + 1) + " of " + app.pages.length
                Repeater {
                    model: app.pages.length
                    Rectangle {
                        required property int index
                        width: 10; height: 10; radius: 5; color: index === app.page ? app.accent : Qt.rgba(app.ink.r, app.ink.g, app.ink.b, 0.2)
                        TapHandler { onTapped: app.page = parent.index }
                    }
                }
            }
            Item { Layout.fillWidth: true }
            QQC2.Button { text: "Back"; visible: app.page > 0; onClicked: app.go(-1) }
            QQC2.Button { text: app.page === app.pages.length - 1 ? "Done" : "Next"; highlighted: true; focus: true; onClicked: app.go(1) }
        }
    }
}
