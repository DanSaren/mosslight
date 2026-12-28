import Quickshell
import Quickshell.Io
import QtQuick
import qs.core
import qs.kit

Column { property var w; id: dc; spacing: 10; property var outs: []; property var prev: null; property int secs: 0; property string err: ""
    function apply(o, ch) { if (secs) return; var cur = o.modes.find(m => m.current); prev = { name: o.name, cfg: Object.assign({ transform: o.transform, scale: o.scale }, cur ? { mode: ms(cur) } : {}), saved: w.s.displays }
        run(o.name, ch); var d = Object.assign({}, w.s.displays); d[o.name] = Object.assign({}, d[o.name] || {}, ch); pending = d; secs = 15 }
    property var pending: null
    // makers often leave these empty, and then the system says "(null)"
    function real(s) { return s && !/null|unknown/i.test(s) ? String(s).trim() : "" }
    function title(o, i) { var who = [real(o.make), real(o.model)].filter(x => x).join(" "); return who || (/^virtual/i.test(o.name) ? "Virtual screen" : /^eDP|^LVDS/i.test(o.name) ? "Built-in screen" : "Screen " + (i + 1)) }
    function ms(m) { return m.width + "x" + m.height + (m.refresh ? "@" + m.refresh.toFixed(6) + "Hz" : "") }
    function run(n, c) { rr.command = ["wlr-randr", "--output", n].concat(c.mode ? ["--mode", c.mode] : [], c.scale ? ["--scale", String(c.scale)] : [], c.transform ? ["--transform", c.transform] : []); rr.running = true }
    function revert() { if (prev) run(prev.name, prev.cfg); secs = 0; pending = null; prev = null }
    Component.onDestruction: if (secs && prev) App.run(["wlr-randr", "--output", prev.name].concat(prev.cfg.mode ? ["--mode", prev.cfg.mode] : [], ["--scale", String(prev.cfg.scale), "--transform", prev.cfg.transform]))
    Process { id: rl; running: true; command: ["wlr-randr", "--json"]; stdout: StdioCollector { onStreamFinished: { try { dc.outs = JSON.parse(text); dc.outs.forEach(o => { if (!dc.real(o.make) && !dc.real(o.model)) App.note("Display", "info", "The screen " + o.name + " gave no name: " + o.description) }) } catch (e) { dc.err = "Could not read the displays" } } } }
    Process { id: rr; onExited: c => { if (c) { dc.err = "The screen refused that setting"; dc.secs = 0; dc.pending = null } else dc.err = ""; rl.running = true } }
    Timer { running: dc.secs > 0; interval: 1000; repeat: true; onTriggered: if (--dc.secs === 0) dc.revert() }
    Row { visible: dc.secs > 0; spacing: 10; Label { text: "Keep this? Going back in " + dc.secs + " s"; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter } Btn { text: "Keep"; on: true; onClicked: { w.s.displays = dc.pending; dc.secs = 0; dc.prev = null } } Btn { text: "Go back"; onClicked: dc.revert() } }
    Hint { visible: dc.err !== ""; text: dc.err; color: Theme.danger }
    Repeater { model: dc.outs
        Plate { id: oc; required property var modelData; property bool more: false; width: dc.width; enabled: dc.secs === 0; opacity: enabled ? 1 : 0.5
            required property int index; Label { text: dc.title(oc.modelData, oc.index); strong: true; add: 1; width: parent.width; elide: Text.ElideRight } Hint { text: "Connected as " + oc.modelData.name }
            Heading { width: parent.width; text: "Resolution"; Btn { visible: oc.modelData.modes.length > 6; flat: true; text: oc.more ? "Fewer" : "All " + oc.modelData.modes.length; onClicked: oc.more = !oc.more } } Hint { visible: !oc.modelData.modes.length; text: "This screen does not offer a list of resolutions." }
            Flow { width: parent.width; spacing: 6; Repeater { model: oc.modelData.modes.filter((m, i) => oc.more || i < 6 || m.current); Btn { required property var modelData; height: 32; on: modelData.current; text: modelData.width + " × " + modelData.height + (modelData.refresh ? "  " + Math.round(modelData.refresh) + " Hz" : ""); onClicked: if (!on) dc.apply(oc.modelData, { mode: dc.ms(modelData) }) } } }
            Heading { width: parent.width; text: "Scale" } Flow { width: parent.width; spacing: 6; Repeater { model: [1, 1.25, 1.5, 1.75, 2]; Btn { required property real modelData; height: 32; on: Math.abs(oc.modelData.scale - modelData) < 0.01; text: modelData * 100 + "%"; onClicked: if (!on) dc.apply(oc.modelData, { scale: modelData }) } } }
            Heading { width: parent.width; text: "Rotation" } Flow { width: parent.width; spacing: 6; Repeater { model: [["normal", "Upright"], ["90", "90"], ["180", "180"], ["270", "270"]]; Btn { required property var modelData; height: 32; on: oc.modelData.transform === modelData[0]; text: modelData[1]; onClicked: if (!on) dc.apply(oc.modelData, { transform: modelData[0] }) } } } } }
    Hint { width: parent.width; text: "In VirtualBox the screen also follows the size of the VM window until you pick a resolution here. Resetting forgets your choice at the next login." } }
