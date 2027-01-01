import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker

PlasmoidItem {
    id: root
    signal refreshed()
    property var dash: null
    property var spot: null
    preferredRepresentation: fullRepresentation      // we open our own window, so Plasma shouldn't
    toolTipMainText: "Apps"
    toolTipSubText: "Search and open your apps"
    Plasmoid.icon: "view-app-grid-symbolic"
    readonly property var cfg: Plasmoid.configuration      // Dot Search reads its switches here (set from Dot Settings)

    readonly property var favourites: apps.favoritesModel

    function toggle(item) {
        if (!dash) dash = dashComponent.createObject(item, { visualParent: item })
        if (dash) dash.toggle()
    }
    // the widget's shortcut (Alt+Space) opens Dot Search; clicking the button opens the full launcher
    function search(item) {
        if (dash && dash.visible) dash.toggle()
        if (!spot) spot = spotComponent.createObject(item, { visualParent: item })
        if (spot && spot.visible) spot.poke()     // more typing from the desktop, or Alt+Space again to close
        else if (spot) spot.toggle()
    }

    fullRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? 0 : height
        Layout.maximumWidth: Layout.minimumWidth
        Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : 0
        hoverEnabled: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Button; Accessible.name: "Apps"; Accessible.onPressAction: root.toggle(button)
        Keys.onSpacePressed: root.toggle(button)
        Keys.onReturnPressed: root.toggle(button)
        onClicked: root.toggle(button)
        Connections { target: Plasmoid; function onActivated() { root.search(button) } }
        // An 8x8 LED panel: nine 2x2 blocks lit (apps), the dots between them faint like the boards' unlit dots
        Grid {
            id: nine
            anchors.centerIn: parent
            readonly property real pitch: Math.max(3, Math.min(button.width, button.height) * 0.72 / 8)
            readonly property bool hot: button.containsMouse || (root.dash && root.dash.visible)
            columns: 8; spacing: 0
            scale: button.pressed ? 0.92 : button.containsMouse ? 1.05 : 1
            Behavior on scale { NumberAnimation { duration: 110 } }
            Repeater {
                model: 64
                Item {
                    required property int index
                    readonly property int cx: index % 8
                    readonly property int cy: Math.floor(index / 8)
                    readonly property bool lit: cx % 3 !== 2 && cy % 3 !== 2
                    readonly property bool centre: cx >= 3 && cx <= 4 && cy >= 3 && cy <= 4
                    width: nine.pitch; height: nine.pitch
                    Rectangle {
                        anchors.centerIn: parent
                        width: nine.pitch * 0.78; height: width; radius: width / 2
                        color: parent.centre && nine.hot ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                        opacity: parent.lit ? 1 : 0.14
                    }
                }
            }
        }
    }

    PlugWatch { others: ["local.dotbatterypercent", "local.dotcenter"] }
    Component { id: spotComponent; Spot { owner: root; onDone: toggle() } }
    Component { id: dashComponent; Dash { rootModel: apps; runnerModel: runner; systemModel: power; owner: root; onDone: toggle() } }

    Kicker.RootModel {
        id: apps
        autoPopulate: false
        appNameFormat: 0
        flat: true; sorted: true; showSeparators: false; showTopLevelItems: false
        showAllApps: true; showAllAppsCategorized: false
        showRecentApps: false; showRecentDocs: false; showPowerSession: false
        appletInterface: root
        onRefreshed: root.refreshed()
        Component.onCompleted: {
            // Not every Plasma 6 version has these
            for (const k of ["showRecentFolders", "showRootSeparator"]) if (k in apps) apps[k] = false
            if (favoritesModel) favoritesModel.initForClient("org.kde.plasma.kicker.favorites.instance-" + Plasmoid.id)
        }
    }
    Kicker.RunnerModel {
        id: runner
        appletInterface: root
        favoritesModel: apps.favoritesModel
        mergeResults: true
        runners: ["krunner_services", "krunner_systemsettings", "krunner_sessions", "krunner_powerdevil", "calculator", "unitconverter"]
    }
    Kicker.SystemModel { id: power }
    Kicker.ProcessRunner { id: proc }
    Plasmoid.contextualActions: [PlasmaCore.Action { text: "Edit Applications…"; icon.name: "kmenuedit"; onTriggered: proc.runMenuEditor() }]
}
