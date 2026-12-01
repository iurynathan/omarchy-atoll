import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island

ShellRoot {
  PanelWindow {
    id: window
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; left: true }
    margins { left: 1200; top: 100 }
    implicitWidth: 380
    implicitHeight: 470
    color: "#1a1b26"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    QtObject {
      id: store
      property string saved: ""
      function value(key, fallback) { return "rgba(26,27,38,0.8)" }
      function set(key, value) { saved = value }
    }
    QtObject {
      id: strings
      function t(key) { return key.replace("color.", "") }
    }

    Island.ColorField {
      id: field
      x: 180; y: 10
      store: store
      strings: strings
      configKey: "test"
      Component.onCompleted: Qt.callLater(function () { field.clicked() })
    }

    function find(item, name, seen) {
      seen = seen || []
      if (!item || seen.indexOf(item) >= 0) return null
      seen.push(item)
      if (item.objectName === name) return item
      const children = Array.from(item.data || item.children || [])
      if (item.contentItem) children.push(item.contentItem)
      for (let i = 0; i < children.length; i++) {
        const result = find(children[i], name, seen)
        if (result) return result
      }
      return null
    }

    Timer {
      interval: 250
      running: true
      onTriggered: {
        const input = window.find(field, "colorHex")
        if (!input) throw new Error("Hex input missing")
        input.text = "#GG0000"
        input.textEdited()
        Qt.callLater(function () {
          const apply = window.find(field, "colorApply")
          if (apply.enabled) throw new Error("Invalid hex accepted")
          input.text = "#44AA88"
          input.textEdited()
          field.opacityValue = 0.42
        })
      }
    }

    Timer {
      interval: 600
      running: true
      onTriggered: {
        if (field.hex(field.draft) !== "#44aa88") throw new Error("Hex did not update HSV")
        window.find(field, "colorApply").clicked()
        if (store.saved !== "rgba(68,170,136,0.42)")
          throw new Error("RGBA persistence failed: " + store.saved)
        field.clicked()
        field.setDraft(field.readColor("#ff0000"))
        window.find(field, "colorCancel").clicked()
        if (store.saved !== "rgba(68,170,136,0.42)")
          throw new Error("Cancel modified config")
        console.log("ISLAND_COLORS_OK")
        Qt.quit()
      }
    }
  }
}
