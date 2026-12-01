import QtQuick
import qs.Commons
import qs.Commons as Commons

// Linha de opção: título e explicação à esquerda, o controle à direita,
// na mesma linha. O controle mantém o próprio tamanho natural.
Item {
  id: root

  property string title: ""
  property string description: ""
  property string icon: ""
  default property alias control: slot.data

  readonly property Item _control: slot.children.length > 0 ? slot.children[0] : null
  readonly property real _controlWidth: _control ? Math.max(_control.implicitWidth, _control.width) : 0
  readonly property real _controlHeight: _control ? Math.max(_control.implicitHeight, _control.height) : 0

  implicitHeight: Math.max(texts.implicitHeight, _controlHeight) + Style.spacing.xxl

  Item {
    id: slot
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: root._controlWidth
    height: root._controlHeight
  }

  Row {
    id: texts
    anchors.left: parent.left
    anchors.right: slot.left
    anchors.rightMargin: Style.spacing.huge
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.spacing.xxl

    Text {
      textFormat: Text.PlainText
      visible: root.icon !== ""
      text: root.icon
      width: Style.space(18)
      color: Qt.darker(Commons.Color.menu.text, 1.25)
      font.family: Style.font.family
      font.pixelSize: Style.font.icon
      anchors.verticalCenter: parent.verticalCenter
    }

    Column {
      width: parent.width - (root.icon !== "" ? Style.space(18) + parent.spacing : 0)
      spacing: Style.spacing.xs
      anchors.verticalCenter: parent.verticalCenter
      Text {
        textFormat: Text.PlainText
        text: root.title
        width: parent.width
        elide: Text.ElideRight
        color: Commons.Color.menu.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
      }
      Text {
        textFormat: Text.PlainText
        visible: root.description !== ""
        text: root.description
        width: parent.width
        wrapMode: Text.WordWrap
        color: Qt.darker(Commons.Color.menu.text, 1.25)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}
