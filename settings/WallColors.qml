import QtQuick
import org.kde.kirigami as Kirigami
// Prints a picture's main colours, as "FDC #rrggbb/share …", using KDE's own picker (the one Plasma uses for
// "accent colour from wallpaper"). Run by framework-dots-wallaccent: qml6 WallColors.qml -- file:///path
Item {
    width: 480; height: 320
    Image {
        id: img; width: 480; height: 320; sourceSize.width: 480; asynchronous: false
        source: Qt.application.arguments[Qt.application.arguments.length - 1]
        onStatusChanged: if (status === Image.Ready) ic.update(); else if (status === Image.Error) { console.log("FDC"); Qt.quit() }
    }
    Kirigami.ImageColors {
        id: ic; source: img
        onPaletteChanged: {
            if (!palette.length) return
            var out = []; for (var i = 0; i < palette.length && i < 8; i++) out.push(palette[i].color + "/" + palette[i].ratio.toFixed(3))
            console.log("FDC " + out.join(" ")); Qt.quit()
        }
    }
    Component.onCompleted: if (img.status === Image.Ready) ic.update()
    Timer { interval: 8000; running: true; onTriggered: { console.log("FDC"); Qt.quit() } }
}
