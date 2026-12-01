import QtQuick
import QtQuick.Controls as QQC

// Interactive button inside the bar pill. Registers with Omarchy's Bar click
// target coordinator so Bar.qml's overlay MouseArea dispatches LeftButton
// presses directly here via triggerPress() without propagating clicks down to
// the pill's background MouseArea (which opens the expanded panel).
QQC.AbstractButton {
  id: root
  property var bar: null
  property bool preview: false
  property bool interactive: enabled && visible && !preview
  property bool pressable: interactive
  property bool concealed: false
  property int heldButtons: Qt.NoButton
  property var registeredBar: null

  readonly property bool pointerHovered: hoverProbe.hovered
  readonly property bool visuallyDown: down || (heldButtons & Qt.LeftButton) !== 0

  function triggerPress(button) {
    if (!interactive) return
    if (button === Qt.LeftButton || button === undefined) root.clicked()
  }

  function syncBarRegistration() {
    var targetBar = root.interactive ? root.bar : null
    if (registeredBar === targetBar) return
    if (registeredBar && typeof registeredBar.unregisterClickTarget === "function") {
      registeredBar.unregisterClickTarget(root)
    }
    registeredBar = targetBar
    if (registeredBar && typeof registeredBar.registerClickTarget === "function") {
      registeredBar.registerClickTarget(root)
    }
  }

  onBarChanged: syncBarRegistration()
  onInteractiveChanged: syncBarRegistration()
  onPreviewChanged: syncBarRegistration()
  Component.onCompleted: syncBarRegistration()
  Component.onDestruction: {
    if (registeredBar && typeof registeredBar.unregisterClickTarget === "function") {
      registeredBar.unregisterClickTarget(root)
    }
    registeredBar = null
  }

  HoverHandler {
    id: hoverProbe
    enabled: root.interactive
  }

  // Fallback for standalone QML test windows where Bar.qml's modulePointer is
  // absent; consumes LeftButton so a background MouseArea never fires too.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton
    enabled: root.interactive && (!root.bar || typeof root.bar.registerClickTarget !== "function")
    onClicked: function(mouse) {
      mouse.accepted = true
      root.clicked()
    }
  }
}
