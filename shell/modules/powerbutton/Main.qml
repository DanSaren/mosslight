import QtQuick
import qs.core
import qs.kit

Btn { property var bar; icon: "power"; iconSize: 30; width: 40; height: 38; tip: "Power"; on: App.overlay === "power"; onClicked: App.toggle("power")
    onMenu: (x, y) => { var q = bar.onScreen(this, x, y); App.menu(q.x, q.y, [{ t: "Lock", icon: "lock", f: () => App.lock() }, { t: "Sleep", icon: "moon", f: () => App.run(["systemctl", "suspend"]) }, { t: "Power menu", icon: "power", f: () => App.toggle("power") }]) } }
