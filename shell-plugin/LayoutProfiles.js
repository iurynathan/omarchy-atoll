.pragma library
.import "BarLayout.js" as Layout
.import "PieceOptions.js" as Options

var version = 1
var limit = 12
var colorKeys = ["bg_color", "text_color", "accent_color"]
var booleanKeys = ["bg_color_override", "text_color_override", "accent_color_override", "border", "accent_auto"]

function nameOf(value) {
  return typeof value === "string" && !/[\x00-\x1f\x7f]/.test(value) ? value.trim().slice(0, 48) : ""
}

function settings(source, fromCurrent) {
  if (!source || typeof source !== "object" || Array.isArray(source)) return null
  var items = fromCurrent ? Layout.current(source) : source.bar_layout
  if (!Array.isArray(items) || items.length<1 || items.length>64 || items.some(item =>
      !item || !Layout.ITEMS.concat(["separator"]).includes(item.id) || typeof item.enabled!=="boolean"))
    return null
  var result = {
    bar_layout: items.map(item => {
      var clean = {id:item.id, enabled:item.enabled}
      if (item.id==="separator")
        clean.text = typeof item.text==="string" && item.text.length<=32 && !/[\x00-\x1f\x7f]/.test(item.text) ? item.text : "·"
      for (var key of Options.keys)
        if (Options.valid(key,item[key])) clean[key]=item[key]
      return clean
    }),
    bar_spacing: Options.spacing(source.bar_spacing),
    font_size: Number.isInteger(source.font_size) && source.font_size>=8 && source.font_size<=24 ? source.font_size : 12,
    font_mode: ["current","omarchy","custom"].includes(source.font_mode) ? source.font_mode : "omarchy",
    font_family: Options.valid("font_family",source.font_family) ? source.font_family : "Sans"
  }
  for (var color of colorKeys) result[color] = Options.validColor(source[color]) ? source[color] : ""
  for (var key of booleanKeys) result[key] = typeof source[key]==="boolean" ? source[key] : key==="border" || key==="accent_auto"
  return result
}

function profile(source) {
  var name = source && nameOf(source.name), values = name ? settings(source.settings,false) : null
  return values ? {name:name, settings:values} : null
}

function list(source) {
  if (!Array.isArray(source)) return []
  var seen = new Set()
  return source.slice(0,limit).map(profile).filter(item => {
    if (!item || seen.has(item.name)) return false
    seen.add(item.name)
    return true
  })
}

function serialize(item) {
  return JSON.stringify({kind:"atoll-layout", version:version, profile:item},null,2)+"\n"
}

function parse(text) {
  if (typeof text !== "string" || text.length>65536) return null
  try {
    var file=JSON.parse(text)
    return file && (file.kind==="atoll-layout"||file.kind==="omarchy-island-layout") && file.version===version ? profile(file.profile) : null
  } catch (error) { return null }
}
