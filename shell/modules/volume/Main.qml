import Quickshell.Services.Pipewire
import QtQuick
import qs.core
import qs.kit

Row { id: v; property var bar; spacing: 4; readonly property var au: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null; property bool shown: !!au
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    function nudge(d) { if (au) au.volume = Math.max(0, Math.min(Config.s.volumeBoost ? 1.5 : 1, au.volume + d * Config.s.volumeStep / 100)) }
    Item { width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter
        Icon { anchors.centerIn: parent; size: 26; name: v.au && v.au.muted ? "mute" : "horn" }
        MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; onWheel: w => v.nudge(w.angleDelta.y > 0 ? 1 : -1)
            onClicked: m => { if (m.button === Qt.RightButton) { var q = v.bar.onScreen(this, m.x, 0); App.menu(q.x, q.y, [{ t: v.au.muted ? "Unmute" : "Mute", icon: "mute", f: () => v.au.muted = !v.au.muted }, { t: "Volume", icon: "horn", row: [25, 50, 75, 100].map(p => ({ t: String(p), f: () => v.au.volume = p / 100 })) }, App.line, { t: "Mixer", icon: "note", f: () => App.toggle("sanctum") }, { t: "Sound settings", icon: "gear", f: () => App.settings("Sound") }]) } else v.au.muted = !v.au.muted } }
        HoverTip { over: a.containsMouse; title: "Volume  " + (v.au ? Math.round(v.au.volume * 100) : 0) + "%"; text: v.au && v.au.muted ? "Muted" : "Scroll to change" } }
    Slide { width: 70; anchors.verticalCenter: parent.verticalCenter; to: Config.s.volumeBoost ? 1.5 : 1; value: v.au ? v.au.volume : 0; onMoved: q => v.au.volume = q }
}
