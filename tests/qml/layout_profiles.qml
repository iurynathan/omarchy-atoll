import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island

ShellRoot {
  readonly property string testDir: Quickshell.env("ISLAND_TEST_DIR")

  Island.ConfigStore { id: store }
  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }

  function find(item, name) {
    if (item.objectName === name) return item
    for (const child of item.children || []) {
      const found = find(child, name)
      if (found) return found
    }
    return null
  }

  PanelWindow {
    id: panel
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true }
    implicitWidth: 690
    implicitHeight: 240
    color: "#191a24"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    Island.ProfilesEditor {
      id: editor
      anchors.centerIn: parent
      width: parent.width - 32
      store: store
      strings: strings
      opened: true
    }
  }

  Timer {
    interval: 400
    running: true
    onTriggered: {
      store.update({
        bar_spacing: 12,
        city: "Personal place",
        agenda_sources: { test: "PRIVATE" },
        notif_dnd: true,
        bar_layout: [
          { id: "date", enabled: true, font_size: 15, color: "#113355" },
          { id: "clock", enabled: false }
        ]
      })
      find(editor, "islandProfileName").text = "Workday"
      editor.saveProfile()
      if (editor.profiles.length !== 1 || editor.selected !== "Workday")
        throw new Error("Profile not saved")
      const file = find(editor, "islandProfileFile")
      file.text = testDir + "/layout.json"
      editor.transfer("export")
    }
  }

  Timer {
    interval: 850
    running: true
    onTriggered: {
      if (editor.status !== "profiles.exported") throw new Error("Export failed: " + editor.status)
      editor.transfer("export")
    }
  }

  Timer {
    interval: 1100
    running: true
    onTriggered: {
      if (editor.status !== "profiles.exists") throw new Error("Existing file was not protected")
      store.update({ bar_spacing: 4, city: "Other city" })
      editor.transfer("import")
    }
  }

  Timer {
    interval: 1450
    running: true
    onTriggered: {
      if (editor.status !== "profiles.imported" || editor.selected !== "Workday (2)" || store.data.bar_spacing !== 4)
        throw new Error("Import failed or changed active preferences: " + editor.status)
      editor.applyProfile()
      if (store.data.city !== "Other city" || store.data.notif_dnd !== true
          || store.data.bar_spacing !== 12 || store.data.bar_layout[0].font_size !== 15)
        throw new Error("Profile applied unrelated settings or lost bar preferences")
      find(editor, "islandProfileFile").text = testDir + "/invalid.json"
      editor.transfer("import")
    }
  }

  Timer {
    interval: 1800
    running: true
    onTriggered: {
      if (editor.status !== "profiles.invalid" || editor.profiles.length !== 2)
        throw new Error("Invalid profile accepted")
      editor.removeProfile()
      if (editor.profiles.length !== 2) throw new Error("Deletion was not confirmed")
      editor.removeProfile()
      if (editor.profiles.length !== 1) throw new Error("Deletion failed")
      store.flush()
      done.start()
    }
  }

  Timer {
    id: done
    interval: 150
    onTriggered: {
      console.log("ISLAND_PROFILES_OK")
      Qt.quit()
    }
  }
}
