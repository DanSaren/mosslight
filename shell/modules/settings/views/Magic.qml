import Quickshell
import QtQuick
import qs.core
import qs.kit

Column { id: v; property var w; spacing: 18
    readonly property var kinds: [{ id: "style", name: "The style's own", icon: "palette", hint: "Each style knows a school" }].concat(Theme.schools, [{ id: "off", name: "None", icon: "hammer", hint: "Appear and vanish at once" }])
    readonly property var now: kinds.find(m => m.id === w.s.windowMagic) || kinds[0]
    readonly property bool none: Theme.magic === "off"
    Plate { visible: !App.ctl; width: parent.width; color: Qt.tint(Theme.panel, Qt.alpha(Theme.accent, .14)); border.color: Theme.accent
        Row { width: parent.width; spacing: 16; Slot { size: 54; name: "hourglass"; glow: true; anchors.verticalCenter: parent.verticalCenter }
            Column { width: parent.width - 70 - lo.width - 16; anchors.verticalCenter: parent.verticalCenter; Label { strong: true; text: App.magicState === "broken" ? "Window magic is asleep" : "Log out and in once to see these" } Hint { width: parent.width; text: App.magicState === "broken" ? "A system update got in its way. Run ~/mosslight/compositor/build.sh, then log in again." : "They come from Mosslight's own window manager, which only starts at login. Save your work first." } }
            Btn { id: lo; visible: App.magicState !== "broken"; anchors.verticalCenter: parent.verticalCenter; height: 38; icon: "door"; text: "Log out..."; on: true; onClicked: App.overlay = "power" } } }
    component Aura: Item { id: au; property var school: ({}); property int px: 64; readonly property color c: school.color || Theme.edge
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Qt.tint("#14110e", Qt.alpha(au.c, .26)) } GradientStop { position: 1; color: Qt.tint("#0b0908", Qt.alpha(au.c, .07)) } } }
        Image { visible: Theme.scene !== "pixel"; anchors.centerIn: ic; width: au.px * 3.4; height: width; opacity: .4; source: Quickshell.shellDir + "/scene/sprites/runes.png"; sourceSize: Qt.size(260, 260) }
        Image { anchors.centerIn: ic; width: au.px * 2.6; height: width; opacity: .5; source: Quickshell.shellDir + "/scene/sprites/" + (au.school.glow || "warm") + ".png" }
        Icon { id: ic; size: au.px; name: au.school.icon || "staff"; anchors { centerIn: parent; verticalCenterOffset: au.px > 80 ? -34 : 0 } } }
    Hero { width: parent.width; over: "Windows come and go by"; title: v.now.name; hint: v.now.id === "style" ? "Now " + (v.none ? "none" : Theme.school.name) + ": " + (v.none ? "" : Theme.school.hint) : v.now.hint
        picture: Aura { px: 92; school: v.now.id === "style" ? Theme.school : v.now }
        onStep: d => { var i = v.kinds.indexOf(v.now); w.s.windowMagic = v.kinds[(i + d + v.kinds.length) % v.kinds.length].id }
        Btn { height: 38; icon: "eye"; text: "Try it"; tip: "Opens a small window"; onClicked: App.launch("scribe") }
        Btn { height: 38; icon: "staff"; text: "All " + v.kinds.length + " kinds"; onClicked: w.pane = all } }
    Component { id: all; Gallery { title: "Magic"; cell: 190; tall: 170; items: v.kinds; isOn: x => x.id === w.s.windowMagic; picture: Aura { school: parent ? parent.entry : ({}); px: 54 } onChosen: x => w.s.windowMagic = x.id
        Btn { height: 36; icon: "eye"; text: "Try it"; onClicked: App.launch("scribe") } } }
}
