import QtQuick
import qs.core
import qs.kit

FocusScope { implicitWidth: 680; implicitHeight: 620
    Component.onDestruction: Config.s.welcomed = true
    component Ask: Label { width: 170; height: 36; verticalAlignment: Text.AlignVCenter }
    Frame { anchors.fill: parent
        Icon { name: "hat"; size: 84; anchors.horizontalCenter: parent.horizontalCenter; y: 26 }
        Title { anchors.horizontalCenter: parent.horizontalCenter; y: 122; px: 3; text: "Welcome to Mosslight" }
        Column { x: 50; y: 176; width: 580; spacing: 14
            Row { Ask { text: "What should I call you?" } Field { width: 300; hint: "Your name"; focus: true; input.focus: true; input.maximumLength: 18; text: Config.s.heroName; input.onTextEdited: Config.s.heroName = text } }
            Row { Ask { text: "Who comes along?" } Row { spacing: 5; Repeater { model: Friends.all; Slot { id: wf; required property var modelData; size: 48; name: modelData.icon; glow: Friends.isHere(modelData.id) || wh.hovered; HoverHandler { id: wh; cursorShape: Qt.PointingHandCursor } TapHandler { onTapped: Config.s.companions = [wf.modelData.id] } HoverTip { over: wh.hovered; title: wf.modelData.species; text: wf.modelData.hint } } } } }
            Row { Ask { text: "Drawn in" } Flow { width: 410; spacing: 6; Repeater { model: Registry.styles; Btn { required property var modelData; text: modelData.name; on: Theme.skin.id === modelData.id; onClicked: Config.s.style = modelData.id } } } }
            Row { Ask { text: "School of magic" } Row { spacing: 6; Repeater { model: Theme.schools.slice(0, 4).map(m => [m.id, m.name, m.icon]); Btn { required property var modelData; icon: modelData[2]; text: modelData[1]; on: Theme.magic === modelData[0]; onClicked: Config.s.windowMagic = modelData[0] } } } }
            Check { width: 560; text: "Ambient sounds"; hint: "Crickets, wind, water or fire, depending on where you are"; on: Config.s.ambience; onToggled: v => Config.s.ambience = v } }
        Btn { anchors.horizontalCenter: parent.horizontalCenter; y: 548; width: 220; height: 42; text: "Light the lantern"; on: true; onClicked: { App.overlay = ""; App.blip("done"); App.pip("hello") } } } }
