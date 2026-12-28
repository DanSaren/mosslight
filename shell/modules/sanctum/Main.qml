import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs.core
import qs.kit

FocusScope { id: s; focus: true; implicitWidth: 448; implicitHeight: Math.min(880, ls.y + Math.max(96, ls.contentHeight) + 26)   // no taller than what there is to say
    Component.onCompleted: Alerts.unread = 0
    readonly property var out: Pipewire.defaultAudioSink; readonly property var mic: Pipewire.defaultAudioSource
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.audio && n.isSink)
    PwObjectTracker { objects: [s.out, s.mic].concat(s.streams).filter(n => n) }
    function ago(t) { var m = Math.floor((new Date() - t) / 60000); return m < 1 ? "now" : m < 60 ? m + " min" : Qt.formatTime(t, "HH:mm") }
    component Toggle: Rectangle { id: tg; property string icon; property string text; property bool on; property string page: ""; signal clicked; width: 91; height: 78; radius: Theme.block ? 0 : Math.max(Theme.r, 6)
        color: on ? Qt.tint(Theme.panel, Qt.alpha(Theme.accent, .26)) : th.containsMouse ? Theme.raised : Qt.alpha(Theme.bg, .42); border { width: 1; color: on ? Theme.accent : Qt.alpha(Theme.edge, th.containsMouse ? .7 : .25) } Behavior on color { ColorAnimation { duration: Theme.ms } }
        Icon { size: 34; anchors.horizontalCenter: parent.horizontalCenter; y: 11; name: tg.icon; opacity: tg.on || th.containsMouse ? 1 : .6; scale: th.pressed ? .9 : 1; Behavior on scale { NumberAnimation { duration: Theme.ms; easing.type: Easing.OutBack } } }
        Label { y: 51; x: 4; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: tg.text; add: -2; faint: !tg.on }
        MouseArea { id: th; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => { if (m.button === Qt.RightButton && tg.page) App.settings(tg.page); else tg.clicked() } } }
    component Way: Rectangle { id: wy; property string icon; property string what; property string now; signal clicked; width: 194; height: 54; radius: Theme.block ? 0 : Math.max(Theme.r, 6); color: wh.containsMouse ? Theme.raised : Qt.alpha(Theme.bg, .42); border { width: 1; color: Qt.alpha(Theme.edge, wh.containsMouse ? .7 : .25) }
        Icon { x: 12; size: 30; anchors.verticalCenter: parent.verticalCenter; name: wy.icon } Column { x: 52; width: parent.width - 74; anchors.verticalCenter: parent.verticalCenter; Label { text: wy.what; faint: true; add: -3 } Label { width: parent.width; elide: Text.ElideRight; text: wy.now; add: -1; strong: true } } Label { anchors { right: parent.right; rightMargin: 11; verticalCenter: parent.verticalCenter } text: "›"; add: 3; faint: !wh.containsMouse }
        MouseArea { id: wh; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wy.clicked() } }
    component Level: Item { id: lv; property var node; property string icon; property string name; width: 396; height: 38; readonly property var au: node ? node.audio : null; visible: !!au
        Icon { size: 26; anchors.verticalCenter: parent.verticalCenter; name: lv.icon; faded: lv.au && lv.au.muted; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: lv.au.muted = !lv.au.muted } }
        Label { x: 36; width: 128; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: lv.name; add: -1 }
        Slide { x: 170; width: 170; anchors.verticalCenter: parent.verticalCenter; value: lv.au ? lv.au.volume : 0; onMoved: v => lv.au.volume = v }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: lv.au ? Math.round(lv.au.volume * 100) + "%" : ""; faint: true; add: -2 } }
    Frame { anchors.fill: parent
        Title { x: 26; y: 22; text: "Sanctum"; px: 3 } Btn { anchors { right: parent.right; rightMargin: 24 } y: 18; flat: true; icon: "gear"; iconSize: 24; tip: "All settings"; onClicked: App.settings() }
        Grid { id: gr; x: 26; y: 66; columns: 4; spacing: 10
            Toggle { icon: "moon"; text: "Quiet"; on: Config.s.dnd; page: "Notifications"; onClicked: Config.s.dnd = !Config.s.dnd }
            Toggle { icon: "leaf"; text: "Ambience"; on: Config.s.ambience; page: "Sound"; onClicked: Config.s.ambience = !Config.s.ambience }
            Toggle { icon: "note"; text: "Music"; on: Config.s.melody; page: "Sound"; onClicked: Config.s.melody = !Config.s.melody }
            Toggle { icon: "crystal"; text: "Scenery"; on: Config.s.animate; page: "Performance"; onClicked: Config.s.animate = !Config.s.animate }
            Toggle { icon: "compass"; text: "Journey"; on: Config.s.journey; page: "World"; onClicked: Config.s.journey = !Config.s.journey }
            Toggle { icon: "candle"; text: App.vigil ? "Awake" : "Keep awake"; on: App.vigil !== 0; page: "Lock and power"; onClicked: App.vigil = App.vigil ? 0 : -1 }
            Toggle { icon: "sun"; text: "Candlelight"; on: Config.s.candle !== "off"; page: "Candlelight"; onClicked: Config.s.candle = Config.s.candle === "off" ? "on" : "off" }
            Toggle { icon: Friends.main.icon; text: "Company"; on: Config.s.companion; page: "Companion"; onClicked: Config.s.companion = !Config.s.companion } }
        Grid { id: ways; x: 26; y: gr.y + gr.height + 14; columns: 2; spacing: 10; columnSpacing: 8
            Way { icon: "globe"; what: "World"; now: Theme.worldNow.name; onClicked: App.settings("World") }
            Way { icon: "palette"; what: "Style"; now: Theme.skin.name; onClicked: App.settings("Style") }
            Way { icon: Theme.magic === "off" ? "staff" : Theme.school.icon; what: "Magic"; now: Theme.magic === "off" ? "None" : Theme.school.name; onClicked: App.settings("Magic") }
            Way { icon: "hourglass"; what: "Hourglass"; now: Hours.next ? Hours.text(Hours.left(Hours.next)) : "Nothing running"; onClicked: App.launch("hours") } }
        Column { id: mix; x: 26; y: ways.y + ways.height + (vis ? 14 : 0); readonly property bool vis: !!s.out || !!s.mic || s.streams.length > 0; spacing: 0
            Level { node: s.out; icon: "horn"; name: "Speakers" } Level { node: s.mic; icon: "mic"; name: "Microphone" }
            Repeater { model: s.streams.slice(0, 4); Level { required property var modelData; node: modelData; icon: "note"; name: modelData.properties["application.name"] || modelData.description || modelData.name } } }
        Heading { id: mt; x: 26; y: mix.y + mix.height + 14; width: 396; text: "Messages"; Btn { flat: true; visible: Alerts.log.length > 0; text: "Clear"; onClicked: Alerts.clear() } }
        ListView { id: ls; x: 26; y: mt.y + 42; width: 386; height: parent.height - y - 24; clip: true; spacing: 5; boundsBehavior: Flickable.StopAtBounds; model: Alerts.log
            remove: Transition { NumberAnimation { property: "x"; to: 420; duration: Theme.ms } } displaced: Transition { NumberAnimation { property: "y"; duration: Theme.ms } }
            delegate: Item { id: ms; required property var modelData; width: ls.width; height: mc.height + 18
                Rectangle { anchors.fill: parent; radius: Theme.r; color: Qt.alpha(Theme.bg, .55); Rectangle { width: 3; height: parent.height; color: ms.modelData.urgent ? Theme.danger : Qt.alpha(Theme.spell, .7) } }
                Icon { x: 12; y: 10; size: 26; name: "bell"; img: ms.modelData.icon && ms.modelData.icon[0] !== "/" ? ms.modelData.icon : "" }
                Column { id: mc; x: 48; y: 9; width: parent.width - 116; Label { width: parent.width; text: ms.modelData.title; elide: Text.ElideRight; strong: true; add: -1 } Label { width: parent.width; visible: text !== ""; text: ms.modelData.body; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; add: -2 } }
                Label { anchors { right: parent.right; rightMargin: 34 } y: 9; text: s.ago(ms.modelData.time); faint: true; add: -3 } Btn { flat: true; width: 26; height: 26; anchors { right: parent.right; rightMargin: 4 } y: 5; text: "✕"; onClicked: Alerts.drop(ms.modelData.key) } } }
        Scroll { target: ls }
        Row { x: 26; width: 396; y: ls.y + 18; visible: !Alerts.log.length; spacing: 12; leftPadding: 128; Icon { name: "bell"; size: 28; faded: true } Label { anchors.verticalCenter: parent.verticalCenter; text: "All is quiet"; faint: true } } } }
