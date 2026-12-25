import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM
import org.kde.plasma.components as PC

// Who's logged in, and the power buttons
Item {
    id: foot
    required property var menu
    height: 36
    KCoreAddons.KUser { id: user }
    MouseArea {
        id: me
        visible: foot.menu.cfg.showUser
        anchors { left: parent.left; right: power.left; rightMargin: 10 } height: parent.height
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button; Accessible.name: name.text; Accessible.onPressAction: me.clicked(null)
        onClicked: { KCM.KCMLauncher.openSystemSettings("kcm_users"); foot.menu.done() }
        Kirigami.ShadowedImage {
            id: face
            width: 32; height: 32; radius: 16; anchors.verticalCenter: parent.verticalCenter; x: 2
            source: user.faceIconUrl; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectCrop
            color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
            border.width: 1; border.color: me.containsMouse ? foot.menu.accent : Qt.alpha(Kirigami.Theme.textColor, 0.25)
            // no picture: a dotted face
            DotIcon { anchors.centerIn: parent; pitch: 1.8; visible: String(user.faceIconUrl) === "" || face.status === Image.Error
                rows: ["....###....", "...#####...", "...#####...", "...#####...", "....###....", "...........", "..#######..", ".#########.", ".#########.", ".#########.", "..........."] }
        }
        PC.Label { id: name; anchors { left: face.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter } text: user.fullName || user.loginName; textFormat: Text.PlainText; font.pixelSize: 13; elide: Text.ElideRight }
        PC.ToolTip.text: user.loginName + "@" + user.host; PC.ToolTip.visible: containsMouse; PC.ToolTip.delay: 600
    }
    Row {
        id: power
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: foot.width < 340 ? 0 : 4
        Repeater {
            model: foot.menu.owner.power
            MouseArea {
                id: act
                required property var model
                required property int index
                visible: ["lock-screen", "logout", "suspend", "reboot", "shutdown"].indexOf(String(model.favoriteId)) >= 0
                width: foot.width < 340 ? 28 : 32; height: 32; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button; Accessible.name: model.display || ""; Accessible.onPressAction: act.clicked(null)
                onClicked: { foot.menu.done(); foot.menu.owner.power.trigger(index, "", null) }
                Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: act.model.decoration; isMask: true; color: act.containsMouse ? foot.menu.accent : Kirigami.Theme.textColor }
                PC.ToolTip.text: model.display || ""; PC.ToolTip.visible: containsMouse; PC.ToolTip.delay: 400
            }
        }
    }
}
