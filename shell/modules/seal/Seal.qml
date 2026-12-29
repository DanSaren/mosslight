import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit

// The question itself. While it is open it has the keyboard, so that no password ends up in another window.
PanelWindow {
    id: w
    property var flow: null
    property bool wrong: false
    readonly property bool ready: !!flow && flow.isResponseRequired
    readonly property var people: flow ? flow.identities : []
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-seal"; WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function answer() { if (!ready || !word.text) return; var t = word.text; word.text = ""; wrong = false; flow.submit(t) }
    function refuse() { word.text = ""; if (flow) flow.cancelAuthenticationRequest() }
    onReadyChanged: if (ready) word.input.forceActiveFocus()
    Component.onCompleted: { App.overlay = ""; App.closePopup(); word.input.forceActiveFocus(); plate.play() }
    Connections { target: w.flow; ignoreUnknownSignals: true; function onAuthenticationFailed() { w.wrong = true; word.text = ""; if (Theme.ms) shake.restart() } }

    Rectangle { anchors.fill: parent; color: "#0a0806"; opacity: .55 }
    MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: word.input.forceActiveFocus() }

    Unveil {
        id: plate; mid: true; anchors.centerIn: parent; width: 480; height: words.height + 60 + 2 * pad
        SequentialAnimation { id: shake; loops: 2; NumberAnimation { target: plate; property: "anchors.horizontalCenterOffset"; to: 9; duration: 45 } NumberAnimation { target: plate; property: "anchors.horizontalCenterOffset"; to: -7; duration: 70 } NumberAnimation { target: plate; property: "anchors.horizontalCenterOffset"; to: 0; duration: 55 } }
        Surface { role: "panel"; anchors { fill: parent; margins: plate.pad }
            Column {
                id: words; x: 30; y: 30; width: parent.width - 60; spacing: 12
                Row {
                    spacing: 16; width: parent.width
                    Slot { size: 64; name: w.wrong ? "lock" : "shield"; glow: !w.ready }
                    Column {
                        width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        Text { text: "Your password"; color: Theme.accent; font { family: Theme.titleFont; pixelSize: Theme.fs + 8; weight: Font.Bold } }
                        Label { width: parent.width; wrapMode: Text.Wrap; text: w.flow ? w.flow.message : "" }
                    }
                }
                Choice {
                    visible: w.people.length > 1; most: parent.width
                    options: w.people.map(p => [p, p.displayName || p.string || p.name || ""])
                    value: w.flow ? w.flow.selectedIdentity : null; onChosen: p => w.flow.selectedIdentity = p
                }
                Field {
                    id: word; width: parent.width; height: 42; icon: "key"; focus: true
                    hint: w.ready ? (w.flow.responseVisible ? w.flow.inputPrompt : "Speak the password") : "Listening..."
                    input.echoMode: w.flow && w.flow.responseVisible ? TextInput.Normal : TextInput.Password; input.maximumLength: 512
                    input.onTextChanged: if (text) w.wrong = false
                    input.Keys.onEscapePressed: w.refuse()
                    onAccepted: w.answer()
                }
                Label {
                    readonly property string said: w.flow ? w.flow.supplementaryMessage : ""
                    width: parent.width; wrapMode: Text.Wrap; add: -1
                    color: w.wrong || w.flow && w.flow.supplementaryIsError ? Theme.alarm : Theme.dim
                    text: said || (w.wrong ? "That was not it. Try again." : " ")     // a line of its own even when it is empty, so that nothing jumps
                }
                Item {
                    width: parent.width; height: 36
                    // which right is asked for, for those who want to know exactly
                    Label { anchors { left: parent.left; right: acts.left; rightMargin: 12; verticalCenter: parent.verticalCenter } elide: Text.ElideMiddle; faint: true; add: -4; text: w.flow ? w.flow.actionId : "" }
                    Row { id: acts; anchors.right: parent.right; spacing: 8
                        Btn { height: 36; text: "Cancel"; onClicked: w.refuse() }
                        Btn { height: 36; icon: "key"; text: "Allow"; on: enabled; enabled: w.ready && word.text !== ""; onClicked: w.answer() } }
                }
            }
        }
    }
}
