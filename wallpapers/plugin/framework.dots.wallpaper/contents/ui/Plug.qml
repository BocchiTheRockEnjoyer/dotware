import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Says when the charger is plugged in (not when it already was), and how full the battery is
Item {
    id: plug
    readonly property var charger: src.data["AC Adapter"]
    readonly property var battery: src.data["Battery"]
    readonly property int percent: battery && battery["Has Battery"] !== false && battery["Percent"] !== undefined ? battery["Percent"] : -1
    readonly property int state: charger && charger["Plugged in"] !== undefined ? (charger["Plugged in"] ? 1 : 0) : -1
    property int was: -1
    signal plugged()
    onStateChanged: { var fresh = was === 0 && state === 1; if (state >= 0) was = state; if (fresh) plugged() }
    P5Support.DataSource { id: src; engine: "powermanagement"; connectedSources: ["AC Adapter", "Battery"] }
}
