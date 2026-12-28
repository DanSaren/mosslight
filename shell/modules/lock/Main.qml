import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam
import QtQuick
import qs.core
import qs.kit

// The compositor keeps the screen locked whatever happens to us. If the shell restarts while locked, the
// marker file makes it lock again at once. bin/mosslight-lock uses swaylock when this cannot run.
Scope { id: k
    readonly property string mark: Quickshell.env("XDG_RUNTIME_DIR") + "/mosslight-locked"
    property string note: ""; property bool bad: false; property int tries: 0; property string typed: ""
    FileView { id: was; path: k.mark; blockLoading: true; printErrors: false }
    Component.onCompleted: if (was.text() === "locked") App.locked = true
    Connections { target: App; function onLockedChanged() { if (App.locked) { App.overlay = ""; App.menuAt = null; k.note = ""; k.bad = false; k.typed = ""; k.tries = 0 } App.run(App.locked ? ["sh", "-c", "printf locked > \"$1\"", "sh", k.mark] : ["rm", "-f", k.mark]) } }
    IpcHandler { target: "lock"; function lock(): string { App.locked = true; return "ok" } function secure(): string { return lk.secure ? "yes" : "no" } }
    PamContext { id: pam; config: "swaylock"
        onPamMessage: if (responseRequired) { respond(k.typed); k.typed = "" }
        onCompleted: r => { if (r === PamResult.Success) { App.locked = false; App.blip("done") } else { k.tries++; k.bad = true; k.note = r === PamResult.MaxTries ? "Too many tries. Wait a little." : "The door stays shut" } }
        onError: e => { k.bad = true; k.note = "Could not check the password" } }
    function attempt(t) { if (!t || pam.active) return; typed = t; bad = false; note = ""; if (!pam.start()) { bad = true; note = "Could not check the password" } }
    WlSessionLock { id: lk; locked: App.locked
        WlSessionLockSurface { id: sf; color: "#0a0810"
            Image { anchors.fill: parent; source: Config.s.wallpaper ? App.fileUrl(Config.s.wallpaper) : "file://" + App.home + "/.cache/mosslight-lock.png"; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize.width: sf.width }
            Rectangle { anchors.fill: parent; color: "#0a0818"; opacity: .42 }
            SystemClock { id: clk; precision: SystemClock.Minutes }
            FocusScope { anchors.fill: parent; focus: true; opacity: 0; Component.onCompleted: { opacity = 1; pw.input.forceActiveFocus() } Behavior on opacity { NumberAnimation { duration: 400 } }
                MouseArea { anchors.fill: parent; onClicked: pw.input.forceActiveFocus() }
                Image { id: circle; visible: Theme.scene !== "pixel"; anchors.centerIn: parent; anchors.verticalCenterOffset: 70; width: 480; height: 480; source: "file://" + Quickshell.shellDir + "/scene/sprites/runes.png"; opacity: pam.active ? .95 : .5; Behavior on opacity { NumberAnimation { duration: 200 } } }
                Column { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * .1 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clk.date, Config.s.clock24 ? "HH:mm" : "h:mm"); color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.titleFont; pixelSize: 110; weight: Font.Bold } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clk.date, "dddd d MMMM"); color: Theme.accent; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.font; pixelSize: 28; weight: Font.DemiBold } } }
                Column { id: door; anchors.centerIn: parent; anchors.verticalCenterOffset: 70; spacing: 14; width: 320
                    Slot { anchors.horizontalCenter: parent.horizontalCenter; size: 104; name: k.bad ? "shield" : "hat"; glow: pam.active }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Config.s.heroName || Quickshell.env("USER"); color: "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.titleFont; pixelSize: 30; weight: Font.Bold } }
                    Field { id: pw; width: 320; height: 44; icon: "key"; hint: "Speak the password"; enabled: !pam.active; input.echoMode: TextInput.Password; input.maximumLength: 256; focus: true; onAccepted: { var t = text; text = ""; k.attempt(t) } input.onTextChanged: if (text) { k.bad = false; k.note = "" } Keys.onEscapePressed: text = "" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: pam.active ? "Listening..." : k.note || " "; color: k.bad ? "#ff9a8a" : "#ffffff"; style: Text.Outline; styleColor: "#0a0810"; font { family: Theme.font; pixelSize: 20; weight: Font.DemiBold } }
                    SequentialAnimation { id: shake; NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: 14; duration: 50 } NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: -12; duration: 80 } NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: 6; duration: 70 } NumberAnimation { target: door; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 } }
                    Connections { target: k; function onTriesChanged() { if (k.tries) { shake.restart(); pw.input.forceActiveFocus() } } } } } } }
}
