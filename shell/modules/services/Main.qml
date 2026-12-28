import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import qs.core

// Background helpers that follow the settings: idle lock, clipboard history, host clipboard.
Scope {
    id: r
    // processor and memory, for everyone
    Process { running: true; command: [App.bin + "mosslight-monitor"]; stdout: SplitParser { onRead: l => { try { var s = JSON.parse(l); App.stat = s; App.cpu = s.cpu; if (App.cores !== s.cores.length) App.cores = s.cores.length; App.memGB = s.memTotal / 1073741824 } catch (e) {} } } }
    readonly property string lock: "'" + App.bin + "mosslight-lock'"
    readonly property var idle: { var s = Config.s, a = ["swayidle", "-w"]
        if (s.idleLock) a.push("timeout", String(s.lockMinutes * 60), lock)
        if (s.screenOff) a.push("timeout", String(s.screenOffMinutes * 60), "wlopm --off '*'", "resume", "wlopm --on '*'")
        if (s.lockOnSleep) a.push("before-sleep", lock)
        return a.concat(["lock", lock]) }
    Helper { want: Config.ready; cmd: r.idle }
    Helper { want: Config.ready && Config.s.clipHistory; cmd: ["wl-paste", "--type", "text", "--watch", "cliphist", "-max-items", String(Config.s.clipMax), "store"] }
    Helper { want: Config.ready && Config.s.clipHistory; cmd: ["wl-paste", "--type", "image", "--watch", "cliphist", "-max-items", String(Config.s.clipMax), "store"] }
    Helper { want: Config.ready && Config.s.hostClipboard && virt.vbox; cmd: ["VBoxClient", "--clipboard", "--foreground"] }
    readonly property string snd: Quickshell.shellDir + "/../sounds/"
    Track { want: Config.ready && Config.s.ambience; level: Config.s.ambienceVolume; name: "mosslight-ambience"; file: r.snd + "amb-" + (App.weather === "rain" ? "rain" : (Theme.worldNow.ambience || Theme.world)) + ".wav" }
    readonly property var songs: Registry.index.music || []
    property int first: Math.floor(Math.random() * 1000)
    Track { id: band; want: Config.ready && Config.s.melody; level: Config.s.melodyVolume; name: "mosslight-music"; gap: 9000; file: r.songs.length ? r.songs[(r.first + turn) % r.songs.length] : "" }

    // window effects come from our own compositor, which only starts at login: say so, once
    Process { running: !App.ctl; command: ["sh", "-c", "\"$1\" --version >/dev/null 2>&1 && echo ready || echo broken", "sh", Quickshell.shellDir + "/../native/labwc"]; stdout: StdioCollector { onStreamFinished: { App.magicState = text.trim(); tell.start() } } }
    Timer { id: tell; interval: 6000; onTriggered: if (App.magicState === "ready") App.notify("Window magic is waiting", "Log out and in once, and windows will burn, freeze and blink. Settings > Magic has a button for it."); else App.notify("Window magic is asleep", "A system update got in its way. Run ~/mosslight/compositor/build.sh, then log in again.") }

    Process { id: virt; property bool vbox: false; running: !Quickshell.env("MOSSLIGHT_TEST"); command: ["systemd-detect-virt"]; stdout: StdioCollector { onStreamFinished: virt.vbox = text.trim() === "oracle" } }
}
