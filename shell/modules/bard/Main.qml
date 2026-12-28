import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import qs.core
import qs.kit
// Whatever is playing, with a bard to conduct it. Without a player it is Mosslight's own music.
Item { id: b; implicitWidth: 350; implicitHeight: 118
    readonly property var p: Mpris.players.values.find(x => x.isPlaying) || Mpris.players.values[0] || null
    readonly property bool on: p ? p.isPlaying : Config.s.melody
    Surface { role: "tip"; anchors.fill: parent; shadow: true }
    Item { x: 14; y: 14; width: 90; height: 90; Slot { size: 90; name: "note"; glow: b.on } Image { visible: status === Image.Ready; anchors { fill: parent; margins: 6 } source: b.p && b.p.trackArtUrl ? b.p.trackArtUrl : ""; sourceSize: Qt.size(160, 160); fillMode: Image.PreserveAspectCrop; asynchronous: true } }
    Label { x: 118; y: 14; width: parent.width - 132; elide: Text.ElideRight; strong: true; text: b.p ? b.p.trackTitle || b.p.identity : "The bard" }
    Label { x: 118; y: 36; width: parent.width - 132; elide: Text.ElideRight; faint: true; add: -1; text: b.p ? b.p.trackArtist || "" : Config.s.melody ? "Playing for the road" : "Resting between songs" }
    Row { x: 116; y: 66; spacing: 6; z: 1; Btn { enabled: !!b.p; width: 38; text: "«"; onClicked: b.p.previous() } Btn { width: 84; text: b.on ? "Hush" : "Play on"; on: b.on; onClicked: b.p ? b.p.togglePlaying() : Config.s.melody = !Config.s.melody } Btn { enabled: !!b.p; width: 38; text: "»"; onClicked: b.p.next() } }
    // notes that rise while it plays
    Repeater { model: b.on && Theme.ms && Config.s.animate ? 3 : 0; Text { id: nt; required property int index; property real t: 0; x: 74 + index * 14 + Math.sin(t * 6 + index) * 7; y: 28 - t * 54; opacity: Math.sin(t * 3.14); text: index % 2 ? "♪" : "♫"; color: Theme.spell; style: Text.Outline; styleColor: "#60000000"; font.pixelSize: 19; SequentialAnimation on t { loops: Animation.Infinite; PauseAnimation { duration: nt.index * 900 } NumberAnimation { from: 0; to: 1; duration: 2600 } } } } }
