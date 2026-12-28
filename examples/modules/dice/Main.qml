import QtQuick
import qs.core
import qs.kit

// An example module: everything it needs is in this folder. Its settings show up in Settings by themselves.
Item {
    id: die
    implicitWidth: 110; implicitHeight: 128
    property int face: Config.s.diceSides; property int left_: 0
    function roll() { left_ = 12; App.blip("open") }
    Timer { running: die.left_ > 0; interval: 45 + (12 - die.left_) * 9; repeat: true; onTriggered: { die.face = 1 + Math.floor(Math.random() * Config.s.diceSides); if (--die.left_ === 0 && die.face === Config.s.diceSides) { App.zone("Critical!", "Natural " + die.face); if (Config.s.diceSpeak) App.pip("glint") } } }
    Slot { id: s; y: 34; size: 92; anchors.horizontalCenter: parent.horizontalCenter; name: "crystal"; glow: m.containsMouse || die.left_ > 0; pressed: m.pressed; rotation: die.left_ % 2 ? 5 : 0 }
    Text { anchors.centerIn: s; text: die.face; color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.titleFont; pixelSize: 38; weight: Font.Bold } }
    MouseArea { id: m; anchors.fill: s; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: die.roll() }
}
