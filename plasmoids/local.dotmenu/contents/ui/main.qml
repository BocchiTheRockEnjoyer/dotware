import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker

// The app menu, in place of KDE's (Kickoff), which stays installed: right-click → Show Alternatives switches between them.
// The apps, favorites and recent apps come from the same part of Plasma as KDE's menus and Dot Search, so the
// favorites are shared with them. Super opens it, because its metadata says it's a launcher menu.
PlasmoidItem {
    id: root
    readonly property var cfg: Plasmoid.configuration
    readonly property alias apps: apps
    readonly property alias runner: runner
    readonly property alias recent: recent
    readonly property alias places: places
    readonly property alias power: power
    signal refreshed()
    Plasmoid.icon: cfg.icon
    toolTipMainText: "Apps"
    toolTipSubText: "Search and open your apps"
    // out of the bar (on the desktop) it's a button too
    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: true

    compactRepresentation: MouseArea {
        id: button
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        Layout.minimumWidth: upright ? 0 : height; Layout.maximumWidth: upright ? -1 : height
        Layout.minimumHeight: upright ? width : 0; Layout.maximumHeight: upright ? width : -1
        hoverEnabled: true; activeFocusOnTab: true
        property bool was: false
        onPressed: was = root.expanded
        onClicked: root.expanded = !was
        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded
        Accessible.role: Accessible.Button; Accessible.name: "Apps"; Accessible.onPressAction: root.expanded = !root.expanded
        Kirigami.Icon { anchors.fill: parent; source: root.cfg.icon; active: button.containsMouse; fallback: "start-here-kde" }
    }
    fullRepresentation: Menu { owner: root; LayoutMirroring.enabled: false; LayoutMirroring.childrenInherit: true }      // the same way round in every language: only some of it would flip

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
            if (favoritesModel) favoritesModel.initForClient("org.kde.plasma.kickoff.favorites.instance-" + Plasmoid.id)
            refresh()
        }
    }
    Kicker.RunnerModel {
        id: runner
        appletInterface: root
        favoritesModel: apps.favoritesModel
        mergeResults: true
    }
    Kicker.RecentUsageModel { id: recent; favoritesModel: apps.favoritesModel; shownItems: Kicker.RecentUsageModel.OnlyApps; ordering: 0 }
    Kicker.ComputerModel { id: places; appletInterface: root; favoritesModel: apps.favoritesModel; systemApplications: ["systemsettings.desktop", "org.kde.kinfocenter.desktop"] }
    Kicker.SystemModel { id: power }
    Kicker.ProcessRunner { id: proc }
    Plasmoid.contextualActions: [PlasmaCore.Action { text: "Edit Applications…"; icon.name: "kmenuedit"; onTriggered: proc.runMenuEditor() }]
}
