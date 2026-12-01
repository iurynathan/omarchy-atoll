.pragma library

// Migra as opções antigas preservando as preferências anteriores.
var ITEMS = ["art", "title", "artist", "controls", "time", "clock",
             "date", "weather", "eq", "volume"]

function migrate(values) {
  values = values || {}
  function choice(key, options, fallback) {
    var v = values[key]
    return options.indexOf(v) >= 0 ? v : fallback
  }
  var art = choice("bar_art_pos", ["left", "right", "off"], "left")
  var text = choice("bar_track_mode", ["off", "title", "artist", "both"], "off")
  var textPos = choice("bar_track_pos", ["before_art", "after_art", "right"], "after_art")
  var controls = choice("bar_controls_pos", ["off", "left_before_art", "left_after_art", "right"], "off")
  var order = []
  function addText() { order.push("title", "artist") }
  function addControls() { order.push("controls") }
  if (controls === "left_before_art") addControls()
  if (textPos === "before_art") addText()
  if (art === "left") order.push("art")
  if (controls === "left_after_art") addControls()
  if (textPos === "after_art") addText()
  order.push("clock", "date", "weather", "volume")
  if (textPos === "right") addText()
  if (controls === "right") addControls()
  if (art === "right") order.push("art")
  order.push("eq")
  for (var i = 0; i < ITEMS.length; i++)
    if (order.indexOf(ITEMS[i]) < 0) order.push(ITEMS[i])
  var enabled = {
    art: art !== "off",
    title: text === "title" || text === "both",
    artist: text === "artist" || text === "both",
    controls: controls !== "off",
    time: false,
    date: typeof values.show_date === "boolean" ? values.show_date : true,
    weather: typeof values.show_weather === "boolean" ? values.show_weather : true
  }
  var layout = []
  for (var j = 0; j < order.length; j++) {
    var key = order[j]
    if (key === "artist" && text === "both") layout.push({ id: "separator", enabled: true, text: "·" })
    layout.push({ id: key, enabled: enabled[key] !== undefined ? enabled[key] : true })
  }
  return layout
}

// Os antigos anterior / reproduzir / próxima viram um item só, como na ilha.
var LEGACY = ["previous", "play", "next"]
function normalize(layout) {
  // OAuth remoto está no backlog; não reescrever o arquivo salvo ao ler.
  layout = layout.filter(function(item) { return item.id !== "device" })
  var hasLegacy = false, hasControls = false, anyOn = false
  for (var i = 0; i < layout.length; i++) {
    if (LEGACY.indexOf(layout[i].id) >= 0) { hasLegacy = true; anyOn = anyOn || layout[i].enabled === true }
    if (layout[i].id === "controls") hasControls = true
  }
  if (!hasLegacy) return layout
  var out = []
  for (var j = 0; j < layout.length; j++) {
    if (LEGACY.indexOf(layout[j].id) < 0) { out.push(layout[j]); continue }
    if (!hasControls) { hasControls = true; out.push({ id: "controls", enabled: anyOn }) }
  }
  return out
}

// Layout salvo ou, sem ele, o mesmo que a ilha está mostrando.
function current(data) {
  var layout = data.bar_layout
  if (!Array.isArray(layout) || layout.length > 64 || layout.some(function(item) { return !item || typeof item.id !== "string" || typeof item.enabled !== "boolean" })) return migrate(data)
  return normalize(layout)
}
