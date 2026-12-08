import QtQuick
import Quickshell
import "../../shell-plugin" as Island

ShellRoot {
  Island.ConfigStore { id: config }
  Island.AgendaService { id: agenda; store: config }

  property int added: 0
  property bool checked: false

  Timer {
    interval: 100
    running: true
    repeat: true
    onTriggered: {
      if (!config.loaded || !agenda.ready || agenda.pending) return
      if (!checked) {
        if (agenda.sources.length !== 1 || !agenda.sources[0].connected || agenda.sources[0].sourceId !== "ical-url")
          throw new Error("Legacy connection missing")
        if (agenda.addSource("Duplicate", "", "https://example.invalid/legacy") !== "agenda.duplicate")
          throw new Error("Duplicate URL accepted")
        checked = true
      }
      if (added < 9) {
        const url = "https://example.invalid/" + (added === 8 ? "broken" : String(added))
        if (agenda.addSource("Source " + added, "Account " + added, url) !== "")
          throw new Error("Add failed")
        added++
        return
      }
      // busy não conta os 250 ms do refreshLater antes do curl: espera cada
      // fonte conectada sair de loading (pronta ou com erro final).
      if (agenda.busy || agenda.sources.length !== 10 || agenda.sources.some(source => source.connected && source.status === "loading")) return
      if (agenda.events.length !== 360 || agenda.canAdd)
        throw new Error("Source failure or slot limit blocked good feeds")
      if (agenda.sources[9].status !== "fetch-error")
        throw new Error("Independent error missing")
      if (agenda.events[0].reminderId !== agenda.events[1].reminderId || agenda.events[0].id === agenda.events[1].id)
        throw new Error("Duplicate reminder identity failed")
      if (!agenda.events[0].description.text.includes("<img"))
        throw new Error("Plain-text description lost")
      const source = agenda.sources[1]
      agenda.updateSource(source.sourceId, { reminders: false, color: "#2288cc" })
      if (agenda.events.filter(event => event.sourceId === source.sourceId).some(event => event.reminders))
        throw new Error("Reminder toggle failed")
      config.flush()
      stop()
      done.start()
    }
  }

  Timer {
    id: done
    interval: 150
    onTriggered: {
      console.log("ISLAND_SOURCES_OK")
      Qt.quit()
    }
  }
}
