import QtQuick
import qs.Commons
import qs.Commons as Commons
Text {
 property var theme: null
 textFormat: Text.PlainText
 color: theme ? theme.foreground : Commons.Color.menu.text
 font.family: theme ? theme.family : Style.font.family
 font.pixelSize: Style.font.body
 wrapMode: Text.WordWrap
}
