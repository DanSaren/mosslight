import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import QtQuick
import qs.core
import qs.kit

PanelWindow { id: v
    readonly property var au: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    property bool warm: false; property bool show: false
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Timer { running: true; interval: 4000; onTriggered: v.warm = true } Timer { id: vh; interval: 1300; onTriggered: v.show = false }
    function pop() { if (warm && !!au && App.overlay !== "sanctum") { show = true; vh.restart() } }
    Connections { target: v.au; function onVolumesChanged() { v.pop() } function onMutedChanged() { v.pop() } }
    anchors.bottom: true; margins.bottom: 110; implicitWidth: 340; implicitHeight: 92; visible: fr.opacity > 0; color: "transparent"; exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.namespace: "mosslight-volume"; mask: Region {}
    Frame { id: fr; anchors { fill: parent; margins: 14 } opacity: v.show ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } }
        Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; size: 34; name: v.au && v.au.muted ? "mute" : "horn" } Slide { x: 64; width: 170; anchors.verticalCenter: parent.verticalCenter; to: Config.s.volumeBoost ? 1.5 : 1; value: v.au ? v.au.volume : 0; fill: v.au && v.au.muted ? Theme.dim : Theme.accent } Label { anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } text: v.au ? Math.round(v.au.volume * 100) + "%" : ""; strong: true } }
}
