import Quickshell.Io
import QtQuick
// Keeps a program running while "want" is true; starts it again when it ends or its command changes.
Process { id: p; property bool want; property var cmd: []; property bool up: true
    // the helper ends when the shell does, however abruptly; otherwise old music plays on after a logout
    command: ["setpriv", "--pdeathsig", "TERM", "--"].concat(cmd); running: want && up
    property int gap: 2000
    onExited: if (want && up) { up = false; again.interval = gap; again.restart() }
    onCmdChanged: if (running) { up = false; again.interval = 400; again.restart() }
    property var again: Timer { interval: 400; onTriggered: p.up = true } }
