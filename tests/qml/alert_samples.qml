import QtQuick
import Quickshell
import "../../shell-plugin" as Island

ShellRoot {
  Island.Services { id: services }
  Island.ConfigStore { id: control }
  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }

  function find(item, name) {
    if (item.objectName === name) return item
    for (const child of (item.children || [])) {
      const found = find(child, name)
      if (found) return found
    }
    return null
  }

  property string initialWater: ""

  Item {
    width: 960
    Island.AlertTest { id: row; kind: "water"; services: services; strings: strings }
  }

  Timer {
    interval: 600
    running: true
    onTriggered: {
      initialWater = JSON.stringify(services.water.state)
      if (services.agenda.events.length) throw new Error("Expected no calendar")
      for (const kind of ["notification", "water", "agenda"]) {
        if (services.testAlert(kind) !== "test.shown" || services.alert.kind !== kind)
          throw new Error("Disabled sample failed: " + kind)
      }
      if (services.testAlert("invalid") !== "test.unavailable") throw new Error("Invalid kind")
      const show = find(row, "alertTest.water")
      const audio = find(row, "soundTest.water")
      if (!show || !audio) throw new Error("Test buttons missing")
      show.clicked()
      if (row.result !== "test.shown" || services.alert.kind !== "water")
        throw new Error("Test button not wired")
      audio.clicked()
      if (row.result !== "test.played")
        throw new Error("Sound button should work while disabled")
      control.set("notif_dnd", true)
    }
  }

  Timer {
    interval: 1200
    running: true
    onTriggered: {
      if (!services.doNotDisturb || services.alert !== null || services.testNotice !== null)
        throw new Error("DND should clear samples")
      if (services.testAlert("water") !== "test.dnd" || services.testSound("agenda") !== "test.dnd")
        throw new Error("DND must block tests")
      control.set("notif_dnd", false)
      control.set("notif_show_body", false)
    }
  }

  Timer {
    interval: 1800
    running: true
    onTriggered: {
      if (services.testNotice !== null) throw new Error("Sample must not replay after DND")
      services.testAlert("notification")
      if (services.alert.body !== "") throw new Error("Body setting ignored")
    }
  }

  Timer {
    interval: 2200
    running: true
    onTriggered: {
      if (services.testSound("agenda") !== "test.played")
        throw new Error("Failed to start error test")
    }
  }

  Timer {
    interval: 2800
    running: true
    onTriggered: {
      if (!services.soundTestFailed || services.soundTestKind !== "agenda")
        throw new Error("Sound failure not reported")
    }
  }

  Timer {
    interval: 4200
    running: true
    onTriggered: {
      if (services.testNotice !== null) throw new Error("Sample expiry failed")
      if (JSON.stringify(services.water.state) !== initialWater || services.agenda.events.length)
        throw new Error("Sample changed data")
      services.setQuietMode("30")
      if (services.quietMode !== "30" || !services.doNotDisturb || services.testAlert("agenda") !== "test.dnd")
        throw new Error("Timed quiet did not suppress alerts")
      if (!/^\d{2}:\d{2}$/.test(services.dndEndTime))
        throw new Error("Missing 24-hour DND end time")
      services.settingsStore.set("clock_24h", false)
      if (!/^\d{1,2}:\d{2} (AM|PM)$/.test(services.dndEndTime))
        throw new Error("DND end time ignored the 12-hour clock preference")
      services.quiet = true
      services.now = new Date(services.dndUntil + 1)
      if (services.quietMode !== "off" || !services.doNotDisturb || services.dndEndTime)
        throw new Error("Expiry overrode system DND")
      services.quiet = false
      if (services.doNotDisturb) throw new Error("Timed island quiet did not expire")
      services.setQuietMode("manual")
      if (!services.doNotDisturb || services.quietMode !== "manual" || services.dndEndTime)
        throw new Error("Manual quiet failed")
      services.setQuietMode("off")
      if (services.doNotDisturb) throw new Error("Quiet did not turn off")
      console.log("ISLAND_ALERT_TESTS_OK")
      Qt.quit()
    }
  }
}
