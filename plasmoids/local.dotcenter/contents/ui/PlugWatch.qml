import QtQuick
import org.kde.plasma.plasma5support as P5Support

// The charger or a screen going in or out: what switches by itself then (wallpapers, looks, Auto power mode, 60 Hz) is told by the
// battery widget. Without that one in a bar, the first of these does it: `others` are the widgets that go before this one.
Item {
    id: watch
    property var others: ["local.dotbatterypercent"]
    readonly property var charger: src.data["AC Adapter"]
    readonly property int state: charger && charger["Plugged in"] !== undefined ? (charger["Plugged in"] ? 1 : 0) : -1
    readonly property int screens: Qt.application.screens.length
    onStateChanged: if (state >= 0) tick.restart()
    onScreensChanged: tick.restart()
    Timer { interval: 8000; running: true; onTriggered: tick.restart() }      // and once after logging in
    Timer {
        id: tick; interval: 3000       // a short wait rides out a wobbly plug
        // (still busy with the last one: after it, or this change would be missed)
        onTriggered: if (sh.connectedSources.length) restart(); else sh.connectSource("grep -qsE '^plugin=(" + watch.others.join("|").replace(/\./g, "\\.") + ")$' \"${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc\" || \"$HOME/.local/bin/framework-dots-settings\" tick-power >/dev/null 2>&1; true")
    }
    P5Support.DataSource { id: sh; engine: "executable"; onNewData: s => disconnectSource(s) }
    P5Support.DataSource { id: src; engine: "powermanagement"; connectedSources: ["AC Adapter"] }
}
