import QtQuick
import QtQuick.Controls as QQC2

// A ScrollView with our scroll bar (Bar.qml) over its right edge: what's in it keeps that free
QQC2.ScrollView {
    id: view
    rightPadding: 0
    QQC2.ScrollBar.vertical: Bar { parent: view; z: 6; x: view.width - width; y: view.topPadding; height: view.availableHeight }
}
