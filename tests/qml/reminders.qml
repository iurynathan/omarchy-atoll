import QtQuick
import Quickshell
import "../../shell-plugin" as Island

ShellRoot {
  readonly property bool quietMode: Quickshell.env("ISLAND_QUIET") === "true"

  Island.Services {
    id: services
    sessionStart: Date.now() / 1000 - 600
  }

  Timer {
    interval: 2600
    running: true
    onTriggered: {
      if (quietMode) {
        if (!services.waterAlert || services.alert !== null)
          throw new Error("DND verification failed")
      } else {
        if (services.waterAlert || services.water.state.snooze_until < Date.now() / 1000 + 500)
          throw new Error("Snooze verification failed")
      }
      console.log("ISLAND_REMINDER_RUNTIME_OK")
      Qt.quit()
    }
  }
}
