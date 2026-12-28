import Quickshell.Services.Pipewire
import QtQuick
import qs.core
// Sound that goes on in the background. The volume is set on the stream itself, so changing it never restarts anything.
Item { id: tr; property bool want; property string file; property string name; property int level; property int gap: 50; property int turn: 0
    readonly property var node: Pipewire.nodes.values.find(n => n.name === name) || null
    readonly property var au: node ? node.audio : null
    PwObjectTracker { objects: tr.node ? [tr.node] : [] }
    function set() { if (au && node.ready) au.volume = level / 100 }
    onAuChanged: set()
    onLevelChanged: set()
    Connections { target: tr.node; function onReadyChanged() { tr.set() } }
    Helper { want: tr.go && tr.file !== ""; gap: tr.gap; cmd: ["pw-play", "--latency", "170ms", "--volume", String(tr.start / 100), "-P", "{ node.name = \"" + tr.name + "\", media.role = \"Music\" }", tr.file]; onExited: tr.turn++ }
    // begins at the right volume straight away
    property bool go: false; property int start: 0; function begin() { start = level; go = want } Component.onCompleted: begin(); onWantChanged: begin(); onTurnChanged: start = level }
