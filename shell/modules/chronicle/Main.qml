import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

// The log of everything: gathered by bin/mosslight-chronicle, explained by known.json.
FloatingWindow {
    id: w
    property var ctx
    title: "Chronicle"; implicitWidth: 980; implicitHeight: 700; minimumSize: Qt.size(680, 420); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    property var all: []; property bool busy: true
    property string source: ""; property string level: "problems"; property int open: -1
    readonly property var sources: { var n = {}; all.forEach(e => { if (rank(e)) n[e.source] = (n[e.source] || 0) + 1 }); return Object.keys(n).sort().map(k => [k, n[k]]) }
    readonly property var shown: { var q = find.text.toLowerCase(); return all.filter(e => rank(e) && (!source || e.source === source) && (!q || (e.say + " " + e.text + " " + e.source).toLowerCase().includes(q))) }
    onShownChanged: open = -1
    function rank(e) { return level === "all" || (level === "errors" ? e.level === "error" : e.level !== "info") }
    function count(l) { return all.filter(e => e.level === l && !e.old).length }
    function when(t) { var d = new Date(t * 1000), now = new Date(); return Qt.formatDateTime(d, d.toDateString() === now.toDateString() ? "HH:mm" : "ddd d MMM HH:mm") }
    function plain(e) { return "[" + e.level + "] " + e.source + ", " + when(e.last) + (e.count > 1 ? ", " + e.count + " times" : "") + (e.old ? ", earlier session" : "") + "\n" + (e.say ? e.say + "\n" : "") + e.text.replace(/^UNCLEAN-END /, "") }
    function report() { Quickshell.clipboardText = "Mosslight chronicle, " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm") + "\nStyle " + Theme.skin.id + ", world " + Theme.world + ", magic " + Theme.magic + "\n\n" + shown.map(plain).join("\n\n"); copied.restart() }
    Process { id: read; running: true; command: [App.bin + "mosslight-chronicle", String(Quickshell.processId)]; stdout: StdioCollector { onStreamFinished: { try { w.all = JSON.parse(text) } catch (e) { w.all = [] } w.busy = false } } }
    Timer { id: copied; interval: 1600 }
    readonly property var icons: ({ error: "fireball", warning: "bolt", info: "scroll" })
    readonly property var tints: ({ error: Theme.danger, warning: Theme.accent, info: Theme.accent2 })

    Item { anchors { fill: parent; margins: 22 }
        Slot { size: 56; name: "book"; glow: true } Title { x: 74; y: 4; px: 3; text: "Chronicle" }
        Label { x: 74; y: 34; faint: true; text: w.busy ? "Reading..." : !w.count("error") && !w.count("warning") ? "All is well since you started the computer" : "Since you started the computer: " + w.count("error") + (w.count("error") === 1 ? " error, " : " errors, ") + w.count("warning") + (w.count("warning") === 1 ? " warning" : " warnings") }
        Row { anchors.right: parent.right; y: 8; spacing: 6; Btn { icon: "hourglass"; text: "Read again"; onClicked: { w.busy = true; read.running = true } } Btn { icon: "scroll"; text: copied.running ? "Copied" : "Copy all shown"; tip: "To send to someone who can help"; onClicked: w.report() } Btn { icon: "folder"; tip: "The log files"; onClicked: App.openFiles(App.home + "/.local/state/mosslight") } }
        Rule { y: 62; width: parent.width }
        Flow { id: bar; y: 84; width: parent.width; spacing: 6
            Field { id: find; width: 230; icon: "lens"; hint: "Search the chronicle"; focus: true }
            Repeater { model: [["problems", "Problems"], ["errors", "Errors only"], ["all", "Everything"]]; Btn { required property var modelData; text: modelData[1]; on: w.level === modelData[0]; onClicked: w.level = modelData[0] } }
            Item { width: 10; height: 1 }
            Repeater { model: w.sources; Btn { required property var modelData; flat: true; text: modelData[0] + "  " + modelData[1]; on: w.source === modelData[0]; onClicked: w.source = w.source === modelData[0] ? "" : modelData[0] } } }
        ListView { id: lv; anchors { top: bar.bottom; topMargin: 12; bottom: parent.bottom; left: parent.left; right: parent.right; rightMargin: 16 } clip: true; spacing: 5; boundsBehavior: Flickable.StopAtBounds; model: w.shown
            delegate: Item { id: en; required property var modelData; required property int index; readonly property var e: modelData; readonly property bool wide: w.open === index; width: lv.width; height: box.height + 20; opacity: e.old && !wide && !m.containsMouse ? .62 : 1
                Rectangle { anchors.fill: parent; radius: Theme.r; color: Qt.alpha(Theme.panel, m.containsMouse || en.wide ? 1 : .75); border { width: 1; color: Qt.alpha(en.wide ? w.tints[en.e.level] : Theme.edge, en.wide ? .8 : .3) } Rectangle { width: 4; height: parent.height; color: w.tints[en.e.level] || Theme.dim } }
                MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.open = en.wide ? -1 : en.index }
                Icon { x: 16; y: 10; size: 26; name: w.icons[en.e.level] || "scroll" }
                Column { id: box; x: 54; y: 10; width: parent.width - 70; spacing: 5
                    Item { width: parent.width; height: 26; Label { width: parent.width - 250; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; strong: true; text: en.e.say || en.e.text.replace(/\s+/g, " ") }
                        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } faint: true; add: -2; text: (en.e.count > 1 ? en.e.count + "×   " : "") + en.e.source + "   " + w.when(en.e.last) + (en.e.old ? "  (earlier)" : "") } }
                    Label { visible: en.wide && text !== ""; width: parent.width; wrapMode: Text.Wrap; text: en.e.means }
                    Row { visible: en.wide && en.e.fix !== ""; width: parent.width; spacing: 8; Icon { size: 22; name: "hammer" } Label { width: parent.width - 30; wrapMode: Text.Wrap; color: Theme.accent2; text: en.e.fix } }
                    Rectangle { visible: en.wide; width: parent.width; height: raw.height + 16; radius: Theme.r * .6; color: Qt.darker(Theme.bg, 1.3); border { width: 1; color: Qt.alpha(Theme.edge, .35) }
                        TextEdit { id: raw; x: 10; y: 8; width: parent.width - 20; readOnly: true; selectByMouse: true; wrapMode: TextEdit.WrapAnywhere; textFormat: TextEdit.PlainText; text: en.e.text.replace(/^UNCLEAN-END /, ""); color: Theme.text; selectionColor: Theme.accent; selectedTextColor: Theme.bg; font { family: Theme.mono; pixelSize: Config.s.fontSize } } }
                    Row { visible: en.wide; spacing: 6; Btn { icon: "scroll"; text: "Copy"; onClicked: Quickshell.clipboardText = w.plain(en.e) } Label { visible: en.e.count > 1; anchors.verticalCenter: parent.verticalCenter; faint: true; add: -1; text: "First seen " + w.when(en.e.first) } } } } }
        Scroll { target: lv }
        Column { anchors.centerIn: lv; spacing: 10; visible: !w.busy && !w.shown.length; Icon { anchors.horizontalCenter: parent.horizontalCenter; size: 84; name: "shield"; opacity: .7 } Label { anchors.horizontalCenter: parent.horizontalCenter; faint: true; text: find.text ? "Nothing like that is written here" : "Nothing went wrong" } } }
}
