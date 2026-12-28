import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import QtQuick
import qs.core
import qs.kit
import qs.scene

// The login screen: login/start runs this instead of shell.qml, as the user "greeter", before anybody is logged in.
// The world, the style and the companion are those of whoever is about to log in; see bin/mosslight-look.
// It only ever asks greetd: checking the password and starting the session happen there.
ShellRoot { id: g
    readonly property string home: Quickshell.env("HOME")
    property var people: []; property var sessions: []; property int who: 0; property int which: 0
    readonly property var me: people[who] || ({ user: "", name: "Traveller", settings: {}, journal: {} })
    readonly property var session: sessions[which] || ({ id: "console", name: "Console", cmd: ["bash"], env: [] })
    property var typed: null           // the answer to the first question, once
    property string ask: ""            // a further question, such as a second factor
    property string note: ""; property bool bad: false; property int tries: 0
    property bool busy: false; property bool leaving: false; property string sure: ""
    signal refocus

    FileView { id: list; path: g.home + "/login.json"; blockLoading: true }
    FileView { id: last; path: g.home + "/last.json"; printErrors: false }
    Component.onCompleted: {
        try { var d = JSON.parse(list.text()); people = d.people; sessions = d.sessions; which = Math.max(0, sessions.findIndex(s => s.id === (d.last || {}).session)) } catch (e) { console.error("No list of people:", e) }
        if (!people.length) note = "Nobody lives here yet. Ctrl + Alt + F2 opens a console."
    }
    function choose(i) { if (busy || people.length < 2) return; who = (i + people.length) % people.length; note = ""; bad = false; ask = ""; Config.take(JSON.stringify(me.settings)); ["scarf", "hat", "lantern"].forEach(k => Journal.d[k] = me.journal[k] || (k === "scarf" ? "red" : "none")); refocus() }

    // ---- the conversation with greetd
    function enter(text) {
        if (leaving || !me.user) return
        if (ask) { ask = ""; busy = true; Greetd.respond(text); return }
        if (busy || !text) return
        bad = false; note = ""; typed = text; busy = true; patience.restart(); Greetd.createSession(me.user)
    }
    function fail(t) { patience.stop(); typed = null; ask = ""; busy = false; bad = true; note = t; tries++ }
    Timer { id: patience; interval: 30000; onTriggered: { Greetd.cancelSession(); g.fail("No answer. Try once more.") } }
    Connections { target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) { g.note = message.trim(); g.bad = error; return }
            if (g.typed !== null) { var t = g.typed; g.typed = null; Greetd.respond(t); return }
            patience.stop(); g.busy = false; g.ask = message.trim() || "One more thing"; g.refocus() }
        function onAuthFailure(message) { g.fail(g.note && !/^password/i.test(g.note) ? g.note : "The door stays shut") }
        function onError(error) { console.error("greetd:", error); if (g.leaving) { g.leaving = false; g.fail("The session would not start") } else g.fail("The door does not answer: " + error) }
        function onReadyToLaunch() { patience.stop(); g.note = ""; g.bad = false; g.leaving = true; last.setText(JSON.stringify({ user: g.me.user, session: g.session.id })); go.start() } }
    // time for the gate to open
    Timer { id: go; interval: Theme.ms ? 1050 : 60; onTriggered: Greetd.launch(g.session.cmd, g.session.env, true) }

    function power(what) { if (sure !== what) { sure = what; calm.restart(); return } sure = ""; pw.command = ["systemctl", what]; pw.running = true }
    Timer { id: calm; interval: 4000; onTriggered: g.sure = "" }
    Process { id: pw; stderr: StdioCollector { onStreamFinished: if (text.trim()) { g.bad = true; g.note = "That is not allowed right now" } } }
    // login/start waits for this; without it, it falls back to a text login
    Process { id: up; command: ["touch", g.home + "/.up"] }

    IdleMonitor { timeout: 180; onIsIdleChanged: App.away = isIdle }
    IdleMonitor { id: long; timeout: 900 }

    component Words: Text { property real size: 18; color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; textFormat: Text.PlainText; font { family: Theme.font; pixelSize: size; weight: Font.DemiBold } }

    Variants { model: Quickshell.screens
        PanelWindow { id: win
            required property var modelData; screen: modelData
            readonly property bool main: modelData === Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore; color: "#0a0810"
            WlrLayershell.layer: WlrLayer.Top; WlrLayershell.namespace: "mosslight-login"; WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            onBackingWindowVisibleChanged: if (backingWindowVisible && main) up.running = true

            // ---- the world
            Loader { id: sc; anchors.fill: parent; sourceComponent: Theme.scene === "pixel" ? px : painted }
            Component { id: px; PixelWorld { custom: Config.s.wallpaper !== ""; covered: App.away } }
            Component { id: painted; Scenery { forged: Theme.scene === "rendered"; custom: Config.s.wallpaper !== ""; covered: App.away; mx: hov.hovered ? hov.point.position.x / Math.max(1, win.width) - .5 : mx; my: hov.hovered ? hov.point.position.y / Math.max(1, win.height) - .5 : my } }
            Image { anchors.fill: parent; visible: Config.s.wallpaper !== ""; source: visible ? App.fileUrl(Config.s.wallpaper) : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: win.width }
            HoverHandler { id: hov }
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#b00a0818" } GradientStop { position: .3; color: "#300a0818" } GradientStop { position: .7; color: "#300a0818" } GradientStop { position: 1; color: "#a00a0818" } } }

            Loader { anchors.fill: parent; active: win.main; focus: true; sourceComponent: FocusScope { id: ui; focus: true
                readonly property real s: Math.min(1, height / 900)
                Component.onCompleted: Qt.callLater(() => pass.input.forceActiveFocus())
                Connections { target: g; function onRefocus() { pass.input.forceActiveFocus() } function onTriesChanged() { shake.restart(); pass.input.forceActiveFocus() } function onLeavingChanged() { if (g.leaving) { gate.restart(); sparks.go(34) } } }
                MouseArea { anchors.fill: parent; onClicked: m => { pass.input.forceActiveFocus(); if (sc.item.press) sc.item.press(m) } }
                SystemClock { id: clk; precision: SystemClock.Minutes }

                // ---- where am I
                Column { anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(parent.height * .055); spacing: 6
                    Words { anchors.horizontalCenter: parent.horizontalCenter; text: "Mosslight"; size: Math.round(92 * ui.s); color: Theme.accent; font { family: Theme.titleFont; weight: Font.Bold } }
                    Rule { anchors.horizontalCenter: parent.horizontalCenter; width: 420 }
                    Words { anchors.horizontalCenter: parent.horizontalCenter; size: Math.round(24 * ui.s); text: Qt.formatDateTime(clk.date, Config.s.clock24 ? "HH:mm" : "h:mm") + "   ·   " + Qt.formatDateTime(clk.date, "dddd d MMMM") + "   ·   " + Theme.worldNow.name } }

                // ---- who am I
                Item { id: door; width: 440; height: card.height + 62; anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(parent.height * .56 - height / 2 + 30)
                    Image { id: ring; readonly property bool here: Theme.scene !== "pixel"; property real grow: 0; visible: here && opacity > 0; anchors.horizontalCenter: parent.horizontalCenter; y: 62 - height / 2; width: Math.round(300 * (1 + grow * 1.6)); height: width; source: "scene/sprites/runes.png"; opacity: (g.busy || g.leaving ? 1 : .55) * (1 - grow); rotation: g.leaving ? 90 * grow : step * 3; property int step: 0
                        Timer { running: g.busy && !g.leaving && Theme.ms > 0; repeat: true; interval: 50; onTriggered: ring.step++ } Behavior on opacity { enabled: !g.leaving; NumberAnimation { duration: 200 } } }
                    Surface { id: back; role: "panel"; y: 62; width: parent.width; height: card.height }
                    Column { id: card; y: 62; width: parent.width; topPadding: 68; bottomPadding: 28; spacing: 10
                        Title { anchors.horizontalCenter: parent.horizontalCenter; px: 4; text: g.me.name }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; faint: true; text: g.me.journal.xp !== undefined ? "Level " + Journal.levelFor(g.me.journal.xp) + " " + Journal.rankFor(Journal.levelFor(g.me.journal.xp)) : g.me.user }
                        Item { width: 1; height: 2 }
                        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                            Field { id: pass; property bool caps: false; width: 316; height: 46; icon: "key"; hint: g.ask || "Speak the password"; enabled: !g.busy && !g.leaving && !!g.me.user; focus: true; input.focus: true; input.maximumLength: 512
                                input.echoMode: see.on ? TextInput.Normal : TextInput.Password
                                onAccepted: { var t = text; text = ""; see.on = false; g.enter(t) }
                                input.onTextChanged: if (text) { g.bad = false; g.note = "" }
                                Keys.onEscapePressed: text = ""
                                Keys.onUpPressed: g.choose(g.who - 1)
                                Keys.onDownPressed: g.choose(g.who + 1)
                                Connections { target: pass.input.Keys; function onPressed(e) { if (/^[a-z]$/i.test(e.text)) pass.caps = (e.text === e.text.toUpperCase()) !== !!(e.modifiers & Qt.ShiftModifier) } } }
                            Btn { id: see; width: 46; height: 46; icon: "eye"; iconSize: 24; tip: on ? "Hide it" : "Show what I type"; activeFocusOnTab: false; onClicked: { on = !on; pass.input.forceActiveFocus() } } }
                        Btn { anchors.horizontalCenter: parent.horizontalCenter; width: 368; height: 46; on: true; enabled: pass.enabled; icon: "door"; iconSize: 26; text: g.leaving ? "The gate opens" : g.busy ? "Listening..." : "Enter the world"; onClicked: { var t = pass.text; if (!t) { pass.input.forceActiveFocus(); return } pass.text = ""; see.on = false; g.enter(t) } }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; width: 380; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; strong: true; color: g.bad ? Qt.lighter(Theme.danger, 1.25) : pass.caps ? Theme.accent : Theme.text; text: g.note || (pass.caps ? "Caps Lock is on" : " ") } }
                    Slot { anchors.horizontalCenter: parent.horizontalCenter; size: 124; name: g.bad ? "shield" : "hat"; glow: g.busy || g.leaving }
                    // more than one traveller
                    Repeater { model: g.people.length > 1 ? 2 : 0; Btn { required property int index; x: index ? parent.width - 66 : 20; y: 92; width: 46; height: 46; text: index ? "›" : "‹"; enabled: !g.busy; onClicked: g.choose(g.who + (index ? 1 : -1)) } }
                    Burst { id: sparks; x: 0; y: 0; width: parent.width; height: 124; reach: 260; ms: 1000 }
                    SequentialAnimation { id: shake; NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: 14; duration: 50 } NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: -12; duration: 80 } NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: 6; duration: 70 } NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 } }
                    SequentialAnimation { id: gate; NumberAnimation { target: ring; property: "grow"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutQuad } } }

                // ---- which way, and the way out
                Row { x: 24; anchors { bottom: parent.bottom; bottomMargin: 22 } spacing: 8
                    Btn { id: way; visible: g.sessions.length > 1; height: 42; icon: g.session.id === "mosslight" ? "start" : g.session.id === "console" ? "tablet" : "door"; iconSize: 26; text: g.session.name; tip: "What to start"; onClicked: { ways.open = true; wm.at = g.which; wm.forceActiveFocus(); ways.play() } }
                    Words { anchors.verticalCenter: parent.verticalCenter; size: 16; opacity: .85; text: "Keyboard: " + (Config.s.layouts || ["us"]).join(", ") } }
                Row { anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 22 } spacing: 8
                    Btn { height: 42; icon: "hourglass"; iconSize: 26; danger: g.sure === "reboot"; text: g.sure === "reboot" ? "Restart now?" : "Restart"; onClicked: g.power("reboot") }
                    Btn { height: 42; icon: "power"; iconSize: 26; danger: g.sure === "poweroff"; text: g.sure === "poweroff" ? "Shut down now?" : "Shut down"; onClicked: g.power("poweroff") } }

                // in this same window, so that the keyboard never has to change hands
                MouseArea { anchors.fill: parent; visible: ways.open; acceptedButtons: Qt.AllButtons; onPressed: ways.shut() }
                Unveil { id: ways; property bool open: false; visible: open; pad: 16; ms: Theme.ms * 1.1; x: 24 - pad; y: ui.height - 74 - pad - wm.height; width: wm.width + pad * 2; height: wm.height + pad * 2
                    function shut() { open = false; pass.input.forceActiveFocus() }
                    Menu { id: wm; x: ways.pad; y: ways.pad; width: implicitWidth; height: implicitHeight; onDone: ways.shut(); items: g.sessions.map((s, i) => ({ t: s.name, on: i === g.which, icon: s.id === "mosslight" ? "start" : s.id === "console" ? "tablet" : "door", f: () => g.which = i })) } }
            } }

            // ---- darkness, before and after
            Rectangle { id: night; anchors.fill: parent; color: "#07060c"; opacity: 1; visible: opacity > 0
                readonly property real want: g.leaving ? 1 : long.isIdle ? 1 : dawn.done ? 0 : 1; onWantChanged: opacity = want
                Behavior on opacity { NumberAnimation { duration: !Theme.ms ? 0 : g.leaving ? 1000 : 900; easing.type: Easing.InOutQuad } }
                Timer { id: dawn; property bool done: false; interval: 700; running: true; onTriggered: done = true } } } }
}
