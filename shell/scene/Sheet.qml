import QtQuick
// One layer of the scenery, a little larger than the screen when the picture may follow the mouse (scene.pad): the nearer, the further it moves.
Item { property Item scene; property real depth
    x: Math.round(-scene.pad - scene.px * depth); y: Math.round(-scene.pad / 2 - scene.py * depth * .4); width: scene.width + 2 * scene.pad; height: scene.height + scene.pad
}
