import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Escolha visual: um cartão com a miniatura do efeito em cima e o nome
// embaixo. A escolhida ganha borda e fundo na cor de destaque.
Item {
  id: root

  property string label: ""
  property bool selected: false
  property Component preview: null
  signal clicked()

  implicitWidth: Style.space(132)
  implicitHeight: Style.space(98)

  // Teclado e leitor de tela: Tab chega ao cartão, Espaço ou Enter escolhe.
  activeFocusOnTab: true
  Keys.onSpacePressed: root.clicked()
  Keys.onReturnPressed: root.clicked()
  Keys.onEnterPressed: root.clicked()
  Accessible.role: Accessible.RadioButton
  Accessible.name: root.label
  Accessible.checkable: true
  Accessible.checked: root.selected
  Accessible.onPressAction: root.clicked()

  BorderSurface {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: root.selected ? Style.selectedAccentFill
      : root.activeFocus ? Style.focusFillFor(Commons.Color.menu.text, Commons.Color.accent)
      : Util.alpha(Commons.Color.menu.text, mouse.containsMouse ? 0.08 : 0.04)
    borderSpec: root.activeFocus
      ? Border.controlSpec("focus", Commons.Color.menu.text, Commons.Color.accent)
      : root.selected
      ? Border.flat(Commons.Color.accent, Math.max(1, Style.space(2)))
      : Border.flat(Util.alpha(Commons.Color.menu.text, 0.10), 1)
    Behavior on color { ColorAnimation { duration: Style.duration(100) } }

    Loader {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: parent.top
      anchors.topMargin: Style.spacing.xxl
      width: parent.width - Style.space(24)
      height: Style.space(46)
      sourceComponent: root.preview
    }

    Text {
      textFormat: Text.PlainText
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.spacing.xl
      width: parent.width - Style.space(12)
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
      text: root.label
      color: root.selected ? Commons.Color.accent : Commons.Color.menu.text
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: root.selected
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
