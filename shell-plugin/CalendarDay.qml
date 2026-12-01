import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import "AgendaModel.js" as Model

Rectangle {
    id: cell
    required property int modelData
    required property real stamp
    required property bool isToday
    required property bool chosen
    required property var events
    required property var theme
    required property string dateLabel
    signal activated()
    radius: Style.space(7)
    // Texto opcional com a contagem ("3 eventos"); sem ele, o leitor de tela só ouve a data.
    property var countLabel:null
    readonly property var dayEvents:modelData===0 ? [] : cell.events.filter(e => Model.onDay(e,cell.stamp))
    readonly property var marks:[...new Set(dayEvents.map(e => String(e.sourceColor || (cell.theme?cell.theme.accent:Commons.Color.menu.text))))]
    readonly property bool marked: marks.length>0
    color:chosen?(cell.theme?cell.theme.accent:Commons.Color.menu.text):isToday?Util.alpha(cell.theme?cell.theme.foreground:Commons.Color.menu.text,0.14):"transparent"
    border.width:isToday&&!chosen?1:0;border.color:Util.alpha(cell.theme?cell.theme.foreground:Commons.Color.menu.text,0.4)
    PanelText {theme:cell.theme;anchors.centerIn:parent;text:cell.modelData||"";color:cell.chosen?Commons.Color.background:cell.theme?cell.theme.foreground:Commons.Color.menu.text}
    Row {
     anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:Style.spacing.xxs
     spacing:Style.spacing.xs
     Repeater {
      model:cell.marks.slice(0,3)
      delegate:Rectangle {
       required property string modelData
       anchors.verticalCenter:parent.verticalCenter
       width:Style.space(4);height:width;radius:width/2;color:cell.chosen?Commons.Color.background:modelData
      }
     }
     PanelText {theme:cell.theme;visible:cell.marks.length>3;text:"+"+(cell.marks.length-3);font.pixelSize:Style.space(9);color:cell.chosen?Commons.Color.background:cell.theme?cell.theme.foreground:Commons.Color.menu.text}
    }
    QQC.AbstractButton {
     anchors.fill:parent
     visible:cell.modelData!==0
     focusPolicy:Qt.StrongFocus
     Accessible.name:!cell.modelData ? "" : cell.dateLabel+(cell.countLabel&&cell.dayEvents.length?" · "+cell.countLabel(cell.dayEvents.length):"")
     onClicked:cell.activated()
     background:Rectangle {color:"transparent";radius:cell.radius;border.width:parent.activeFocus?2:0;border.color:cell.theme?cell.theme.accent:Commons.Color.menu.text}
    }
}
