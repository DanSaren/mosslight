import QtQuick
import qs.core
import qs.kit

// A sheet to write on. The words are kept in the journal, one entry per sheet, so that resetting settings never eats them.
Item { id: n
    property string inst: ""; property var host
    readonly property var tints: [["#f3e3bb", "#dcc28a", "#4a3218", "#9c7a43"], ["#f6d5d2", "#e0a7a2", "#4f2224", "#a8605c"], ["#d6e8cf", "#a9c79c", "#24401f", "#63875a"], ["#cfe3f0", "#9cbdd4", "#1c3648", "#557f9c"], ["#e2d6f2", "#b9a4d8", "#35234f", "#7a62a0"], ["#3a3430", "#26211e", "#eadfca", "#8a7a66"]]
    readonly property var me: Journal.d.notes[inst] || ({})
    readonly property var ink: tints[(me.c || 0) % tints.length]
    property bool sure: false
    onInstChanged: { var m = Journal.d.notes[inst]; tx.text = m ? m.t || "" : inst === "parchment" ? Config.s.parchment : ""; late.stop() }   // the first sheet once lived in the settings
    function put(o) { if (!inst) return; var a = Object.assign({}, Journal.d.notes); a[inst] = Object.assign({ t: tx.text, c: 0 }, a[inst] || {}, o); Journal.d.notes = a }
    function save() { late.stop(); if (inst && (me.t || "") !== tx.text) put({ t: tx.text }) }
    // torn off: the words go to the drafts, in case that was a mistake
    function gone() { if (tx.text.trim() && !sure) { sure = true; calm.restart(); return } late.stop(); if (tx.text.trim()) { App.run([App.bin + "mosslight-fs", "draft", "note.txt", tx.text.slice(0, 100000)]); App.notify("The note is gone", "Its words are kept in ~/.local/share/mosslight/drafts") } var a = Object.assign({}, Journal.d.notes); delete a[inst]; tx.text = ""; Journal.d.notes = a; if (inst === "parchment") Config.s.parchment = ""; if (host) host.away() }
    Timer { id: calm; interval: 3000; onTriggered: n.sure = false }
    Component.onDestruction: if (late.running) save()
    HoverHandler { id: hov }

    Rectangle { anchors { fill: parent; topMargin: 7; leftMargin: 3; rightMargin: -3; bottomMargin: -4 } color: "#000000"; opacity: .22; radius: 3 }
    Rectangle { anchors { fill: parent; topMargin: 4 } radius: 3; border { width: 2; color: n.ink[3] } gradient: Gradient { GradientStop { position: 0; color: n.ink[0] } GradientStop { position: 1; color: n.ink[1] } } }
    Rectangle { visible: tx.activeFocus; anchors { fill: parent; topMargin: 7; margins: 3 } radius: 2; color: "transparent"; border { width: 1; color: Qt.alpha(n.ink[2], .35) } }
    Icon { name: "pin"; size: 26; anchors.horizontalCenter: parent.horizontalCenter; y: -6 }
    component Knob: Item { id: kb; property string t; property string tip; property color c: n.ink[2]; property bool hot: ka.containsMouse; signal clicked; width: 26; height: 24; opacity: hov.hovered || n.sure ? (hot ? 1 : .7) : 0; Behavior on opacity { NumberAnimation { duration: Theme.ms } }
        Rectangle { anchors { fill: parent; margins: 1 } radius: 4; color: Qt.alpha(n.ink[2], kb.hot ? .18 : .07) } Text { anchors.centerIn: parent; text: kb.t; color: kb.c; font { family: Theme.font; pixelSize: 16; weight: Font.Bold } }
        MouseArea { id: ka; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kb.clicked() } HoverTip { over: ka.containsMouse; text: kb.tip } }
    Knob { z: 1; x: 8; y: 9; t: "+"; tip: "Another sheet"; onClicked: if (n.host) n.host.more() }
    Knob { z: 1; anchors { right: parent.right; rightMargin: 36 } y: 9; t: "●"; c: n.tints[((n.me.c || 0) + 1) % n.tints.length][3]; tip: "Another colour"; onClicked: n.put({ c: ((n.me.c || 0) + 1) % n.tints.length }) }
    Knob { z: 1; anchors { right: parent.right; rightMargin: 8 } y: 9; t: "✕"; c: n.sure ? "#c03020" : n.ink[2]; hot: n.sure; tip: n.sure ? "Click again to throw it away" : "Throw it away"; onClicked: n.gone() }

    Flickable { id: fl; anchors { fill: parent; leftMargin: 16; rightMargin: 24; topMargin: 38; bottomMargin: 14 } clip: true; contentWidth: width; contentHeight: tx.height; boundsBehavior: Flickable.StopAtBounds
        function see() { var r = tx.cursorRectangle; if (r.y < contentY) contentY = r.y; else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height }
        TextEdit { id: tx; width: fl.width; height: Math.max(fl.height, implicitHeight); wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; color: n.ink[2]; selectByMouse: true; persistentSelection: true; selectionColor: n.ink[3]; selectedTextColor: "#ffffff"; font { family: Theme.font; pixelSize: Theme.fs + 1; weight: Font.DemiBold }
            onTextChanged: late.restart(); onCursorRectangleChanged: if (activeFocus) fl.see(); onActiveFocusChanged: if (!activeFocus) n.save(); else if (n.host) n.host.desk.topWidget = n.inst
            Keys.onEscapePressed: focus = false
            Timer { id: late; interval: 900; onTriggered: n.save() }
            Label { visible: !tx.text && !tx.activeFocus; text: "Click to write..."; color: n.ink[3] }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; cursorShape: Qt.IBeamCursor; onClicked: m => { tx.forceActiveFocus(); var q = mapToItem(null, m.x, m.y); App.menu(q.x, q.y, [{ t: "Cut", icon: "scissors", off: !tx.selectedText, f: () => tx.cut() }, { t: "Copy", icon: "copy", off: !tx.selectedText, f: () => tx.copy() }, { t: "Paste", icon: "paste", off: !tx.canPaste, f: () => tx.paste() }, { t: "Select all", icon: "tick", off: !tx.text, f: () => tx.selectAll() }, App.line,
                { t: "Make it a quest", icon: "quest", off: !tx.selectedText && !tx.text.trim(), f: () => Journal.addQuest((tx.selectedText || tx.text).split("\n")[0].slice(0, 120)) }, { t: "Another sheet", icon: "plus", f: () => n.host.more() } ]) } } } }
    Glide { id: gl; view: fl }
    // a scroll bar in the colours of the sheet
    Item { id: sb; readonly property real part: fl.visibleArea.heightRatio; visible: part < .995; anchors { right: parent.right; rightMargin: 7; top: fl.top; bottom: fl.bottom } width: 10
        Rectangle { anchors.fill: parent; radius: 5; color: Qt.alpha(n.ink[2], .12) }
        Rectangle { id: th; width: parent.width; height: Math.max(24, parent.height * sb.part); radius: 5; y: sb.part < 1 ? fl.visibleArea.yPosition / (1 - sb.part) * (parent.height - height) : 0; color: Qt.alpha(n.ink[3], sm.pressed || sm.containsMouse ? 1 : .75) }
        MouseArea { id: sm; anchors { fill: parent; leftMargin: -4; rightMargin: -4 } hoverEnabled: true; preventStealing: true; property real grab: 0; function go(y) { gl.stop(); fl.contentY = Math.max(0, Math.min(1, y / Math.max(1, sb.height - th.height))) * (fl.contentHeight - fl.height) }
            onPressed: m => { grab = m.y >= th.y && m.y <= th.y + th.height ? m.y - th.y : th.height / 2; go(m.y - grab) } onPositionChanged: m => { if (pressed) go(m.y - grab) } } }
}
