import Quickshell.Io
import QtQuick
import qs.core

// Pictures of a companion, dressed from the wardrobe: set who (an entry of Friends.all), the pose, and t from 0 to 1
// for where in its movement it is. The sheets are drawn by render/friends.h and fitted once by bin/mosslight-scenes.
Item {
    id: s
    property var who; property string pose: "stand"; property real t: 0; property bool flip: false
    property int pct: 100          // size; 100 is right for a 1080p screen
    property bool pixel: false; property int zoom: 1     // for the pixel style: small, and drawn this many times larger
    property bool large: false     // drawn anew at this size, for looking at closely; only sitting and happy
    readonly property var bank: ({ walk: [0, 20], stand: [20, 10], sit: [30, 20], happy: [50, 12], sleep: [62, 10] })
    readonly property int px: Math.floor((164 * pct + 50) / 100)
    readonly property int frame: { var b = bank[pose] || bank.stand; return b[0] + Math.floor(((t % 1) + 1) % 1 * b[1]) }
    readonly property real ground: px * zoom * 10 / 164          // from the lower edge up to where it stands
    property string sheet: ""; property bool drawnLarge: false
    readonly property bool ready: sheet !== ""
    width: px * zoom; height: width; clip: true

    readonly property string dress: who ? [who.id, Journal.d.scarf, Journal.d.hat, Journal.d.lantern].join(" ") : ""
    readonly property string want: dress ? (pixel ? "pixels " : "friend ") + dress + " " + pct : ""
    onWantChanged: ask()
    Component.onCompleted: ask()
    // one helper at a time; an answer to an old question is dropped and the current one asked again
    property string asked: ""; property bool closer: false
    function ask() { if (knit.running || !want || asked === want) return; asked = want; closer = false; knit.command = [App.bin + "mosslight-scenes"].concat(want.split(" ")); knit.running = true }
    Process { id: knit
        // there may be two answers: something to show at once, and the real thing
        stdout: SplitParser { onRead: l => { var p = l.trim(); if (!p || s.asked !== s.want) return; s.sheet = p; s.drawnLarge = s.closer } }
        onExited: { if (s.asked !== s.want) { s.ask(); return } if (s.large && !s.closer) { s.closer = true; command = [App.bin + "mosslight-scenes", "portrait"].concat(s.dress.split(" "), [String(s.pct)]); running = true } } }

    readonly property int at: drawnLarge ? Math.max(0, frame - 30) : frame
    Image { source: s.sheet ? App.fileUrl(s.sheet) : ""; mirror: s.flip; smooth: false; cache: !s.large
        width: s.px * 12 * s.zoom; height: s.px * (s.drawnLarge ? 3 : 6) * s.zoom
        x: -(s.flip ? 11 - s.at % 12 : s.at % 12) * s.px * s.zoom; y: -Math.floor(s.at / 12) * s.px * s.zoom }
}
