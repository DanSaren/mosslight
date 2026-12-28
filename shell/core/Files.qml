pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
// Shared by the desktop and every Files window: the file clipboard (also understood by other programs) and icons.
Singleton {
    id: f
    property var clip: ({ cut: false, paths: [] })
    function hold(paths, cut) { if (!paths.length) return; clip = { cut: cut, paths: paths }; Quickshell.execDetached(["sh", "-c", "printf '%s\\r\\n' \"$@\" | wl-copy --type text/uri-list", "sh"].concat(paths.map(App.fileUrl))) }
    // nothing: called when there is nothing to paste
    function paste(into, op, nothing) {
        if (clip.paths.length) { op([clip.cut ? "move" : "copy", into].concat(clip.paths)); if (clip.cut) clip = { cut: false, paths: [] }; return }
        from.into = into; from.op = op; from.nothing = nothing || null; from.running = true }
    Process { id: from; property string into; property var op; property var nothing; command: ["wl-paste", "--no-newline", "--type", "text/uri-list"]; stdout: StdioCollector { onStreamFinished: { var p = text.split(/\r?\n/).filter(l => l.startsWith("file://")).map(App.pathOf); if (p.length) from.op(["copy", from.into].concat(p)); else if (from.nothing) from.nothing() } } }
    // whether bin/mosslight-fs remembers something it can take back; call look() after it has run
    property bool canUndo: false
    function look() { last.reload() }
    FileView { id: last; path: (Quickshell.env("XDG_DATA_HOME") || App.home + "/.local/share") + "/mosslight/undo.json"; printErrors: false; onLoaded: f.canUndo = true; onLoadFailed: f.canUndo = false }
    function icon(n, dir) { return dir ? "folder" : /\.(png|jpe?g|gif|webp|bmp|svg)$/i.test(n) ? "image" : /\.(sh|py|js|c|h|rs|qml|cpp|go|lua)$/i.test(n) ? "code" : /\.(wav|mp3|ogg|flac|m4a)$/i.test(n) ? "note" : /\.(mp4|mkv|webm|avi|mov)$/i.test(n) ? "film" : /\.(zip|tar|gz|tgz|xz|zst|7z|rar|bz2|lz4|jar|deb|rpm)$/i.test(n) ? "archive" : /\.(pdf|epub)$/i.test(n) ? "book" : /\.(txt|md|odt|docx?)$/i.test(n) ? "file" : /\.(json|ini|conf|toml|ya?ml|cfg)$/i.test(n) ? "code" : "file" }
    function size(b) { var u = ["B", "KB", "MB", "GB", "TB"], i = 0; while (b >= 1024 && i < 4) { b /= 1024; i++ } return b.toFixed(i ? 1 : 0) + " " + u[i] }
}
