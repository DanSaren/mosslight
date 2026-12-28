import QtQuick
import qs.core
// A look at a world: the rendered picture for a large one, its thumbnail for a small one, or its colours.
Item { id: p; property var world: ({}); property bool large: false; property string phase: "day"; readonly property var q: world.palette || Theme.p
    readonly property string src: { var a = large && world.art || {}; return a[phase] || a.day || a.dusk || a.night || world.thumb || "" }
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: p.q.raised } GradientStop { position: 1; color: p.q.bg } } }
    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignVCenter; asynchronous: true; source: p.src ? "file://" + p.src : ""; sourceSize.width: p.large ? 900 : 256 }
}
