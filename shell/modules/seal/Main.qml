import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import QtQuick
import qs.core

// Polkit asks here before a program may do something that takes more than an ordinary user. Only one can answer for a
// session: when that cannot be us, the plain window of lxqt-policykit does it.
Scope {
    id: s
    readonly property bool testing: Quickshell.env("MOSSLIGHT_TEST") === "1"     // a test must not answer for the real desktop
    Loader { id: agent; active: !s.testing; sourceComponent: PolkitAgent { } }
    readonly property var flow: agent.item && agent.item.isActive ? agent.item.flow : null
    LazyLoader { active: !!s.flow; Seal { flow: s.flow } }

    Timer { interval: 4000; running: !s.testing; onTriggered: if (!agent.item.isRegistered) { console.warn("Another program asks for passwords already, or polkit is not running"); spare.running = true } }
    Process { id: spare; command: ["sh", "-c", "pgrep -u \"$(id -u)\" -f '^(/usr/bin/)?lxqt-policykit-agent' > /dev/null || exec lxqt-policykit-agent"] }
}
