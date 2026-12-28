import Quickshell
import QtQuick
import qs.core
import qs.kit

// A small terminal that shows what is chosen, and under it the prompts and colours to choose from.
Column { id: v; property var w; spacing: 14
    readonly property var face: Registry.prompts.find(x => x.id === w.s.termFace) || Registry.prompts[0] || ({})
    readonly property color paper: w.s.termBgMode === "black" ? "#000000" : w.s.termBgMode === "match" ? Theme.bg : /^#[0-9a-f]{6}$/i.test(w.s.termBg) ? w.s.termBg : "#000000"
    Rectangle { width: parent.width; height: 168; radius: Theme.r; clip: true; color: Qt.alpha(v.paper, .35 + .65 * v.w.s.termOpacity / 100); border { width: 1; color: Theme.edge }
        PromptPic { x: 22; y: 18; face: v.w.s.termPrompt ? v.face : ({ look: ["[hero@home quests]$"] }); before: v.w.s.termTales ? ["{A}✦ {D}Discovered: {A}quests  {S}+3 xp"] : []; after: ["{D}map.txt   lantern/   letters/"]; color: /^#[0-9a-f]{6}$/i.test(v.w.s.termFg) ? v.w.s.termFg : Theme.text }
        Row { anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8; Btn { icon: "runes"; text: "All " + Registry.prompts.length + " prompts"; visible: v.w.s.termPrompt; onClicked: v.w.pane = all } Btn { icon: "tablet"; text: "Open one"; onClicked: App.terminal() } } }
    Component { id: all; Gallery { title: "Prompts"; cell: 330; tall: 178; items: Registry.prompts.map(x => Object.assign({ words: x.id }, x)); isOn: x => x.id === v.face.id
        filters: [["Yours", x => x.mine]]
        picture: Rectangle { readonly property var e: parent ? parent.entry : ({}); color: v.paper; radius: Theme.r; clip: true; PromptPic { x: 14; anchors.verticalCenter: parent.verticalCenter; px: 13; face: parent.e } }
        onChosen: x => v.w.s.termFace = x.id } }
    Plate { width: parent.width; Row { spacing: 6; Label { width: 200; text: "My background"; anchors.verticalCenter: parent.verticalCenter } Repeater { model: ["#101820", "#1a1026", "#0c1c14", "#24140c", "#1c1c1c", "#0a1a2e"]; Rectangle { required property string modelData; width: 30; height: 30; radius: Theme.r; color: modelData; border { width: w.s.termBg === modelData ? 3 : 1; color: w.s.termBg === modelData ? Theme.accent : Theme.edge } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { w.s.termBg = modelData; w.s.termBgMode = "custom" } } } } Field { width: 100; text: w.s.termBg; hint: "#101820"; input.maximumLength: 7; onAccepted: if (/^#[0-9a-f]{6}$/i.test(text)) { w.s.termBg = text.toLowerCase(); w.s.termBgMode = "custom" } } }
    Row { spacing: 6; Label { width: 200; text: "Text colour"; anchors.verticalCenter: parent.verticalCenter } Btn { text: "Match"; on: w.s.termFg === ""; onClicked: w.s.termFg = "" } Repeater { model: ["#f2f2f2", "#e8d7ad", "#9fe8a0", "#ffc46a", "#a8d8ff"]; Rectangle { required property string modelData; width: 30; height: 30; radius: Theme.r; color: modelData; border { width: w.s.termFg === modelData ? 3 : 1; color: w.s.termFg === modelData ? Theme.accent : Theme.edge } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.s.termFg = modelData } } } } }
    property Component after: Plate { spacing: 8
        Label { text: "The spells of the terminal"; strong: true }
        Hint { width: parent.width; text: "Type spells for the book of all of them. A few to begin with: hero, camp, chest, delve, fishing, map, loot, warp, and cast before anything that takes long. Your own go in ~/.config/mosslight/terminal/spells; MODULES.md explains how." } }
}
