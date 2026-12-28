import QtQuick
import qs.core
// A picture as large as the scenery. The one before stays until the new one is there.
Image { id: p; property string path; property bool pixel; signal ready; signal broken
    anchors.fill: parent; visible: path !== ""; source: path ? App.fileUrl(path) : ""; asynchronous: true; retainWhileLoading: true; smooth: !pixel && sourceSize.width !== width
    onStatusChanged: if (status === Image.Ready) ready(); else if (status === Image.Error) broken()
}
