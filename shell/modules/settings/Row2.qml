import QtQuick
import qs.core
import qs.kit
// One setting: words on the left, its control at the right end, and a way back to the default in between.
Item { id: r; required property var modelData; property bool first: true; property bool bare: false
    readonly property var m: modelData; readonly property var s: Config.s; readonly property var v: s[m.k]
    readonly property int edge: bare ? 0 : 18
    // a wide control goes below the words when the window is narrow
    readonly property bool stacked: !!m.c && m.c.reduce((n, o) => n + o[1].length * Theme.fs * .5 + 30, 6) + 200 > width - 2 * edge
    visible: !m.if || !!s[m.if]; width: parent ? parent.width : 500; height: stacked ? words.implicitHeight + ld.implicitHeight + 34 : m.h ? 62 : 50
    Rectangle { visible: !r.first; x: 18; width: parent.width - 36; height: 1; color: Qt.alpha(Theme.edge, .2) }
    Rectangle { visible: !!r.m.b && ra.containsMouse && !r.bare; anchors { fill: parent; margins: 3 } radius: Theme.r * .7; color: Qt.alpha(Theme.spell, .08) }
    MouseArea { id: ra; anchors.fill: parent; enabled: !!r.m.b; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.s[r.m.k] = !r.v }
    Column { id: words; x: r.edge; y: r.stacked ? 12 : (r.height - height) / 2; width: r.stacked ? parent.width - 2 * r.edge - 30 : Math.max(120, back.x - x - 12); spacing: 1; Label { width: parent.width; wrapMode: Text.Wrap; text: r.m.t } Hint { visible: !!r.m.h; text: r.m.h || ""; width: parent.width } }
    Loader { id: ld; x: r.stacked ? r.edge : parent.width - width - r.edge; y: r.stacked ? words.y + words.height + 9 : (r.height - height) / 2; sourceComponent: r.m.b ? sw : r.m.n ? num : r.m.c ? cho : txt }
    Label { id: back; visible: r.v !== undefined && !Config.isDefault(r.m.k); x: (r.stacked ? r.width - r.edge : ld.x) - 30; y: r.stacked ? 12 : (r.height - height) / 2; text: "↺"; add: 3; faint: !ua.containsMouse; MouseArea { id: ua; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Config.reset([r.m.k]) } HoverTip { over: ua.containsMouse; text: "Back to the default" } }
    Component { id: sw; Switch { on: r.v === true; hot: ra.containsMouse || activeFocus; activeFocusOnTab: true; Keys.onSpacePressed: r.s[r.m.k] = !r.v } }
    Component { id: num; Row { spacing: 12
        Slide { width: Math.max(110, Math.min(230, r.width - 420)); from: r.m.n[0]; to: r.m.n[1]; value: r.v; onMoved: q => { var z = Math.round(q / r.m.n[2]) * r.m.n[2]; r.s[r.m.k] = r.m.n[2] < 1 ? Math.round(z * 100) / 100 : Math.round(z) } }
        Label { width: 66; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; faint: true; text: (r.m.n[2] < 1 ? r.v.toFixed(r.m.n[2] < 0.1 ? 2 : 1) : r.v) + r.m.n[3] } } }
    Component { id: cho; Choice { options: r.m.c; value: r.v; most: r.width - 2 * r.edge; onChosen: q => r.s[r.m.k] = q } }
    Component { id: txt; Field { id: tf; width: Math.max(150, Math.min(280, r.width - 260)); input.maximumLength: 200; text: r.v; input.onTextEdited: late.restart(); Timer { id: late; interval: 700; onTriggered: r.s[r.m.k] = tf.text }
        Connections { target: r; function onVChanged() { if (!tf.input.activeFocus) tf.text = r.v } } } }
}
