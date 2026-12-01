import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island
import "../../shell-plugin/WeatherLocations.js" as Locations

ShellRoot {
  Island.ConfigStore { id: store }
  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }

  PanelWindow {
    id: panel
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; left: true }
    margins { left: 450; top: 70 }
    implicitWidth: 590
    implicitHeight: 490
    color: "#191a24"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    Island.WorldCitiesEditor {
      id: editor
      store: store
      strings: strings
      x: 16; y: 16
      width: parent.width - 32
    }
  }

  function find(item, predicate) {
    if (predicate(item)) return item
    for (const child of item.children || []) {
      const found = find(child, predicate)
      if (found) return found
    }
    return null
  }

  Timer {
    interval: 350
    running: true
    onTriggered: {
      if (editor.cities.length !== 1 || editor.cities[0].name !== "London")
        throw new Error("Legacy city lost")
      editor.begin(-1)
    }
  }

  Timer {
    interval: 550
    running: true
    onTriggered: {
      const input = find(editor, item => item.objectName === "islandWorldCitySearch")
      const search = find(editor, item => item.requireZone === true)
      if (!input || !search) throw new Error("Missing timezone search")
      input.text = "Tokyo"
      if (Quickshell.env("ISLAND_WORLD_LIVE")) search.search()
      else search.results = Locations.matches({
        results: [
          { name: "Tokyo", country: "Japan", latitude: 35, longitude: 139, timezone: "Asia/Tokyo" },
          { name: "Other", latitude: 45, longitude: 0, timezone: "../invalid" }
        ]
      }, 6, true)
    }
  }

  Timer {
    id: choose
    interval: 100
    running: true
    repeat: true
    onTriggered: {
      const search = find(editor, item => item.requireZone === true)
      if (!search || !search.results.length) return
      const option = find(search, item => item.modelData?.zone === "Asia/Tokyo" && typeof item.clicked === "function")
      if (!option) throw new Error("Missing Tokyo search result")
      option.clicked()
      stop()
      verify.start()
    }
  }

  Timer {
    id: verify
    interval: 1400
    onTriggered: {
      const preview = find(editor, item => item.zone === "Asia/Tokyo" && typeof item.time === "string")
      if (!preview || preview.time === "—" || !editor.canSave)
        throw new Error("Missing local time preview")
      editor.save()
      if (editor.cities.length !== 2 || editor.cities[1].zone !== "Asia/Tokyo")
        throw new Error("City not saved")
      editor.begin(1)
      const nameField = find(editor, item => item.placeholderText === "Display name")
      nameField.text = "Tokyo office"
      editor.save()
      if (editor.cities[1].name !== "Tokyo office") throw new Error("Rename failed")
      editor.begin(1)
      editor.choose({ name: "Paris", zone: "Europe/Paris" })
      editor.cancel()
      if (editor.cities[1].zone !== "Asia/Tokyo") throw new Error("Cancel changed the clock")
      find(editor, item => item.objectName === "cityRemove0").clicked()
      if (editor.cities.length !== 2) throw new Error("Remove applied on the first click")
      find(editor, item => item.objectName === "cityRemove0").clicked()
      if (editor.cities.length !== 1 || editor.cities[0].name !== "Tokyo office")
        throw new Error("Wrong clock removed")
      store.flush()
      console.log("ISLAND_WORLD_EDITOR_OK")
      done.start()
    }
  }

  Timer {
    id: done
    interval: 250
    onTriggered: Qt.quit()
  }
}
