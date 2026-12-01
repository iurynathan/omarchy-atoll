import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Grupo de opções num cartão, com título. Os cartões separam assuntos;
// dentro deles as linhas são divididas por um fio discreto.
Column {
  id: root

  property string title: ""
  default property alias rows: body.data

  spacing: Style.spacing.md

  PanelSectionHeader {
    visible: root.title !== ""
    text: root.title
  }

  BorderSurface {
    width: parent.width
    implicitHeight: body.implicitHeight + Style.spacing.lg * 2
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.menu.text, 0.035)
    borderSpec: Border.flat(Util.alpha(Commons.Color.menu.text, 0.08), 1)

    Column {
      id: body
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Style.spacing.lg
      anchors.leftMargin: Style.spacing.xxl
      anchors.rightMargin: Style.spacing.xxl
      spacing: 0
      // Linhas e grades ocupam a largura toda do cartão. Ler parent.width de
      // dentro delas pegava a coluna ainda sem largura e jogava os
      // controles para fora da área visível.
      onChildrenChanged: stretch()
      onWidthChanged: stretch()
      function stretch() {
        for (var i = 0; i < children.length; i++) children[i].width = width
      }
    }
  }
}
