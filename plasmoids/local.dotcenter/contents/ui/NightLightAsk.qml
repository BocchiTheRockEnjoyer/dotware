import QtQuick
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.workspace.dbus as DBus

// NightLight.qml for Plasma 6.3, which can't watch properties: asks every few seconds
Item {
    id: night
    signal setup()
    property bool available: false
    property bool enabledInSettings: false
    property bool inhibited: false
    readonly property bool active: enabledInSettings && !inhibited
    function toggle() { if (enabledInSettings) NightLightInhibitor.toggleInhibition(); else setup(); again.restart() }
    function ask() {
        const reply = DBus.SessionBus.asyncCall({ service: "org.kde.KWin.NightLight", path: "/org/kde/KWin/NightLight", iface: "org.freedesktop.DBus.Properties", member: "GetAll", arguments: [new DBus.string("org.kde.KWin.NightLight")] })
        reply.finished.connect(() => {
            if (!reply.isError) {
                const v = reply.value, on = k => { const x = v[k]; return x === true || !!(x && x.value === true) }
                night.available = on("available"); night.enabledInSettings = on("enabled"); night.inhibited = on("inhibited")
            }
            reply.destroy()
        })
    }
    Timer { id: again; interval: 500; onTriggered: night.ask() }
    Timer { interval: 3000; repeat: true; running: true; triggeredOnStart: true; onTriggered: night.ask() }
}
