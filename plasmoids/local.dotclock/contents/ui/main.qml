import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    readonly property string city: Plasmoid.configuration.city.trim()
    readonly property bool f: Plasmoid.configuration.fahrenheit
    readonly property bool both: Plasmoid.configuration.bothUnits       // the one above first, then the other
    function other(v) { return f ? (v - 32) * 5 / 9 : v * 9 / 5 + 32 }
    function degrees(v) { return Math.round(v) + (both ? "/" + Math.round(other(v)) : "") + "°" }
    readonly property color bg: Kirigami.Theme.backgroundColor
    readonly property color rainBlue: 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b < 0.5 ? "#5aa9ff" : "#1f6fc4"
    // the city's own time, in minutes after midnight
    property int cityOffset: 0
    readonly property int cityMinutes: Math.floor((now.getTime() / 1000 + cityOffset) / 60) % 1440
    function minutes(t) { return Number(t.slice(11, 13)) * 60 + Number(t.slice(14, 16)) }
    // the extra figures chosen in Dot Settings
    readonly property var details: { var c = Plasmoid.configuration; return !cur || !today ? [] : [
        c.showWind && ["Wind", Math.round(cur.wind_speed_10m) + " " + windUnit + " " + compass(cur.wind_direction_10m)],
        c.showHumidity && ["Humidity", Math.round(cur.relative_humidity_2m) + "%"],
        c.showUv && ["UV", Math.round(today.uv) + " " + uvWord(today.uv)],
        c.showPressure && ["Pressure", Math.round(cur.surface_pressure) + " hPa"]].filter(x => x) }
    property var cur: null
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: { var d = new Date(); if (d.getMinutes() !== root.now.getMinutes() || d.getDate() !== root.now.getDate()) root.now = d } }
    property var days: []
    property var hours: []
    property var today: null
    readonly property string windUnit: f ? "mph" : "km/h"
    function words(c) {
        return c === 0 ? "Clear" : c === 1 ? "Mostly clear" : c === 2 ? "Partly cloudy" : c === 3 ? "Overcast" : c <= 48 ? "Fog" : c <= 57 ? "Drizzle"
            : c <= 67 ? "Rain" : c <= 77 ? "Snow" : c <= 82 ? "Showers" : c <= 86 ? "Snow showers" : "Thunderstorm"
    }
    function compass(d) { return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Math.round(d / 45) % 8] }
    readonly property string hm: ({ "12": "h:mm AP", "24": "HH:mm" })[Plasmoid.configuration.hours] || Qt.locale().timeFormat(Locale.ShortFormat)      // 12 or 24 hours (Dot Settings), or as KDE has it
    function clockOf(t) { var h = Number(t.slice(11, 13)), m = Number(t.slice(14, 16)); return Qt.formatTime(new Date(2000, 0, 1, h, m), hm) }
    function hourOf(t) { var h = Number(t.slice(11, 13)); return hm.toLowerCase().indexOf("a") >= 0 ? (h % 12 || 12) + (h < 12 ? "a" : "p") : String(h).padStart(2, "0") }
    function uvWord(u) { return u < 3 ? "low" : u < 6 ? "moderate" : u < 8 ? "high" : u < 11 ? "very high" : "extreme" }
    property string place: ""
    property string err: ""
    property int req: 0
    property int tries: 0
    property double last: 0             // when the weather was last asked for
    readonly property var icons: ({
        sun: [".....#.....", ".#.......#.", "...........", "....###....", "...#####...", "#..#####..#", "...#####...", "....###....", "...........", ".#.......#.", ".....#....."],
        moon: ["....###....", "..##.......", ".##........", ".##........", "##.........", "##.........", "##........#", ".##......#.", ".###...##..", "..#######..", "....###...."],
        cloud: ["...........", "...........", "....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", "...........", "...........", "..........."],
        rain: ["....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", "...........", "..#..#..#..", ".#..#..#...", "..#..#..#..", ".#..#..#..."],
        snow: [".....#.....", "..#..#..#..", "...#.#.#...", ".#..###..#.", "..##.#.##..", "###########", "..##.#.##..", ".#..###..#.", "...#.#.#...", "..#..#..#..", ".....#....."],
        fog: ["...........", ".#########.", "...........", "#######....", "...........", "..#########", "...........", "########...", "...........", "...#######.", "..........."],
        storm: ["....###....", "..##...#...", ".#......##.", "#.........#", "#.........#", ".#########.", ".....##....", "....##.....", "...#####...", ".....##....", "....##....."] })
    function kind(c, day) { return c <= 1 ? (day === 0 ? "moon" : "sun") : c <= 3 ? "cloud" : c <= 48 ? "fog" : c >= 95 ? "storm" : (c >= 71 && c <= 77) || c === 85 || c === 86 ? "snow" : "rain" }
    // Fetched with curl: Qt's own requests can hang on HTTPS (Qt 6.12 with OpenSSL 4 and HTTP/2)
    property int calls: 0
    function get(url, cb) {
        var n = ++calls, id = req
        fetcher.wanted[n] = function (code, out) {
            if (id !== root.req) return
            if (code !== 0) { root.failed(); return }
            try { cb(JSON.parse(out)) } catch (e) { root.failed() }
        }
        fetcher.connectSource("curl -sf --max-time 15 '" + url.replace(/'/g, "%27") + "' # " + n)
    }
    P5Support.DataSource {
        id: fetcher
        engine: "executable"
        property var wanted: ({})
        onNewData: function (cmd, data) {
            disconnectSource(cmd)
            var n = Number(cmd.split("# ").pop()), f = wanted[n]; delete wanted[n]
            if (f) f(data["exit code"], data["stdout"] || "")
        }
    }
    // no answer (Wi-Fi often isn't up yet just after logging in): again in 30 seconds, then a little longer each time
    function failed() { err = "Weather unavailable"; tries++; last = Date.now() - 900000 + Math.min(600000, 30000 * tries) }
    function refresh() {
        req++; err = ""; last = Date.now()
        if (!city) { cur = null; days = []; rain = null; fetcher.connectSource("rm -f \"$HOME/.cache/framework-dots/place\""); return }
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), g => {
            if (!g.results || !g.results.length) { root.err = "City not found"; root.cur = null; root.rain = null; return }
            var p = g.results[0]; root.place = p.name
            // for the wallpaper, which can follow the day: roughly where that is
            fetcher.connectSource("mkdir -p \"$HOME/.cache/framework-dots\" && echo " + Number(p.latitude).toFixed(1) + " " + Number(p.longitude).toFixed(1) + " > \"$HOME/.cache/framework-dots/place\"")
            get("https://api.open-meteo.com/v1/forecast?latitude=" + p.latitude + "&longitude=" + p.longitude + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m,wind_direction_10m,surface_pressure&hourly=temperature_2m,precipitation_probability&forecast_hours=13&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max&minutely_15=precipitation&forecast_minutely_15=12&forecast_days=7&timezone=auto&temperature_unit=" + (root.f ? "fahrenheit" : "celsius") + "&wind_speed_unit=" + (root.f ? "mph" : "kmh"), w => {
                root.cur = w.current; root.tries = 0
                root.rain = root.rainAhead(w, Date.now()); root.tellRain()
                root.today = { rise: w.daily.sunrise[0], set: w.daily.sunset[0], uv: w.daily.uv_index_max[0] }
                root.hours = w.hourly.time.map((t, i) => ({ t: t, v: w.hourly.temperature_2m[i], p: w.hourly.precipitation_probability[i] }))
                root.cityOffset = w.utc_offset_seconds || 0
                root.days = w.daily.time.map((t, i) => ({ d: t, c: w.daily.weather_code[i], hi: w.daily.temperature_2m_max[i], lo: w.daily.temperature_2m_min[i], p: w.daily.precipitation_probability_max[i] }))
            })
        })
    }
    onCityChanged: refresh()
    onFChanged: refresh()
    Component.onCompleted: refresh()
    // every 15 minutes, by the clock rather than by counting, so it catches up after sleep
    Timer { interval: 15000; repeat: true; running: root.city !== ""; onTriggered: if (Date.now() - root.last >= 900000 || Date.now() < root.last) root.refresh() }

    // ---- rain in the next hour, from the 15-minute forecast: a notification once per shower, and a drop in the bar ----
    // { start, end (ms), now: raining already, heavy, snow } or null when it stays dry for the next hour
    property var rain: null
    function rainAhead(w, now) {
        var m = w.minutely_15; if (!m || !m.time || !m.precipitation) return null
        var off = (w.utc_offset_seconds || 0) * 1000, wet = 0.2, at = m.time.map(t => Date.parse(t + ":00Z") - off)
        var first = -1
        for (var i = 0; i < at.length; i++) {
            if (at[i] + 900000 <= now) continue                       // a slot that's already over
            if (at[i] > now + 3600000) break                           // only the next hour
            if ((m.precipitation[i] || 0) >= wet) { first = i; break }
        }
        if (first < 0) return null
        var last = first, most = 0
        while (last + 1 < at.length && (m.precipitation[last + 1] || 0) >= wet / 2) last++
        for (var k = first; k <= last; k++) most = Math.max(most, m.precipitation[k] || 0)
        var cold = w.current && w.current.temperature_2m <= (root.f ? 33 : 0.5)
        return { start: Math.max(now, at[first]), end: at[last] + 900000, now: at[first] <= now, heavy: most >= 1.5, snow: cold, open: last === at.length - 1 }
    }
    function tellRain() {
        var r = rain
        if (!r || r.now || !Plasmoid.configuration.rainAlert) return
        var told = Number(Plasmoid.configuration.rainTold) || 0
        if (Math.abs(r.start - told) < 5400000) return                // already told about this one
        Plasmoid.configuration.rainTold = String(r.start)
        var mins = Math.max(5, Math.round((r.start - Date.now()) / 300000) * 5), reach = Math.round((r.end - r.start) / 900000) * 15
        var what = r.snow ? "Snow" : r.heavy ? "Heavy rain" : "Rain"
        var title = what + " in about " + mins + " min"
        var body = (r.snow ? "snow" : r.heavy ? "heavy rain" : "light rain") + " from " + Qt.formatTime(new Date(r.start), root.hm)
                 + (r.open ? ", for over an hour." : reach >= 15 ? ", for about " + (reach >= 60 ? Math.floor(reach / 60) + " h" + (reach % 60 ? " " + reach % 60 + " min" : "") : reach + " min") + "." : ".")
        body = body.charAt(0).toUpperCase() + body.slice(1)
        var icon = r.snow ? "weather-snow" : "weather-showers", words = " '" + title + "' '" + body.replace(/'/g, "") + "'"
        fetcher.connectSource("if command -v notify-send >/dev/null; then notify-send -a Weather -i " + icon + words + "; else "       // (Debian and Ubuntu don't always have it)
            + "busctl --user call -- org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications Notify 'susssasa{sv}i' Weather 0 " + icon + words + " 0 0 -1; fi # rain" + Date.now())
    }
    readonly property bool rainSoon: !!rain && rain.end > now.getTime() && Plasmoid.configuration.rainAlert
    toolTipTextFormat: Text.PlainText
    toolTipMainText: Qt.formatDate(now, Qt.locale(), Locale.LongFormat)
    toolTipSubText: cur ? place + "  " + degrees(cur.temperature_2m) : ""

    compactRepresentation: MouseArea {
        // in a bar on the side of the screen: big hours over big minutes, shrunk if they're too wide, with a small AM or PM
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real fit: upright ? Math.max(0.2, Math.min(1, (width - 4) / Math.max(1, stack.width))) : 1
        readonly property real tall: stack.implicitHeight * fit + (drops.visible ? drops.height + 4 : 0) + Kirigami.Units.smallSpacing * 2
        Layout.minimumHeight: upright ? tall : 0; Layout.preferredHeight: upright ? tall : -1; Layout.maximumHeight: upright ? tall : Infinity
        Layout.minimumWidth: upright ? 0 : row.implicitWidth + (drops.visible ? drops.width + 6 : 0) + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: upright ? -1 : Layout.minimumWidth
        Layout.maximumWidth: upright ? Infinity : Layout.minimumWidth
        onClicked: root.expanded = !root.expanded
        Text {
            id: row
            visible: !parent.upright
            anchors.centerIn: parent
            text: (Plasmoid.configuration.showDate ? root.now.toLocaleDateString(Qt.locale(), Locale.ShortFormat) + "  " : "") + Qt.formatTime(root.now, root.hm)
            font.family: "FD Dots"; font.capitalization: Font.AllUppercase; font.pointSize: 13; color: Kirigami.Theme.textColor
            anchors.horizontalCenterOffset: drops.visible ? -(drops.width + 6) / 2 : 0
        }
        Column {
            id: stack
            visible: parent.upright
            anchors { centerIn: parent; verticalCenterOffset: drops.visible ? -(drops.height + 4) / 2 : 0 }
            scale: parent.fit
            readonly property bool twelve: /a/i.test(root.hm)
            component Big: Text { anchors.horizontalCenter: parent.horizontalCenter; font.family: "FD Dots"; font.pointSize: 24; color: Kirigami.Theme.textColor }
            Big { text: String(stack.twelve ? root.now.getHours() % 12 || 12 : root.now.getHours()).padStart(2, "0") }
            Big { text: String(root.now.getMinutes()).padStart(2, "0") }
            Big { visible: stack.twelve; text: root.now.getHours() < 12 ? "AM" : "PM"; font.pointSize: 12; opacity: 0.6 }
        }
        // rain coming: a few falling dots in the accent after the time
        Item {
            id: drops
            visible: root.rainSoon
            width: 9; height: 14
            x: parent.upright ? (parent.width - width) / 2 : row.x + row.width + 6
            y: parent.upright ? parent.height - height - Kirigami.Units.smallSpacing : row.y + (row.height - height) / 2
            property int step: 0
            Timer { interval: 220; repeat: true; running: drops.visible; onTriggered: drops.step = (drops.step + 1) % 4 }
            Repeater {
                model: [[6, 0], [3, 5], [0, 10], [7, 7]]
                Rectangle {
                    required property var modelData; required property int index
                    x: modelData[0]; y: (modelData[1] + drops.step * 1.5) % 14; width: 2.4; height: 2.4; radius: 1.2
                    color: Kirigami.Theme.highlightColor; opacity: index === 3 ? 0.5 : 1
                }
            }
        }
    }
    fullRepresentation: Item {
        LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true      // the same way round in every language: only some of it would flip
        Layout.minimumWidth: page.implicitWidth + 48
        Layout.minimumHeight: page.implicitHeight + 40
        Layout.preferredWidth: Layout.minimumWidth
        Layout.preferredHeight: Layout.minimumHeight
        ColumnLayout {
            id: page
            readonly property int half: 360         // the calendar and the forecast each, with 32 between
            anchors.centerIn: parent
            spacing: 16
            component Small: Text { color: Kirigami.Theme.textColor; font: Kirigami.Theme.smallFont }
            component Dots: Text { color: Kirigami.Theme.textColor; font.family: "FD Dots"; font.capitalization: Font.AllUppercase }
            RowLayout {
                Layout.preferredWidth: 752
                spacing: 16
                ColumnLayout {
                    spacing: 4
                    Dots { text: Qt.locale().dayName(root.now.getDay()); font.pointSize: 28; Layout.fillWidth: true; horizontalAlignment: Text.AlignLeft; elide: Text.ElideRight }
                    // the long date, without the weekday that's above it
                    Text { text: Qt.formatDate(root.now, Qt.locale().dateFormat(Locale.LongFormat).replace(/^d{3,4}[^dMy']*|[^dMy']*\bd{3,4}$/g, "")); color: Kirigami.Theme.textColor; opacity: 0.6; font: Kirigami.Theme.defaultFont }
                }
                ColumnLayout {
                    visible: root.cur !== null
                    spacing: 2
                    Text { Layout.alignment: Qt.AlignRight; text: root.cur ? root.words(root.cur.weather_code) : ""; color: Kirigami.Theme.textColor; font: Kirigami.Theme.defaultFont }
                    Small { Layout.alignment: Qt.AlignRight; opacity: 0.6; text: root.cur ? root.place + ", feels " + root.degrees(root.cur.apparent_temperature) : "" }
                    Small {
                        visible: root.rainSoon || root.err !== ""; Layout.alignment: Qt.AlignRight; color: Kirigami.Theme.highlightColor
                        text: root.err ? root.err : !root.rain ? "" : (root.rain.snow ? "Snow" : "Rain") + (root.rain.now ? " now" : " from " + Qt.formatTime(new Date(root.rain.start), root.hm))
                              + (root.rain.open ? "" : " until " + Qt.formatTime(new Date(root.rain.end), root.hm))
                    }
                }
                DotIcon { visible: root.cur !== null; pitch: 4; color: Kirigami.Theme.highlightColor; rows: root.icons[root.cur ? root.kind(root.cur.weather_code, root.cur.is_day) : "cloud"] }
                Dots { visible: root.cur !== null; text: root.cur ? Math.round(root.cur.temperature_2m) + "°" : ""; font.pointSize: 34 }
                ColumnLayout {
                    visible: root.cur !== null && root.both
                    spacing: 0
                    // the main one's letter, and the other unit under it
                    Dots { text: root.f ? "F" : "C"; font.pointSize: 17; opacity: 0.6 }
                    Dots { text: root.cur ? Math.round(root.other(root.cur.temperature_2m)) + "°" + (root.f ? "C" : "F") : ""; font.pointSize: 17; opacity: 0.6 }
                }
            }
            Sky { visible: root.cur !== null && root.today !== null && Plasmoid.configuration.showSun; r: root; Layout.preferredWidth: 752 }
            RowLayout {
                spacing: 32
                Layout.alignment: Qt.AlignHCenter
                Month { id: month; today: root.now; wide: page.half; tall: forecast.visible ? forecast.implicitHeight : 0; Layout.fillWidth: false; Layout.alignment: Qt.AlignTop }
                Small {
                    visible: root.cur === null
                    Layout.preferredWidth: page.half; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; opacity: 0.6
                    text: !root.city ? "Right-click the clock and configure it to set your city." : root.err || "Getting the weather…"
                }
                ColumnLayout {
                    id: forecast
                    visible: root.cur !== null && (Plasmoid.configuration.showHours || Plasmoid.configuration.showDays || root.details.length > 0)
                    Layout.preferredWidth: page.half
                    Layout.alignment: Qt.AlignTop
                    spacing: 12
                    Hours { visible: Plasmoid.configuration.showHours && root.hours.length > 1; r: root }
                    Week { visible: Plasmoid.configuration.showDays && root.days.length > 0; r: root; Layout.preferredWidth: page.half }
                    // the extra figures, spread evenly however many there are
                    Row {
                        visible: root.details.length > 0
                        Repeater {
                            model: root.details
                            Column {
                                id: detail
                                required property var modelData
                                width: page.half / root.details.length
                                spacing: 2
                                Small { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: detail.modelData[0]; opacity: 0.6 }
                                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: detail.modelData[1]; color: Kirigami.Theme.textColor; font: Kirigami.Theme.defaultFont }
                            }
                        }
                    }
                }
            }
        }
        Connections { target: root; function onExpandedChanged() { if (!root.expanded) month.ahead = 0 } }
    }
}
