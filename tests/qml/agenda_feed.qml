import QtQuick
import Quickshell
import "../../shell-plugin" as Island

ShellRoot {
  property int stage: 0
  property real successfulSync: 0
  property int failures: 0
  property bool busyChecked: false

  QtObject {
    id: config
    function value(key, fallback) { return fallback }
  }

  Island.AgendaFeed {
    id: agenda
    store: config
    retryInterval: 300
    onStatusChanged: {
      if (status === "loading" && stage === 4 && !busyChecked) {
        // Ao reconectar, o link foi gravado e o download só começa 250 ms depois:
        // nesse intervalo a fonte já está ocupada.
        busyChecked = true
        Qt.callLater(function () {
          if (!agenda.busy) throw new Error("Feed looked idle before the download started")
        })
      } else if (status === "ready") {
        const expectedMs = Number(Quickshell.env("ISLAND_TEST_EXPECTED")) * 1000
        if (events.length !== 1 || Math.abs(events[0].start - expectedMs) > 1000)
          throw new Error("Event/timezone verification failed")
        if (stage === 0) {
          stage = 1
          const next = new Date()
          next.setMonth(next.getMonth() + 1)
          agenda.setMonth(next.getFullYear(), next.getMonth())
        } else if (stage === 2) {
          // Two failed downloads in a row, then the short retry recovers on its own.
          if (failures !== 2 || stale || refreshError !== "" || lastUpdated.getTime() <= successfulSync)
            throw new Error("Automatic retry did not recover the feed")
          stage = 3
          Qt.callLater(function () {
            if (!agenda.disconnectCalendar()) throw new Error("Disconnect failed")
          })
        } else if (stage === 4) {
          console.log("ISLAND_AGENDA_RUNTIME_OK")
          Qt.quit()
        }
      } else if (status === "fetch-error" && stage === 2) {
        if (!stale || events.length !== 1 || lastUpdated.getTime() !== successfulSync)
          throw new Error("Failed refresh lost usable cached events or the last success")
        failures++
      } else if (status === "disconnected" && stage === 3) {
        stage = 4
        Qt.callLater(function () {
          if (!agenda.connectCalendar("https://example.invalid/calendar.ics"))
            throw new Error("Connect failed")
        })
      }
    }
  }

  Timer {
    interval: 100
    running: true
    repeat: true
    onTriggered: {
      if (stage === 1 && !agenda.busy && agenda.calendarEvents.some(e => e.title === "Next month fixture")) {
        // The near-term fixture ends two hours from now, so close to midnight on
        // the last day of a month it also overlaps the next month: count only
        // the fixture that belongs to the month being viewed.
        if (agenda.events.length !== 1 || agenda.calendarEvents.filter(e => e.title === "Next month fixture").length !== 1)
          throw new Error("Month view changed reminder window")
        successfulSync = agenda.lastUpdated.getTime()
        stage = 2
        agenda.refresh()
      }
    }
  }

  Timer {
    interval: 14000
    running: true
    onTriggered: {
      console.error("ISLAND_AGENDA_RUNTIME_TIMEOUT")
      Qt.quit()
    }
  }
}
