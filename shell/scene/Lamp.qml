import QtQuick
import qs.core
// The light of one lamp in the painting, which breathes: slowly for a lantern, a little livelier for a fire. The flame
// itself is painted; only this soft glow is alive, and it is drawn anew no more than six times a second.
Image { id: l
    required property var modelData; required property int index; property Item box; property bool alive
    readonly property bool fire: modelData.kind === 1; readonly property bool cold: modelData.c[2] > modelData.c[0]
    readonly property real base: Theme.phase === "day" && Theme.worldNow.outdoors !== false ? .12 : .34
    property real t: index * 1.7
    source: cold ? "sprites/cool.png" : "sprites/warm.png"
    width: Math.round(Math.max(60, Math.min(420, modelData.s * box.height * 1.6))); height: width; x: Math.round(modelData.x * box.width - width / 2); y: Math.round(modelData.y * box.height - height / 2)
    opacity: Math.round((base + (fire ? .05 * Math.sin(t * 2.3) + .03 * Math.sin(t * 5.1) : .045 * Math.sin(t * .9))) * 60) / 60
    Timer { interval: l.fire ? 160 : 330; repeat: true; running: l.alive && l.visible; onTriggered: l.t += interval / 1000 }
}
