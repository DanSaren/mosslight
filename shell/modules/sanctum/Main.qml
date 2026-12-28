import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.core
import qs.kit

FocusScope { id: s; focus: true; implicitWidth: 440; implicitHeight: 860
    Component.onCompleted: Alerts.unread = 0
    readonly property var out: Pipewire.defaultAudioSink; readonly property var mic: Pipewire.defaultAudioSource
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.audio && n.isSink)
    PwObjectTracker { objects: [s.out, s.mic].concat(s.streams).filter(n => n) }
    function ago(t) { var m = Math.floor((new Date() - t) / 60000); return m < 1 ? "now" : m < 60 ? m + " min" : Qt.formatTime(t, "HH:mm") }
    component Toggle: Item { id: tg; property string icon; property string text; property bool on; property string page: ""; signal clicked; width: 94; height: 86
        Slot { size: 54; anchors.horizontalCenter: parent.horizontalCenter; name: tg.icon; glow: tg.on; opacity: tg.on || th.containsMouse ? 1 : .62; pressed: th.pressed }
        Label { y: 60; width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: tg.text; add: -2; faint: !tg.on }
        MouseArea { id: th; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => { if (m.button === Qt.RightButton && tg.page) App.settings(tg.page); else tg.clicked() } } }
    component Level: Item { id: lv; property var node; property string icon; property string name; width: 392; height: 34; readonly property var au: node ? node.audio : null; visible: !!au
        Icon { size: 26; anchors.verticalCenter: parent.verticalCenter; name: lv.icon; faded: lv.au && lv.au.muted; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: lv.au.muted = !lv.au.muted } }
        Label { x: 36; width: 128; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: lv.name; add: -1 }
        Slide { x: 170; width: 170; anchors.verticalCenter: parent.verticalCenter; value: lv.au ? lv.au.volume : 0; onMoved: v => lv.au.volume = v }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: lv.au ? Math.round(lv.au.volume * 100) + "%" : ""; faint: true; add: -2 } }
    Frame { anchors.fill: parent
        Title { x: 24; y: 20; text: "Sanctum" } Btn { anchors { right: parent.right; rightMargin: 22 } y: 14; flat: true; icon: "gear"; tip: "All settings"; onClicked: App.settings() }
        Grid { id: gr; x: 32; y: 60; columns: 4; rowSpacing: 4
            Toggle { icon: "moon"; text: "Quiet"; on: Config.s.dnd; page: "Notifications"; onClicked: Config.s.dnd = !Config.s.dnd }
            Toggle { icon: "leaf"; text: "Ambience"; on: Config.s.ambience; page: "Sound"; onClicked: Config.s.ambience = !Config.s.ambience }
            Toggle { icon: "note"; text: "Music"; on: Config.s.melody; page: "Sound"; onClicked: Config.s.melody = !Config.s.melody }
            Toggle { icon: "net"; text: "Network"; on: true; page: "Network"; onClicked: App.settings("Network") }
            Toggle { icon: "crystal"; text: "Scenery"; on: Config.s.animate; page: "Performance"; onClicked: Config.s.animate = !Config.s.animate }
            Toggle { icon: "clock"; text: "Journey"; on: Config.s.journey; page: "World"; onClicked: Config.s.journey = !Config.s.journey }
            Toggle { icon: "candle"; text: App.vigil ? "Awake" : "Keep awake"; on: App.vigil !== 0; page: "Lock and power"; onClicked: App.vigil = App.vigil ? 0 : -1 }
            Toggle { icon: "sun"; text: "Candlelight"; on: Config.s.candle !== "off"; page: "Candlelight"; onClicked: Config.s.candle = Config.s.candle === "off" ? "on" : "off" }
            Toggle { icon: "hourglass"; text: Hours.next ? Hours.text(Hours.left(Hours.next)) : "Hourglass"; on: !!Hours.next; onClicked: App.launch("hours") }
            Toggle { icon: "brush"; text: "Workshop"; on: false; onClicked: App.launch("atelier") }
            Toggle { icon: "palette"; text: Theme.skin.name; on: true; page: "Style"; onClicked: App.nextStyle() }
            Toggle { icon: Theme.magic === "off" ? "book" : Theme.school.icon; text: Theme.magic === "off" ? "No magic" : Theme.school.name; on: Theme.magic !== "off"; page: "Magic"; onClicked: { var l = Theme.schools.map(m => m.id).concat("off"); Config.s.windowMagic = l[(l.indexOf(Theme.magic) + 1) % l.length] } } }
        Column { id: mix; x: 24; y: gr.y + gr.height + 8; spacing: 0
            Rule { width: 392 }
            Level { node: s.out; icon: "horn"; name: "Speakers" } Level { node: s.mic; icon: "mic"; name: "Microphone" }
            Repeater { model: s.streams.slice(0, 4); Level { required property var modelData; node: modelData; icon: "note"; name: modelData.properties["application.name"] || modelData.description || modelData.name } }
            Rule { width: 392 } }
        Label { id: mt; x: 24; y: mix.y + mix.height + 4; text: "Messages"; strong: true } Btn { anchors { right: parent.right; rightMargin: 22 } y: mt.y - 5; flat: true; visible: Alerts.log.length > 0; text: "Clear"; onClicked: Alerts.clear() }
        ListView { id: ls; x: 24; y: mt.y + 32; width: 384; height: parent.height - y - 24; clip: true; spacing: 5; boundsBehavior: Flickable.StopAtBounds; model: Alerts.log
            remove: Transition { NumberAnimation { property: "x"; to: 420; duration: Theme.ms } } displaced: Transition { NumberAnimation { property: "y"; duration: Theme.ms } }
            delegate: Item { id: ms; required property var modelData; width: ls.width; height: mc.height + 18
                Rectangle { anchors.fill: parent; radius: Theme.r; color: Qt.alpha(Theme.bg, .55); Rectangle { width: 3; height: parent.height; color: ms.modelData.urgent ? Theme.danger : Qt.alpha(Theme.spell, .7) } }
                Icon { x: 12; y: 10; size: 26; name: "bell"; img: ms.modelData.icon && ms.modelData.icon[0] !== "/" ? ms.modelData.icon : "" }
                Column { id: mc; x: 48; y: 9; width: parent.width - 116; Label { width: parent.width; text: ms.modelData.title; elide: Text.ElideRight; strong: true; add: -1 } Label { width: parent.width; visible: text !== ""; text: ms.modelData.body; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; add: -2 } }
                Label { anchors { right: parent.right; rightMargin: 34 } y: 9; text: s.ago(ms.modelData.time); faint: true; add: -3 } Btn { flat: true; width: 26; height: 26; anchors { right: parent.right; rightMargin: 4 } y: 5; text: "✕"; onClicked: Alerts.drop(ms.modelData.key) } } }
        Scroll { target: ls }
        Label { anchors.centerIn: ls; visible: !Alerts.log.length; text: "All quiet"; faint: true } } }
