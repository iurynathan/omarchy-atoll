import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island

ShellRoot {
  id: test
  readonly property bool offline: Quickshell.env("ISLAND_WEATHER_CASE") === "offline"

  QtObject {
    id: config
    property string units: "celsius"
    property string cityName: "Sample City"
    function value(key, fallback) {
      if (key === "city") return { name: cityName, latitude: 1, longitude: 2 }
      return key === "units" ? units : fallback
    }
  }

  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }

  Island.IslandWeather {
    id: weather
    store: config
    function fetch(url, done) {
      if (test.offline) { error = "Offline"; return }
      const current = new Date()
      const hour = Math.floor(current.getTime() / 3600000) * 3600000
      const stamps = [0, 1, 2].map(i => new Date(hour + i * 3600000).toISOString().slice(0, 16))
      done({
        current: { temperature_2m: 23, weather_code: 2, time: current.toISOString().slice(0, 16) },
        utc_offset_seconds: 0,
        hourly: { time: stamps, temperature_2m: [23, 24, 25], precipitation_probability: [0, 10, 20] }
      })
    }
  }

  QtObject {
    id: theme
    property color foreground: "#d5d8e2"
    property color accent: "#a8bef2"
    property string family: "monospace"
  }

  PanelWindow {
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; left: true }
    margins { left: 450; top: 70 }
    implicitWidth: 480
    implicitHeight: 145
    color: "#191a24"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    Island.WeatherSummary {
      id: summary
      anchors.centerIn: parent
      width: parent.width - 24
      store: config
      weather: weather
      theme: theme
      strings: strings
      now: new Date()
      showHours: true
    }
  }

  Timer {
    interval: 1500
    running: true
    onTriggered: {
      if (!weather.report || weather.report.temperature !== 23
          || weather.stale !== test.offline || weather.restored !== test.offline)
        throw new Error("Incorrect restored forecast")
      summary.now = new Date(Date.now() + 3600000)
      if (summary.futureHours.length !== 1) throw new Error("Past forecast hours remained visible")
      if (test.offline) {
        config.units = "fahrenheit"
        weather.refresh()
        if (weather.report) throw new Error("Used cache for wrong units")
        config.units = "celsius"
        config.cityName = "Other City"
        weather.refresh()
        if (weather.report) throw new Error("Used cache for wrong city")
      }
      console.log("ISLAND_WEATHER_OK")
      Qt.quit()
    }
  }
}
