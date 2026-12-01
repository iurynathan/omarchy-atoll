import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Glyphs.js" as Glyphs

// Uma peça da barra. Ativa: preenchida. Oculta: só o contorno, esmaecida e com olho cortado.
// Arraste para trocar de lugar; clique para editar no inspetor.
Item {
  id: root

  required property var item
  required property var strings
  property bool selected: false
  property Item dragHost: null
  property int slotIndex: -1

  signal clicked()
  signal dropped(int target)

  readonly property bool isSeparator: item.id === "separator"
  readonly property bool active: item.enabled === true
  readonly property string label: isSeparator ? item.text : strings.t("item." + item.id)
  readonly property string glyph: Glyphs.forItem(item.id)

  width: face.width
  height: face.height
  z: mouse.drag.active ? 10 : 0
  activeFocusOnTab:true
  Accessible.role:Accessible.Button
  Accessible.name:root.label
  Accessible.description:strings.t(active?"state.shown":"state.hidden")
  Accessible.onPressAction:root.clicked()
  Keys.onReturnPressed:root.clicked()
  Keys.onEnterPressed:root.clicked()
  Keys.onSpacePressed:root.clicked()

  // O arrasto move só este marcador (e a aparência junto, por Translate).
  // A peça em si nunca sai do lugar que o Flow deu a ela, então não sobra
  // peça empilhada em cima de outra quando o arrasto termina ou é cancelado.
  Item {
    id: dragProxy
    width: root.width
    height: root.height
  }

  BorderSurface {
    id: face
    width: content.implicitWidth + Style.spacing.controlPaddingX * 2
    height: Style.spacing.controlHeight + Style.space(4)
    radius: Style.cornerRadius
    color: root.selected
      ? Style.selectedAccentFill
      : (root.active ? Util.alpha(Commons.Color.menu.text, mouse.containsMouse ? 0.12 : 0.07) : "transparent")
    borderSpec: root.activeFocus
      ? Border.flat(Commons.Color.menu.text, Math.max(1, Style.space(2)))
      : root.selected ? Border.flat(Commons.Color.accent, Math.max(1, Style.space(2)))
      : Border.flat(Util.alpha(Commons.Color.menu.text, root.active ? 0.0 : 0.22), 1)
    // Oculta: esmaecida e com olho cortado; o riscado lia como "excluída".
    opacity: root.active || root.activeFocus ? 1 : 0.75
    scale: mouse.drag.active ? 1.05 : 1
    transform: Translate { x: dragProxy.x; y: dragProxy.y }

    Behavior on color { ColorAnimation { duration: Style.duration(100) } }
    Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }

    Row {
      id: content
      anchors.centerIn: parent
      spacing: Style.spacing.md

      Text {
        textFormat: Text.PlainText
        visible: root.glyph !== ""
        text: root.glyph
        color: root.selected ? Commons.Color.accent : Commons.Color.menu.text
        font.family: Style.font.family
        font.pixelSize: Style.font.icon
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        text: root.label
        color: Commons.Color.menu.text
        font.family: Style.font.family
        font.pixelSize: root.isSeparator ? Style.font.title : Style.font.body
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        visible: !root.active
        text: "\uf070"
        color: Qt.darker(Commons.Color.menu.text, 1.25)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        anchors.verticalCenter: parent.verticalCenter
      }
    }
  }

  // Arrasto feito à mão: a peça segue o ponteiro e, ao soltar, o lugar é
  // calculado pela posição no Flow.
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: mouse.drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    preventStealing: true
    drag.target: dragProxy
    drag.threshold: Style.space(6)

    onClicked: { root.forceActiveFocus(Qt.MouseFocusReason); root.clicked() }
    onReleased: {
      var moved = Math.abs(dragProxy.x) > 1 || Math.abs(dragProxy.y) > 1
      var target = moved ? root.targetSlot() : root.slotIndex
      root.resetDrag()
      if (moved && target !== root.slotIndex && target !== root.slotIndex + 1) root.dropped(target)
    }
    onCanceled: root.resetDrag()
  }

  function resetDrag() {
    dragProxy.x = 0
    dragProxy.y = 0
  }

  // Qual posição na ordem fica sob o centro da peça arrastada.
  function targetSlot() {
    if (!dragHost) return slotIndex
    var cx = root.x + dragProxy.x + root.width / 2
    var cy = root.y + dragProxy.y + root.height / 2
    var kids = dragHost.children
    var best = 0
    for (var i = 0; i < kids.length; i++) {
      var k = kids[i]
      if (k === root || k.slotIndex === undefined || k.slotIndex < 0) continue
      var sameRow = cy >= k.y - k.height / 2 && cy <= k.y + k.height * 1.5
      if (k.y + k.height < cy || (sameRow && k.x + k.width / 2 < cx)) best = Math.max(best, k.slotIndex + 1)
    }
    return best
  }
}
