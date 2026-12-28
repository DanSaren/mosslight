import Quickshell
import QtQuick
import qs.core
import qs.kit
// A crystal ball. Ask it something, aloud or in your head, and click.
Item { id: o; implicitWidth: 230; implicitHeight: 262; property string say: ""; property real t: 1
    readonly property var answers: ["It is certain.", "The runes nod.", "Yes, but bring a coat.", "Without a doubt.", "The stars lean towards yes.", "Yes. You knew that.", "Ask again after supper.", "The mist will not part. Try later.", "That depends on the biscuit.", "Better not to tell you now.", "The ball is thinking about something else.", "Not in this chapter.", "My sources say no.", "The raven shook its head.", "No, and thank goodness.", "Very doubtful. Very.", "Only if you go the long way round.", "Someone else already knows.", "Look under the thing you moved yesterday.", "A small yes, growing."]
    function ask() { if (run.running) return; var q = say; while (q === say) q = answers[Math.floor(Math.random() * answers.length)]; next = q; words.opacity = 0; Tales.count("questions"); App.blip("note"); if (Theme.ms) run.restart(); else say = next, words.opacity = 1 }
    property string next
    SequentialAnimation { id: run; NumberAnimation { target: o; property: "t"; from: 0; to: 1; duration: 1700 } ScriptAction { script: { o.say = o.next; words.opacity = 1; sp.go(14) } } }
    Image { anchors.centerIn: ball; width: 330; height: 330; source: "file://" + Quickshell.shellDir + "/scene/sprites/" + Theme.school.glow + ".png"; opacity: run.running ? .5 + .4 * Math.sin(o.t * 12) : .45 }
    Icon { id: ball; anchors.horizontalCenter: parent.horizontalCenter; y: 12; size: 190; name: "orb"; scale: run.running ? 1 + .03 * Math.sin(o.t * 25) : bm.containsMouse ? 1.03 : 1; Behavior on scale { enabled: !run.running; NumberAnimation { duration: Theme.ms } } }
    Item { anchors.fill: ball; clip: true; visible: run.running; Repeater { model: 5; Image { required property int index; width: 70; height: 70; source: "file://" + Quickshell.shellDir + "/scene/sprites/puff.png"; opacity: .5 * Math.sin(o.t * 3.14); x: 60 + Math.cos(o.t * 9 + index * 1.26) * 42; y: 46 + Math.sin(o.t * 9 + index * 1.26) * 34 } } }
    Burst { id: sp; anchors.fill: ball; reach: 90 }
    Text { id: words; anchors.horizontalCenter: parent.horizontalCenter; y: 204; width: 226; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: o.say || "Ask, and click"; color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.font; pixelSize: Theme.fs + 2; weight: Font.DemiBold; italic: true } Behavior on opacity { NumberAnimation { duration: Theme.ms * 2 } } }
    MouseArea { id: bm; anchors { fill: ball; topMargin: 24 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: o.ask() } }
