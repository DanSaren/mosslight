import Quickshell
import QtQuick
import qs.core
import qs.kit

// Settings. Pages and their rows are data (pages.json, and "settings" in each module.json); a page may also
// name a "view": views/<name>.qml, shown above its rows, or below them if the page says "rowsFirst". Whatever can grow
// without end is chosen in a gallery (kit/Gallery.qml) that a view opens with "w.pane = its component".
//   rows: b = switch, n = slider [min, max, step, unit], c = choices, x = text; t = label, h = hint, g = starts a group
//   of this name, "if" = hide unless that is on
FloatingWindow {
    id: w
    property var ctx
    title: "Settings"; implicitWidth: 1100; implicitHeight: 760; minimumSize: Qt.size(560, 420); color: Theme.bg
    onVisibleChanged: if (!visible) App.closed(ctx)
    readonly property var s: Config.s
    property string page: Pages.pages[ctx.arg] ? ctx.arg : "World"
    readonly property var info: Pages.pages[page] || ({})
    function receive(p) { if (Pages.pages[p]) { find.text = ""; page = p } }
    readonly property string q: find.text.trim()
    readonly property var hits: Pages.search(q)
    property Component pane: null          // a gallery that is open instead of the page
    readonly property real wide: body.width
    readonly property bool slim: width < 900; property bool drawer: false   // little room: the chapters fold to their icons
    property string ask: ""
    onPageChanged: { fl.contentY = 0; ask = ""; pane = null; drawer = false; if (Theme.ms) turn.restart() }
    onQChanged: pane = null
    ParallelAnimation { id: turn; NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: Theme.ms * 1.2 } NumberAnimation { target: rise; property: "y"; from: 14; to: 0; duration: Theme.ms * 1.4; easing.type: Easing.OutCubic } }
    Shortcut { sequences: ["Ctrl+F", "/"]; enabled: !w.pane; onActivated: { w.drawer = w.slim; find.input.forceActiveFocus(); find.input.selectAll() } }
    Shortcut { sequences: ["Ctrl+W"]; onActivated: w.visible = false }
    // rows in groups: a new one begins where a row has a "g"
    function groups(rows) { var out = []; (rows || []).forEach(r => { if (!out.length || (r.g && r.g !== out[out.length - 1].name)) out.push({ name: r.g || "", rows: [] }); out[out.length - 1].rows.push(r) }); return out }

    Item { id: field; anchors { fill: parent; leftMargin: w.slim ? 64 : side.width }
        Scroll { target: fl }
        Flickable { id: fl; visible: !w.pane; anchors { fill: parent; rightMargin: 16 } clip: true; contentHeight: body.height + 64; boundsBehavior: Flickable.StopAtBounds
            Column { id: body; width: Math.min(860, fl.width - (w.slim ? 36 : 64)); x: Math.max(w.slim ? 20 : 34, (fl.width - width) / 2); y: 26; spacing: 18; transform: Translate { id: rise }
                // ---- one page
                Item { visible: !w.q; width: parent.width; height: 58
                    Icon { size: 46; y: 4; name: w.info.icon || "gear" } Title { x: 64; y: 0; px: 4; text: w.page } Label { x: 65; y: 37; width: parent.width - 65; elide: Text.ElideRight; faint: true; text: w.info.hint || "" }
                    Btn { readonly property bool any: Pages.keys(w.page).some(k => { w.s[k]; return !Config.isDefault(k) }); visible: any; flat: w.ask !== "page"; anchors.right: parent.right; y: 4; text: w.ask === "page" ? "Really reset?" : "Reset page"; danger: w.ask === "page"; onClicked: if (w.ask === "page") { Config.reset(Pages.keys(w.page)); w.ask = "" } else w.ask = "page" } }
                Loader { active: !w.q && !!w.info.rowsFirst; visible: active; width: parent.width; sourceComponent: rows }
                Loader { id: view; readonly property string file: w.q || !w.info.view ? "" : "views/" + w.info.view + ".qml"; visible: file !== ""; width: parent.width; onFileChanged: { w.pane = null; if (file) setSource(file, { w: w }); else source = "" } Component.onCompleted: fileChanged() }
                Loader { active: !w.q && !w.info.rowsFirst; visible: active && !!(w.info.rows || []).length; width: parent.width; sourceComponent: rows }
                Loader { readonly property Component more: view.item && view.item.after ? view.item.after : null; active: !!more; visible: active; width: parent.width; sourceComponent: more }
                Btn { visible: !w.q && w.page === "About"; text: w.ask === "all" ? "Confirm: reset every setting" : "Reset every setting"; danger: w.ask === "all"; onClicked: if (w.ask === "all") { Config.reset(); w.ask = "" } else w.ask = "all" }
                // ---- what the search found: settings can be changed right here
                Title { visible: !!w.q; px: 4; text: w.hits.length ? "Found " + w.hits.length : "Nothing found" }
                Label { visible: !!w.q && !w.hits.length; width: parent.width; wrapMode: Text.Wrap; text: "Try another word, such as \"animation\", \"wifi\" or \"text size\"."; faint: true }
                Column { width: parent.width; spacing: 10; visible: !!w.q; Repeater { model: w.hits.slice(0, 30); Plate { id: hr; required property var modelData; width: parent.width; pad: 14; spacing: 6
                    Loader { active: !!hr.modelData.row; visible: active; width: parent.width; sourceComponent: Row2 { bare: true; modelData: hr.modelData.row } }
                    Item { width: parent.width; height: 34; Icon { anchors.verticalCenter: parent.verticalCenter; size: 24; name: hr.modelData.icon } Label { x: 36; width: parent.width - 130; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; strong: !hr.modelData.row; faint: !!hr.modelData.row; text: hr.modelData.row ? "In " + hr.modelData.page : hr.modelData.title + "   ·   " + hr.modelData.hint } Btn { anchors { right: parent.right; verticalCenter: parent.verticalCenter } flat: true; text: "Go there  ›"; onClicked: { var p = hr.modelData.page; find.text = ""; w.page = p } } } } } } } }
        Component { id: rows; Column { spacing: 18; Repeater { model: w.groups(w.info.rows); Column { id: gp; required property var modelData; width: parent.width; spacing: 6; visible: modelData.rows.some(r => !r.if || !!w.s[r.if])
            Heading { visible: gp.modelData.name !== ""; width: parent.width; text: gp.modelData.name }
            Plate { width: parent.width; pad: 0; spacing: 0; Repeater { model: gp.modelData.rows; Row2 { required property int index; first: index === 0 } } } } } } }
        Loader { id: gal; active: !!w.pane; visible: active; anchors { fill: parent; margins: w.slim ? 18 : 28; bottomMargin: 8; rightMargin: 16 } sourceComponent: w.pane; onLoaded: { item.backTo = w.page; item.forceActiveFocus() } Connections { target: gal.item; function onBack() { w.pane = null } } } }

    MouseArea { visible: w.slim && w.drawer; anchors.fill: parent; onClicked: w.drawer = false; Rectangle { anchors.fill: parent; color: "#90000000" } }
    Rectangle { id: side; readonly property bool thin: w.slim && !w.drawer; width: thin ? 64 : 248; height: parent.height; color: Theme.panel; clip: true; Behavior on width { enabled: w.slim; NumberAnimation { duration: Theme.ms; easing.type: Easing.OutCubic } }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Qt.alpha(Theme.edge, .4) }
        Btn { visible: side.thin; x: 11; y: 16; width: 42; height: 38; flat: true; icon: "lens"; iconSize: 24; tip: "Search settings"; onClicked: { w.drawer = true; find.input.forceActiveFocus() } }
        Field { id: find; visible: !side.thin; x: 14; y: 16; width: 220; height: 38; icon: "lens"; hint: "Search settings"; focus: true; Keys.onEscapePressed: { text = ""; w.drawer = false } onAccepted: if (w.hits.length) { var p = w.hits[0].page; text = ""; w.page = p } }
        Scroll { target: nf; visible: !side.thin && size > 0 && size < .999 }
        Flickable { id: nf; x: 10; y: 66; width: side.thin ? 44 : 222; height: parent.height - y - 8; clip: true; contentHeight: nav.height; boundsBehavior: Flickable.StopAtBounds
            Column { id: nav; width: parent.width; spacing: 2
                Repeater { model: Pages.categories
                    Column { id: cat; required property var modelData; required property int index; width: nav.width; spacing: 2
                        Item { width: 1; height: side.thin ? (cat.index ? 17 : 0) : (cat.index ? 42 : 28) ; Rectangle { visible: side.thin && cat.index > 0; x: 8; y: 8; width: 28; height: 1; color: Qt.alpha(Theme.edge, .5) } Text { visible: !side.thin; anchors.bottom: parent.bottom; text: cat.modelData.name; color: Theme.accent; bottomPadding: 5; leftPadding: 9; font { family: Theme.titleFont; pixelSize: Theme.fs - 2; weight: Font.Bold } } }
                        Repeater { model: cat.modelData.pages
                            Item { id: nb; required property string modelData; readonly property bool here: w.page === modelData && !w.q; readonly property bool match: !w.q || w.hits.some(h => h.page === modelData); width: nav.width; height: 36; opacity: match ? 1 : .35
                                Rectangle { anchors.fill: parent; radius: Theme.r * .6; color: Qt.alpha(Theme.spell, nb.here ? .22 : na.containsMouse ? .1 : 0); Behavior on color { ColorAnimation { duration: Theme.ms * .6 } } Rectangle { visible: nb.here; width: 3; height: parent.height; color: Theme.spell } }
                                Icon { x: 10; size: 24; anchors.verticalCenter: parent.verticalCenter; name: Pages.pages[nb.modelData].icon } Label { visible: !side.thin; x: 46; width: parent.width - 50; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: Pages.pages[nb.modelData].short || nb.modelData; strong: nb.here; faint: !nb.here && !na.containsMouse }
                                MouseArea { id: na; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { find.text = ""; w.pane = null; w.drawer = false; w.page = nb.modelData } } HoverTip { over: side.thin && na.containsMouse; text: nb.modelData } } } } } } } }
}
