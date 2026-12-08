import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island

// Simulador do Mundo: o fuso vem do instante simulado, não do atual.
// 29/03/2026 01:00 UTC Londres troca GMT (+0) por BST (+1).
ShellRoot {
  readonly property real afterChange: Date.UTC(2026, 2, 29, 2, 45)
  readonly property real beforeChange: Date.UTC(2026, 2, 29, 0, 30)
  function shiftTo(epochMs) { return Math.round((epochMs - Date.now()) / 60000) }
  // Falha sem o marcador de sucesso: um throw num Timer só vira aviso no log.
  function fail(message) {
    console.log("WORLD_CLOCK_FAIL " + message)
    Qt.quit()
  }

  PanelWindow {
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; left: true }
    margins { left: 450; top: 70 }
    implicitWidth: 420
    implicitHeight: 240
    color: "#191a24"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    Column {
      width: 400
      Island.WorldClock { id: london; width: parent.width; city: "London"; zone: "Europe/London"; localLabel: "Local" }
      Island.WorldClock { id: kolkata; width: parent.width; city: "Kolkata"; zone: "Asia/Kolkata"; localLabel: "Local" }
      Island.WorldClock { id: tokyo; width: parent.width; city: "Tokyo"; zone: "Asia/Tokyo"; localLabel: "Local" }
    }
  }

  Timer {
    interval: 100
    running: true
    onTriggered: {
      london.active = true
      kolkata.active = true
      tokyo.active = true
      ready.start()
    }
  }

  Timer {
    id: ready
    interval: 100
    repeat: true
    property int tries: 0
    onTriggered: {
      if (++tries > 40) { stop(); fail("offsets never loaded"); return }
      if (london.zoneOffsetMinutes === null || kolkata.zoneOffsetMinutes === null || tokyo.zoneOffsetMinutes !== 540) return
      stop()
      moves.start()
    }
  }

  // Vários passos seguidos do controle: uma única consulta quando ele para.
  Timer {
    id: moves
    interval: 80
    repeat: true
    property int step: 0
    onTriggered: {
      step++
      london.offsetMinutesShift = shiftTo(afterChange) - (3 - step) * 30
      if (step < 3) return
      stop()
      kolkata.offsetMinutesShift = shiftTo(afterChange)
      checkAfter.start()
    }
  }

  Timer {
    id: checkAfter
    interval: 1200
    onTriggered: {
      if (london.zoneOffsetMinutes !== 60 || london.computed.hour !== 3)
        return fail("London after the change: offset " + london.zoneOffsetMinutes + ", " + london.time)
      if (london.relativeLabel !== "-1h") return fail("London relative label " + london.relativeLabel)
      if (kolkata.zoneOffsetMinutes !== 330 || kolkata.computed.hour !== 8)
        return fail("Kolkata: offset " + kolkata.zoneOffsetMinutes + ", " + kolkata.time)
      if (tokyo.zoneOffsetMinutes !== 540) return fail("Tokyo offset " + tokyo.zoneOffsetMinutes)
      london.offsetMinutesShift = shiftTo(beforeChange)
      checkBefore.start()
    }
  }

  Timer {
    id: checkBefore
    interval: 1200
    onTriggered: {
      if (london.zoneOffsetMinutes !== 0 || london.computed.hour !== 0)
        return fail("London before the change: offset " + london.zoneOffsetMinutes + ", " + london.time)
      if (london.relativeLabel !== "-1h") return fail("London relative label " + london.relativeLabel)
      console.log("ISLAND_WORLD_CLOCK_OK")
      Qt.quit()
    }
  }
}
