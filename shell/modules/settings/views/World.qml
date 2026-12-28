import QtQuick
import qs.core
import qs.kit

// Where you are now; every other place is in the gallery behind the button.
Column { id: v; property var w; spacing: 18
    readonly property bool own: w.s.wallpaper !== ""
    readonly property string phase: { if (w.s.skyTime !== "auto") return w.s.skyTime; var h = Theme.hourNow; return h < 6 || h >= 20 ? "night" : h < 9 ? "dawn" : h < 16.5 ? "day" : "dusk" }
    function go(id) { w.s.journey = false; w.s.wallpaper = ""; w.s.world = id }
    Hero { width: parent.width; over: v.own ? "Your own picture" : w.s.journey ? "The journey has brought you to" : "You are in"; title: v.own ? w.s.wallpaper.split("/").pop() : Theme.worldNow.name; hint: v.own ? "" : Theme.worldNow.blurb || ""
        picture: Item { WorldPic { visible: !v.own; anchors.fill: parent; world: Theme.worldNow; large: true; phase: v.phase } Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 900; source: v.own ? App.fileUrl(w.s.wallpaper) : "" } }
        onStep: d => { var l = Registry.worlds, i = l.findIndex(x => x.id === Theme.world); v.go(l[(i + d + l.length) % l.length].id) }
        Btn { height: 38; icon: "globe"; text: "All " + Registry.worlds.length + " worlds"; onClicked: w.pane = all } }
    Component { id: all; Gallery { title: "Worlds"; items: Registry.worlds.map(x => Object.assign({ hint: x.blurb }, x)); isOn: x => !v.own && Theme.world === x.id
        filters: [["Yours", x => x.mine], ["Outdoors", x => x.outdoors !== false], ["Sheltered", x => x.outdoors === false], ["Cold", x => x.cold]]
        picture: WorldPic { world: parent ? parent.entry : ({}) }
        onChosen: x => v.go(x.id) } }
    property Component after: Plate { spacing: 10
        Label { text: "A picture of your own"; strong: true } Hint { width: parent.width; text: "Shown in place of a world. The colours stay those of the world you were in." }
        Row { spacing: 8; Field { id: wp; width: Math.max(160, v.width - 250); height: 36; icon: "image"; hint: "/path/to/picture.png"; text: w.s.wallpaper; onAccepted: use.clicked() } Btn { id: use; height: 36; text: "Use it"; enabled: wp.text !== ""; onClicked: w.s.wallpaper = wp.text.replace(/^~/, App.home) } Btn { height: 36; text: "Clear"; visible: w.s.wallpaper !== ""; onClicked: { w.s.wallpaper = ""; wp.text = "" } } } }
}
