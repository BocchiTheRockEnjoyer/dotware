import QtQuick

// A model's apps in rows or tiles; `letters` puts each new first letter beside them in big dots (the Index)
Grid {
    id: grid
    required property var menu
    property var source: null
    property bool tile: false
    property bool big: false
    property bool letters: false
    property bool notes: false              // show each one's description
    property int limit: 0                   // only the first few, 0 for all
    property int cell: 104
    readonly property int count: source ? source.count : 0
    readonly property alias items: all
    function letterOf(name) { var c = String(name).normalize("NFD").charAt(0).toUpperCase(); return c && c.toLowerCase() !== c ? c : /[^\x00-\x7f]/.test(c) ? c : "#" }
    Repeater {
        id: all
        model: grid.source
        Item {
            id: slot
            required property var model
            required property int index
            readonly property string letter: grid.letters ? grid.letterOf(model.display) : ""
            // the one before may come later, so this is looked at again when it does
            readonly property bool first: { if (!grid.letters) return false; all.count; var b = index > 0 ? all.itemAt(index - 1) : null; return !b || b.letter !== letter }
            visible: !grid.limit || index < grid.limit
            width: grid.cell; height: app.y + app.height
            Text { visible: slot.first; x: 4; anchors.verticalCenter: app.verticalCenter; text: slot.letter; font.family: "FD Dots"; font.pixelSize: 32; color: grid.menu.accent }
            App { id: app; y: slot.first && slot.index > 0 ? 8 : 0; x: grid.letters ? 40 : 0; width: grid.cell - x; menu: grid.menu; source: grid.source; row: slot.index; entry: slot.model; tile: grid.tile; big: grid.big; note: grid.notes ? String(slot.model.description || "") : "" }
        }
    }
}
