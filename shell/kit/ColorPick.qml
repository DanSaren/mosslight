import Quickshell.Io
import QtQuick
import qs.core
// Chooses a colour with three sliders (tone, strength, light), by its number, or from anywhere on the screen.
// It keeps the tone while the colour is grey or black, so that a slider never jumps back.
Column { id: p; property string color: "#808080"; signal picked(string c); signal done
    spacing: 7; property real h: 0; property real s: 0; property real l: .5; property string mine: ""
    onColorChanged: take(); Component.onCompleted: take()
    function take() { if (color === mine) return; var c = Qt.color(color); if (c.hslHue >= 0) h = c.hslHue; s = c.hslSaturation; l = c.hslLightness }
    function hex(c) { var q = v => Math.round(v * 255).toString(16).padStart(2, "0"); return "#" + q(c.r) + q(c.g) + q(c.b) }
    function tell() { mine = hex(Qt.hsla(h, s, l, 1)); p.picked(mine) }
    component Line: Row { property alias t: la.text; property alias stops: sp.stops; property alias value: sp.value; signal moved(real v); spacing: 10; Label { id: la; width: 66; faint: true; add: -1; anchors.verticalCenter: parent.verticalCenter } Spectrum { id: sp; width: p.width - 76; onMoved: v => parent.moved(v); onDone: p.done() } }
    Line { t: "Colour"; stops: ["#ff3b3b", "#ffef3b", "#3bff3b", "#3bffff", "#3b3bff", "#ff3bff", "#ff3b3b"]; value: p.h; onMoved: v => { p.h = Math.min(.9999, v); if (p.s < .02) p.s = .5; p.tell() } }
    Line { t: "Strength"; stops: [p.hex(Qt.hsla(p.h, 0, p.l, 1)), p.hex(Qt.hsla(p.h, .5, p.l, 1)), p.hex(Qt.hsla(p.h, 1, p.l, 1))]; value: p.s; onMoved: v => { p.s = v; p.tell() } }
    Line { t: "Light"; stops: ["#000000", p.hex(Qt.hsla(p.h, p.s, .5, 1)), "#ffffff"]; value: p.l; onMoved: v => { p.l = v; p.tell() } }
    Row { x: 76; spacing: 6; Rectangle { width: 34; height: 34; radius: Theme.block ? 0 : 8; color: p.color; border { width: 1; color: Theme.edge } }
        Field { id: f; width: 104; text: p.color; input.maximumLength: 7; onAccepted: { var t = text.trim().replace(/^#?/, "#"); if (/^#[0-9a-f]{6}$/i.test(t)) { p.picked(t.toLowerCase()); p.done() } } Connections { target: p; function onColorChanged() { if (!f.input.activeFocus) f.text = p.color } } }
        Btn { icon: "dropper"; text: "From the screen"; tip: "Click anything you can see to take its colour"; onClicked: drop.running = true } }
    Process { id: drop; command: [App.bin + "mosslight-pick"]; stdout: StdioCollector { onStreamFinished: { var t = text.trim(); if (/^#[0-9a-f]{6}$/.test(t)) { p.picked(t); p.done() } } } }
}
