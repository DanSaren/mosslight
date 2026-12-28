import QtQuick
import qs.core

// Headings in a small hand-made 5x7 pixel alphabet, or the plain font if disabled.
Item {
    id: r
    property string text: ""
    property color color: Theme.accent
    property int px: 2
    readonly property bool px1: Theme.pixelTitles
    implicitWidth: px1 ? Math.max(1, text.length * 6 * px) : plain.implicitWidth
    implicitHeight: px1 ? 8 * px : plain.implicitHeight
    onTextChanged: cv.requestPaint()
    onColorChanged: cv.requestPaint()
    Accessible.name: text
    readonly property var font: ({A:"0E11111F111111",B:"1E11111E11111E",C:"0E11101010110E",D:"1E11111111111E",E:"1F10101E10101F",F:"1F10101E101010",G:"0E11101711110F",H:"1111111F111111",I:"0E04040404040E",J:"0702020202120C",K:"11121418141211",L:"1010101010101F",M:"111B1515111111",N:"11191513111111",O:"0E11111111110E",P:"1E11111E101010",Q:"0E11111115120D",R:"1E11111E141211",S:"0F10100E01011E",T:"1F040404040404",U:"1111111111110E",V:"11111111110A04",W:"11111115151B11",X:"11110A040A1111",Y:"11110A04040404",Z:"1F01020408101F",
        "0":"0E11131519110E","1":"040C040404040E","2":"0E11010204081F","3":"1F02040201110E","4":"02060A121F0202","5":"1F101E0101110E","6":"0608101E11110E","7":"1F010204080808","8":"0E11110E11110E","9":"0E11110F01020C",":":"00040400040400",".":"00000000000404",",":"00000000040408","-":"0000001F000000","'":"04040800000000","!":"04040404040004","?":"0E110102040004","/":"01010204081010","%":"18190204081303","&":"0C12140815120D","+":"0004041F040400"})
    Text { id: plain; visible: !r.px1; text: r.text; color: r.color; font.family: Theme.titleFont; font.weight: Font.Bold; font.pixelSize: 7 * r.px + 4; textFormat: Text.PlainText }
    Canvas {
        id: cv; visible: r.px1; anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            var g = getContext("2d"); g.clearRect(0, 0, width, height)
            var s = r.text.toUpperCase()
            for (var pass = 0; pass < 2; pass++) {
                g.fillStyle = pass ? r.color : "rgba(0,0,0,0.45)"; var o = pass ? 0 : Math.ceil(r.px / 2)
                for (var i = 0; i < s.length; i++) { var h = r.font[s[i]]; if (!h) continue
                    for (var y = 0; y < 7; y++) { var b = parseInt(h.substr(y * 2, 2), 16)
                        for (var x = 0; x < 5; x++) if (b & (16 >> x)) g.fillRect((i * 6 + x) * r.px + o, y * r.px + o, r.px, r.px) } }
            }
        }
    }
}
