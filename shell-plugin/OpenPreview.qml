import QtQuick
import qs.Commons
import qs.Commons as Commons

// Miniatura de como o painel abre a partir da pílula. Repete quando é o
// estilo escolhido.
Item {
  id: root

  property string style: "below"
  property bool active: false
  property real p: 0

  SequentialAnimation on p {
    running: root.active && !Style.reduceMotion
    loops: Animation.Infinite
    NumberAnimation { from: 0; to: 1; duration: Style.duration(520); easing.type: Easing.OutCubic }
    PauseAnimation { duration: Style.duration(900) }
    NumberAnimation { from: 1; to: 0; duration: Style.duration(320); easing.type: Easing.OutCubic }
    PauseAnimation { duration: Style.duration(400) }
  }
  onActiveChanged: if (!active || Style.reduceMotion) p = 1

  readonly property color tint: active ? Commons.Color.accent : Commons.Color.menu.text

  // A faixa da barra no topo.
  Rectangle { width: parent.width; height: 6; color: Util.alpha(root.tint, 0.18); radius: 2 }

  // A pílula na barra (some no estilo que cobre a barra).
  Rectangle {
    id: pill
    width: 34; height: 6; radius: 3
    anchors.horizontalCenter: parent.horizontalCenter
    color: root.tint
    opacity: root.style === "morph" ? 1 - root.p : 1
  }

  // O painel.
  Rectangle {
    readonly property real fromW: pill.width
    readonly property real toW: root.width * 0.8
    width: root.style === "below" ? toW * (0.94 + 0.06 * root.p) : fromW + (toW - fromW) * root.p
    height: root.style === "below" ? 4 + 30 * root.p : 6 + 30 * root.p
    radius: 5
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.style === "morph" ? 0 : 9
    color: Util.alpha(root.tint, root.active ? 0.85 : 0.5)
    opacity: root.style === "below" ? root.p : 1
  }
}
