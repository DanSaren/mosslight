import QtQuick
import qs.core
import qs.kit

// What is on the desktop now; the rest waits in the gallery.
Column { id: v; property var w; spacing: 6
    readonly property var kinds: Registry.ofKind("widget")
    readonly property var here: kinds.filter(m => w.s.widgets.some(x => x.split("#")[0] === m.id))
    function count(m) { return w.s.widgets.filter(x => x.split("#")[0] === m.id).length }
    function drop(m) { w.s.widgets = w.s.widgets.filter(x => x.split("#")[0] !== m.id) }
    function another(m) { var n = 2; while (w.s.widgets.includes(m.id + "#" + n)) n++; var p = Config.copy(w.s.widgetPlaces), at = m.place || [.8, .3]; p[m.id + "#" + n] = [Math.max(0, at[0] - .06 * n), Math.min(1, at[1] + .04 * n)]; w.s.widgetPlaces = p; w.s.widgets = w.s.widgets.concat([w.s.widgets.includes(m.id) ? m.id + "#" + n : m.id]) }
    Heading { width: parent.width; text: "On the desktop"; Btn { icon: "plus"; text: "Add widgets"; on: true; onClicked: w.pane = all } }
    Plate { width: parent.width; pad: 0; spacing: 0
        Column { visible: !v.here.length; width: parent.width; topPadding: 26; bottomPadding: 26; spacing: 8; Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "puzzle"; size: 48; faded: true } Hint { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Nothing but the view. Add a clock, a garden, a note..." } }
        Repeater { model: v.here; Item { id: r; required property var modelData; required property int index; width: parent.width; height: 66
            Rectangle { visible: r.index > 0; x: 18; width: parent.width - 36; height: 1; color: Qt.alpha(Theme.edge, .2) }
            Slot { x: 16; anchors.verticalCenter: parent.verticalCenter; size: 44; name: r.modelData.icon } Column { x: 76; width: parent.width - x - bt.width - 26; anchors.verticalCenter: parent.verticalCenter; Label { text: r.modelData.name + (v.count(r.modelData) > 1 ? "  × " + v.count(r.modelData) : ""); strong: true } Hint { width: parent.width; elide: Text.ElideRight; wrapMode: Text.NoWrap; text: r.modelData.hint || "" } }
            Row { id: bt; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } spacing: 8; Btn { visible: !!r.modelData.multi; icon: "plus"; text: "Another"; onClicked: v.another(r.modelData) } Btn { text: v.count(r.modelData) > 1 ? "Remove all" : "Remove"; onClicked: v.drop(r.modelData) } } } } }
    Hint { topPadding: 6; width: parent.width; text: "Drag a widget by its top edge to move it, and by its lower corners to change its size. Right-click it for more." }
    Component { id: all; Gallery { title: "Widgets"; cell: 200; tall: 168; onWord: "On"; items: v.kinds; isOn: m => v.count(m) > 0; filters: [["On the desktop", m => v.count(m) > 0], ["Yours", m => m.mine]]; onChosen: m => v.count(m) ? v.drop(m) : v.another(m) } }
}
