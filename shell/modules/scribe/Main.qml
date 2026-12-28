import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit
// Scribe: a small text editor.
FloatingWindow {
    id: w
    property var ctx
    property string path: ctx.arg || ""; property bool dirty: false; property string note: ""; property bool naming: false; property bool ready: path === ""
    title: "Scribe: " + (path ? path.split("/").pop() : "untitled") + (dirty ? " *" : ""); implicitWidth: 760; implicitHeight: 580; minimumSize: Qt.size(460, 320); color: Theme.bg
    // closing never loses words: unsaved text goes to a drafts folder
    onVisibleChanged: if (!visible) { if (dirty && ed.text) App.run([App.bin + "mosslight-fs", "draft", path.split("/").pop() || "untitled.txt", ed.text.slice(0, 100000)]); App.closed(ctx) }
    function save() { if (!path) { naming = true; nm.input.forceActiveFocus(); return } f.setText(ed.text) }
    function find(back) { var q = fd.text.toLowerCase(), t = ed.text.toLowerCase(); if (!q) return; var i = back ? t.lastIndexOf(q, Math.max(0, ed.selectionStart - 1)) : t.indexOf(q, ed.selectionEnd); if (i < 0) i = back ? t.lastIndexOf(q) : t.indexOf(q); if (i >= 0) { ed.select(i, i + q.length); see() } else note = "Not found" }
    function see() { var r = ed.cursorRectangle; if (r.y < fl.contentY) fl.contentY = r.y; else if (r.y + r.height + 24 > fl.contentY + fl.height) fl.contentY = r.y + r.height + 24 - fl.height }
    FileView { id: f; path: w.path; blockLoading: true; atomicWrites: true; printErrors: false; watchChanges: false
        onLoaded: if (!w.ready) { var t = text(); if (t.length > 2000000 || t.indexOf("\u0000") >= 0) { w.note = "Too large or not text. Opening it in the terminal."; ed.readOnly = true; App.terminal(["nano", "--", w.path]) } else { ed.text = t; w.dirty = false } w.ready = true }
        onLoadFailed: { if (!w.ready) { w.ready = true; w.note = "New file" } }
        onSaved: { w.dirty = false; w.note = "Saved" } onSaveFailed: w.note = "Could not save here" }
    Item { id: bar; x: 18; y: 14; width: parent.width - 36; height: 36
        Row { spacing: 6; Btn { height: 36; icon: "quill"; text: "Save"; tip: "Ctrl + S"; on: w.dirty; enabled: w.dirty || !w.path; onClicked: w.save() } Btn { height: 36; flat: true; text: "↶"; tip: "Undo  (Ctrl + Z)"; enabled: ed.canUndo; onClicked: ed.undo() } Btn { height: 36; flat: true; text: "↷"; tip: "Redo"; enabled: ed.canRedo; onClicked: ed.redo() } }
        Row { anchors.right: parent.right; spacing: 6; Field { id: fd; width: 180; height: 36; icon: "lens"; hint: "Find"; onAccepted: w.find(false) } Btn { height: 36; text: "Next"; visible: fd.text !== ""; onClicked: w.find(false) } Btn { height: 36; flat: true; text: "Wrap"; tip: "Break long lines to fit"; on: ed.wrapMode !== TextEdit.NoWrap; onClicked: ed.wrapMode = ed.wrapMode === TextEdit.NoWrap ? TextEdit.Wrap : TextEdit.NoWrap } } }
    Rectangle { anchors { fill: fl; margins: -16; topMargin: -14; rightMargin: -24; bottomMargin: -14 } color: Qt.darker(Theme.bg, 1.25); radius: Theme.r; border { width: 1; color: Qt.alpha(Theme.edge, .4) } }
    Flickable { id: fl; anchors { left: parent.left; right: parent.right; top: bar.bottom; bottom: foot.top; margins: 34; topMargin: 28; rightMargin: 42; bottomMargin: 24 } clip: true; contentWidth: width; contentHeight: ed.height; boundsBehavior: Flickable.StopAtBounds
        TextEdit { id: ed; width: fl.width; height: Math.max(implicitHeight, fl.height); focus: true; selectByMouse: true; persistentSelection: true; wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; color: Theme.text; selectionColor: Theme.accent; selectedTextColor: Theme.bg; font { family: Theme.mono; pixelSize: Config.s.fontSize + 1 }
            onTextChanged: if (w.ready) { w.dirty = true; w.note = "" }
            onCursorRectangleChanged: w.see()
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; cursorShape: Qt.IBeamCursor; onClicked: m => pop.show(m.x, m.y) } MenuPopup { id: pop; items: [{ t: "Cut", icon: "scissors", key: "Ctrl + X", off: !ed.selectedText, f: () => ed.cut() }, { t: "Copy", icon: "copy", key: "Ctrl + C", off: !ed.selectedText, f: () => ed.copy() }, { t: "Paste", icon: "paste", key: "Ctrl + V", off: !ed.canPaste, f: () => ed.paste() }, { line: true }, { t: "Undo", icon: "undo", key: "Ctrl + Z", off: !ed.canUndo, f: () => ed.undo() }, { t: "Select all", key: "Ctrl + A", f: () => ed.selectAll() }, { line: true }, { t: "Save", icon: "book", key: "Ctrl + S", f: () => w.save() }] }
            Keys.onPressed: e => { if (!(e.modifiers & Qt.ControlModifier)) return; e.accepted = true; if (e.key === Qt.Key_S) w.save(); else if (e.key === Qt.Key_W) w.visible = false; else if (e.key === Qt.Key_N) App.openText(""); else if (e.key === Qt.Key_F) { fd.input.forceActiveFocus(); fd.input.selectAll() } else e.accepted = false } } }
    Scroll { target: fl }
    Text { id: foot; anchors { left: parent.left; bottom: parent.bottom; margins: 10; leftMargin: 20 } color: Theme.dim; font { family: Theme.font; pixelSize: Theme.fs - 1 } textFormat: Text.PlainText; text: ed.text.length + " characters, " + ed.lineCount + (ed.lineCount === 1 ? " line" : " lines") + (w.note ? "   |   " + w.note : "") }
    Rectangle { anchors.fill: parent; visible: w.naming; color: Qt.alpha(Theme.bg, .7); MouseArea { anchors.fill: parent }
        Frame { anchors.centerIn: parent; width: 420; height: 170; Title { x: 24; y: 22; text: "Save as" } Field { id: nm; x: 24; y: 58; width: 372; text: App.home + "/Documents/notes.txt"; onAccepted: ok.clicked() }
            Row { anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 22 } spacing: 8; Btn { text: "Cancel"; onClicked: w.naming = false } Btn { id: ok; text: "Save"; onClicked: { var p = nm.text.replace(/^~/, App.home); if (p[0] !== "/" || p.endsWith("/")) return; var keep = ed.text; w.naming = false; chk.p = p; chk.keep = keep; chk.command = ["sh", "-c", "[ -e \"$1\" ] && echo yes; mkdir -p \"$(dirname \"$1\")\"", "sh", p]; chk.running = true } } } } }
    Process { id: chk; property string p; property string keep; stdout: StdioCollector { onStreamFinished: { if (text.trim()) { w.note = "That name is taken. Pick another."; w.naming = true; return } w.path = chk.p; f.setText(chk.keep) } } }
}
