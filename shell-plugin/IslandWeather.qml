import QtQuick
import Quickshell
import Quickshell.Io
import "IslandModel.js" as Model
import "WeatherLocations.js" as Locations

// Same providers and cadence as weather.py. No additional weather provider.
Item {
  id: root
  required property var store
  property bool active: true
  readonly property var citySetting: store.value("city", "")
  readonly property var selectedPlace: Locations.place(citySetting)
  readonly property string legacyCity: Locations.cleanName(citySetting)
  readonly property string locationKey: selectedPlace ? JSON.stringify(selectedPlace) : legacyCity
  readonly property string units: store.value("units", "celsius") === "fahrenheit" ? "fahrenheit" : "celsius"
  property var report: null
  property var coordinates: null
  property string locationLabel: ""
  property var request: null
  property int generation: 0
  property string error: ""
  property real fetchedAt: 0
  property bool restored: false
  property var cachedPoint: null
  property string pendingCache: ""
  readonly property string cacheDirectory: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/linux-island"
  readonly property bool busy: !!request || refreshDelay.running
  readonly property bool stale: !!report && (restored || error !== "")
  readonly property string label: report ? Model.weatherIcon(report.code, report.day) + " " + report.temperature + "°" : ""
  onLocationKeyChanged: reset()
  onUnitsChanged: reset()
  onActiveChanged: reset()
  Component.onCompleted: if (active) refreshDelay.restart()
  Component.onDestruction: if (request) request.abort()

  function reset() {
    generation++
    if (request) request.abort()
    request = null; timeout.stop(); retry.stop(); coordinates = null; report = null; locationLabel = ""; error = ""; fetchedAt = 0
    restored = false; cachedPoint = null
    refreshDelay.stop()
    if (active) refreshDelay.restart()
  }
  function fetch(url, done) {
    if (request) return
    var serial = generation
    var xhr = new XMLHttpRequest()
    request = xhr
    xhr.open("GET", url)
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE || serial !== root.generation) return
      root.request = null; timeout.stop()
      if (xhr.status !== 200 || xhr.responseText.length > 1048576) { root.error = "Weather request failed"; retry.restart(); return }
      try { done(JSON.parse(xhr.responseText)); } catch (e) { root.error = "Invalid weather response"; retry.restart() }
    }
    timeout.restart(); xhr.send()
  }
  function restoreReport() {
    if (report || !active) return
    try {
      const raw = forecastCache.text()
      if (!raw || raw.length > 1048576) return
      const entry = JSON.parse(raw)
      const age = Date.now() - entry.fetchedAt
      const point = Model.location(entry.point)
      if (entry.version !== 1 || entry.location !== locationKey || entry.units !== units ||
          !point || !Number.isFinite(entry.fetchedAt) || age < 0 || age >= 86400000) return
      if (coordinates && (point.latitude !== coordinates.latitude || point.longitude !== coordinates.longitude)) return
      const previous = Model.forecast(entry.data)
      if (!previous) return
      cachedPoint = point
      locationLabel = Locations.cleanName(entry.label)
      fetchedAt = entry.fetchedAt
      restored = true
      report = previous
    } catch (error) {
      // An unreadable cache can be replaced by the next successful forecast.
    }
  }

  function refresh() {
    if (!active || request) return
    restoreReport()
    if (coordinates) { forecast(); return }
    if (selectedPlace) {
      coordinates = selectedPlace
      locationLabel = Locations.label(selectedPlace)
      forecast()
    } else if (legacyCity) {
      fetch(Locations.searchUrl(legacyCity, 1, "en"), function(data) {
        var place = Locations.matches(data, 1)[0]
        if (!place) { root.error = "City not found"; retry.restart(); return }
        root.coordinates = place
        root.locationLabel = Locations.label(place)
        root.forecast()
      })
    } else {
      // Reuse the existing location cache before requesting IP geolocation.
      try {
        var data = JSON.parse(locationCache.text())
        if (Date.now() / 1000 - data.at < 21600) {
          coordinates = Model.location({latitude: data.lat, longitude: data.lon})
          if (coordinates) {
            locationLabel = Locations.cleanName(data.name)
            forecast()
            return
          }
        }
      } catch (error) {}
      fetch("https://ipwho.is/", function(data) {
        root.coordinates = data.success === true ? Model.location(data) : null
        if (!root.coordinates) { root.error = "Location unavailable"; retry.restart(); return }
        root.locationLabel = Locations.label({
          name: Locations.cleanName(data.city),
          admin1: Locations.cleanName(data.region),
          country: Locations.cleanName(data.country)
        })
        root.forecast()
      })
    }
  }
  function forecast() {
    if (restored && cachedPoint && (cachedPoint.latitude !== coordinates.latitude || cachedPoint.longitude !== coordinates.longitude)) {
      report = null
      fetchedAt = 0
      restored = false
    }
    fetch("https://api.open-meteo.com/v1/forecast?latitude=" + coordinates.latitude + "&longitude=" + coordinates.longitude + "&forecast_days=5&forecast_hours=7&timezone=auto&hourly=temperature_2m,precipitation_probability&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&current=temperature_2m,apparent_temperature,weather_code,is_day&temperature_unit=" + units, function(data) {
      var next = Model.forecast(data)
      if (next) {
        root.report = next
        root.fetchedAt = Date.now()
        root.error = ""
        root.restored = false
        retry.stop()
        root.pendingCache = JSON.stringify({version:1, location:root.locationKey, units:root.units,
          point:root.coordinates, label:root.locationLabel, fetchedAt:root.fetchedAt, data:data})
        cacheDirectoryProcess.running = true
      }
      else { root.error = "Invalid forecast"; retry.restart() }
    })
  }
  Timer { id: timeout; interval: 10000; onTriggered: { root.generation++; if (root.request) root.request.abort(); root.request = null; root.error = "Weather request timed out"; retry.restart() } }
  Timer { id: refreshDelay; interval: 100; onTriggered: root.refresh() }
  Timer { id: retry; interval: 60000; onTriggered: root.refresh() }
  Timer { interval: 900000; running: root.active; repeat: true; onTriggered: root.refresh() }
  Process {
    id: cacheDirectoryProcess
    command: ["mkdir", "-p", root.cacheDirectory]
    onExited: function(code) {
      if (code === 0 && root.pendingCache) forecastCache.setText(root.pendingCache)
      root.pendingCache = ""
    }
  }
  FileView {
    id: forecastCache
    path: root.cacheDirectory + "/forecast.json"
    blockLoading: true
    atomicWrites: true
    printErrors: false
  }
  FileView { id: locationCache; path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/linux-island/location.json"; blockLoading: true; printErrors: false }
}
