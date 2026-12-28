import QtQuick
import qs.core
// A prompt of the terminal as it will look: "face" is an entry of Registry.prompts, whose lines say {A}, {B}... for the
// colours of the style. before, after: lines around it.
Text { id: p
    property var face: ({}); property var before: []; property var after: []; property int px: 14
    readonly property var paint: ({ A: Theme.accent, B: Theme.accent2, E: Theme.edge, D: Theme.dim, T: Theme.text, R: Theme.danger, S: Theme.spell })
    function rich(l) { return "<span>" + String(l).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;").replace(/\{([ABEDTRS])\}/g, (m, c) => "</span><span style='color:" + String(paint[c]) + "'>") + "</span>" }
    text: before.concat((face || {}).look || []).concat(after).map(rich).join("<br>")
    textFormat: Text.RichText; color: Theme.text; font { family: Theme.mono; pixelSize: p.px }
}
