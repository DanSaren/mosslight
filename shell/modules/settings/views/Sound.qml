import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.core
import qs.kit

Column { property var w; spacing: 8
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio && !n.isStream) }
    Hint { visible: !Pipewire.ready; text: "The sound service is not running." }
    Repeater { model: [[true, "Speakers"], [false, "Microphone"]]
        Column { id: dv; width: w.wide; required property var modelData; readonly property var cur: modelData[0] ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource; spacing: 6
            Heading { width: parent.width; text: dv.modelData[1] }
            Plate { width: parent.width
            Hint { visible: !dr.count; text: "None found" }
            Flow { width: parent.width; spacing: 6; Repeater { id: dr; model: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink === dv.modelData[0]); Btn { required property var modelData; on: dv.cur === modelData; text: modelData.description || modelData.name; onClicked: dv.modelData[0] ? Pipewire.preferredDefaultAudioSink = modelData : Pipewire.preferredDefaultAudioSource = modelData } } }
            Row { visible: !!dv.cur && !!dv.cur.audio; spacing: 12; Slide { width: 260; to: dv.modelData[0] && w.s.volumeBoost ? 1.5 : 1; value: dv.cur && dv.cur.audio ? dv.cur.audio.volume : 0; onMoved: v => dv.cur.audio.volume = v }
                Label { width: 44; anchors.verticalCenter: parent.verticalCenter; text: dv.cur && dv.cur.audio ? Math.round(dv.cur.audio.volume * 100) + "%" : "" } Btn { text: "Mute"; on: !!dv.cur && !!dv.cur.audio && dv.cur.audio.muted; onClicked: dv.cur.audio.muted = !dv.cur.audio.muted } } } } } }
