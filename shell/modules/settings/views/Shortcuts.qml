import Quickshell
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: sc; spacing: 3; property string rec: ""; property string msg: "Click a shortcut, then press the new keys. Esc cancels."
    function begin(id) { rec = id; msg = "Press the new keys now..."; App.run([App.bin + "mosslight-apply", "--capture"]); limit.restart(); grab.forceActiveFocus() }
    function done(m) { if (!rec) return; rec = ""; limit.stop(); if (m) msg = m; Config.apply() }
    function set(id, key) { var o = Object.assign({}, w.s.shortcuts), note = ""
        Config.actions.forEach(a => { if (key && a[0] !== id && Config.keyFor(a[0]) === key) { o[a[0]] = ""; note = " It was taken from \"" + a[1] + "\"." } })
        if (key === Config.actions.find(a => a[0] === id)[2]) delete o[id]; else o[id] = key; w.s.shortcuts = o; return note }
    function name(e) { var k = e.key, c = e.nativeScanCode
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k); if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k + 32); if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1)
        var t = {}; t[Qt.Key_Return] = "Return"; t[Qt.Key_Enter] = "KP_Enter"; t[Qt.Key_Escape] = "Escape"; t[Qt.Key_Tab] = t[Qt.Key_Backtab] = "Tab"; t[Qt.Key_Space] = "space"; t[Qt.Key_Backspace] = "BackSpace"; t[Qt.Key_Delete] = "Delete"; t[Qt.Key_Insert] = "Insert"; t[Qt.Key_Home] = "Home"; t[Qt.Key_End] = "End"; t[Qt.Key_PageUp] = "Prior"; t[Qt.Key_PageDown] = "Next"; t[Qt.Key_Left] = "Left"; t[Qt.Key_Right] = "Right"; t[Qt.Key_Up] = "Up"; t[Qt.Key_Down] = "Down"; t[Qt.Key_Print] = "Print"; t[Qt.Key_VolumeUp] = "XF86AudioRaiseVolume"; t[Qt.Key_VolumeDown] = "XF86AudioLowerVolume"; t[Qt.Key_VolumeMute] = "XF86AudioMute"
        if (t[k]) return t[k]
        return c >= 10 && c <= 19 ? String((c - 9) % 10) : "" } // Shift + 2 arrives as a symbol; the key position gives the digit
    Component.onDestruction: if (rec) Config.apply()
    Timer { id: limit; interval: 8000; onTriggered: sc.done("No key pressed, so nothing changed.") }
    Item { id: grab; property bool alone: false
        onActiveFocusChanged: if (!activeFocus) sc.done("Cancelled.")
        Keys.onReleased: e => { if (sc.rec && alone && (e.key === Qt.Key_Meta || e.key === Qt.Key_Super_L)) { var n = sc.set(sc.rec, "Super_L"); sc.done("Saved." + n) } }
        Keys.onShortcutOverride: e => e.accepted = true
        Keys.onPressed: e => { e.accepted = true; if (!sc.rec) return
            if ([Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr].includes(e.key)) { alone = e.key === Qt.Key_Meta || e.key === Qt.Key_Super_L; return }
            alone = false; var m = e.modifiers
            if (e.key === Qt.Key_Escape && !(m & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { sc.done("Cancelled."); return }
            var k = sc.name(e); if (!k) { sc.msg = "That key cannot be used. Try a letter, number, arrow or F-key."; return }
            if (!(m & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && !/^(F\d+|Print|XF86.*)$/.test(k)) { sc.msg = "Add Super, Ctrl or Alt, or that key would stop typing normally."; return }
            var full = (m & Qt.MetaModifier ? "W-" : "") + (m & Qt.ControlModifier ? "C-" : "") + (m & Qt.AltModifier ? "A-" : "") + (m & Qt.ShiftModifier || e.key === Qt.Key_Backtab ? "S-" : "") + k
            var n = sc.set(sc.rec, full); sc.done("Saved." + n) } }
    Hint { width: parent.width; text: sc.msg; color: sc.rec ? Theme.accent : Theme.dim; font.pixelSize: Theme.fs } Item { width: 1; height: 6 }
Field { id: kq; width: Math.min(340, parent.width); height: 38; icon: "lens"; hint: "Find a shortcut" } Item { width: 1; height: 10 }
Plate { width: parent.width; pad: 0; spacing: 0
    Repeater { model: Config.actions.filter(a => (!kq.text || (a[1] + " " + Config.pretty(Config.keyFor(a[0]))).toLowerCase().includes(kq.text.toLowerCase())) && ( !/^(ws|send)\d/.test(a[0]) || +a[0].slice(-1) <= w.s.workspaces))
        Item { id: sr; required property var modelData; required property int index; readonly property string key: { w.s.shortcuts; return Config.keyFor(modelData[0]) } readonly property bool now: sc.rec === modelData[0]; width: parent.width; height: 48
            Rectangle { visible: sr.index > 0; x: 18; width: parent.width - 36; height: 1; color: Qt.alpha(Theme.edge, .2) } HoverHandler { id: sh }
            Label { x: 18; width: rt.x - x - 10; elide: Text.ElideRight; text: sr.modelData[1]; anchors.verticalCenter: parent.verticalCenter }
            Row { id: rt; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 6
                Btn { flat: true; visible: sr.key !== sr.modelData[2]; text: "↺"; tip: "Back to " + Config.pretty(sr.modelData[2]); onClicked: { var n = sc.set(sr.modelData[0], sr.modelData[2]); sc.msg = "Restored." + n } }
                Btn { flat: true; visible: sh.hovered && sr.key !== ""; text: "✕"; tip: "No keys for this"; onClicked: sc.set(sr.modelData[0], "") }
                Btn { width: 210; on: sr.now; text: on ? "Press keys..." : sr.key ? Config.pretty(sr.key) : "None"; onClicked: sc.begin(sr.modelData[0]) } } } } }
}
