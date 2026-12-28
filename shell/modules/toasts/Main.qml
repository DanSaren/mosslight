import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.core
import qs.kit

PanelWindow { id: w
    anchors { top: true; right: true } margins { top: 6; right: 6 }
    implicitWidth: 396; implicitHeight: Math.max(1, col.height + 36); visible: Alerts.live.values.length > 0 && !App.locked
    color: "transparent"; exclusionMode: ExclusionMode.Normal; exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-toasts"
    Column { id: col; x: 16; y: 12; width: 364; spacing: 12
        move: Transition { NumberAnimation { property: "y"; duration: Theme.ms * 1.3; easing.type: Easing.OutCubic } }
        Repeater { model: Alerts.live
            Item { id: t; required property var modelData; readonly property bool urgent: modelData.urgency === 2; width: 364; height: tc.height + 30; property real life: 1; property real slide: Theme.ms ? 380 : 0
                Component.onCompleted: slide = 0; Behavior on slide { NumberAnimation { duration: Theme.ms * 2; easing.type: Easing.OutBack; easing.overshoot: .8 } }
                Frame { id: tf; x: t.slide; width: parent.width; height: parent.height; line: t.urgent ? Theme.danger : Theme.edge
                    readonly property int span: t.modelData.expireTimeout > 0 ? Math.max(2000, t.modelData.expireTimeout) : Config.s.notifySeconds * 1000
                    // the clock stops while the pointer is over it
                    NumberAnimation { target: t; property: "life"; from: 1; to: 0; duration: tf.span; running: !t.urgent; paused: running && th.hovered; onFinished: t.modelData.expire() }
                    HoverHandler { id: th }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor; onClicked: m => { var d = t.modelData.actions.find(a => a.identifier === "default"); if (d && m.button === Qt.LeftButton) d.invoke(); t.modelData.dismiss() } }
                    Icon { visible: !pic.visible; x: 16; y: 16; name: t.urgent ? "fireball" : "bell"; img: t.modelData.appIcon && t.modelData.appIcon[0] !== "/" ? t.modelData.appIcon : ""; size: 34 }
                    Image { id: pic; x: 14; y: 14; width: 38; height: 38; visible: status === Image.Ready; source: t.modelData.image || ""; sourceSize: Qt.size(76, 76); fillMode: Image.PreserveAspectCrop }
                    Column { id: tc; x: 62; y: 14; width: 284; spacing: 3
                        Label { width: parent.width; text: t.modelData.summary; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: Theme.accent; strong: true }
                        Label { width: parent.width; visible: text !== ""; text: t.modelData.body; wrapMode: Text.Wrap; maximumLineCount: 5; elide: Text.ElideRight; add: -1 }
                        Row { spacing: 6; Repeater { model: t.modelData.actions; Btn { required property var modelData; visible: modelData.text !== "" && modelData.identifier !== "default"; text: modelData.text; height: 30; onClicked: modelData.invoke() } } } }
                    Rectangle { visible: !t.urgent; x: 12; y: parent.height - 8; height: 2; width: Math.round((parent.width - 24) * t.life); color: Theme.spell; opacity: .8 } } } } }
}
