.pragma library

var HEADER_COMMENT = "-- omarchy-island: replace stock Calendar and World clock bar shortcuts."
var AGENDA_CMD = "omarchy-shell island toggle agenda"
var WORLD_CMD = "omarchy-shell island toggle world"
var AGENDA_LINE = 'o.rebind("SUPER + CTRL + ALT + D", "Calendar", "omarchy-shell island toggle agenda")'
var WORLD_LINE = 'o.rebind("SUPER + CTRL + ALT + E", "World clock", "omarchy-shell island toggle world")'
var STOCK_DUPLICATES = ["omarchy.clock", "omarchy.weather", "omarchy.elsewhen"]

function isActiveShortcutLine(line, cmd) {
  const trimmed = String(line || "").trim()
  if (!trimmed || trimmed.startsWith("--")) return false
  return trimmed.indexOf(cmd) >= 0
}

function hasIslandShortcuts(raw) {
  const lines = String(raw || "").split(/\r?\n/)
  const hasAgenda = lines.some(line => isActiveShortcutLine(line, AGENDA_CMD))
  const hasWorld = lines.some(line => isActiveShortcutLine(line, WORLD_CMD))
  return hasAgenda && hasWorld
}

function isManagedLine(line) {
  const trimmed = String(line || "").trim()
  if (trimmed === HEADER_COMMENT) return true
  if (!trimmed.startsWith("--") && (trimmed.indexOf(AGENDA_CMD) >= 0 || trimmed.indexOf(WORLD_CMD) >= 0)) {
    return true
  }
  return false
}

function updateBindingsLua(raw, enable) {
  const source = String(raw || "")
  const hadTrailingNewline = source.length === 0 || source.endsWith("\n")
  const lines = source.length === 0 ? [] : source.replace(/\r\n/g, "\n").split("\n")
  if (lines.length > 0 && lines[lines.length - 1] === "" && hadTrailingNewline) {
    lines.pop()
  }
  const kept = lines.filter(line => !isManagedLine(line))
  if (enable === true) {
    kept.push(HEADER_COMMENT)
    kept.push(AGENDA_LINE)
    kept.push(WORLD_LINE)
  }
  if (kept.length === 0) return ""
  return kept.join("\n") + "\n"
}

function parseLayout(raw) {
  if (typeof raw !== "string" || !raw.trim() || raw.length > 262144) return null
  try {
    const data = JSON.parse(raw)
    if (!data || typeof data !== "object" || Array.isArray(data)) return null
    const layout = data.bar && typeof data.bar === "object" && !Array.isArray(data.bar) ? data.bar.layout : null
    if (!layout || typeof layout !== "object" || Array.isArray(layout)) return null
    return layout
  } catch (e) {
    return null
  }
}

function sectionIds(layout, section) {
  const list = layout && Array.isArray(layout[section]) ? layout[section] : []
  return list.map(entry => (entry && typeof entry.id === "string" ? entry.id : "")).filter(Boolean)
}

function barStatus(userShellRaw, defaultShellRaw, pluginId) {
  const targetPlugin = String(pluginId || "iurynathan.island-settings")
  const layout = parseLayout(userShellRaw) || parseLayout(defaultShellRaw)
  if (!layout) {
    return { hasDuplicates: false, islandInCenter: false, canCenterCleanly: false }
  }
  const centerIds = sectionIds(layout, "center")
  const aroundIds = sectionIds(layout, "centerBegin").concat(centerIds, sectionIds(layout, "centerEnd"))
  const hasDuplicates = aroundIds.some(id => STOCK_DUPLICATES.includes(id))
  const islandInCenter = centerIds.includes(targetPlugin)
  return {
    hasDuplicates: hasDuplicates,
    islandInCenter: islandInCenter,
    canCenterCleanly: hasDuplicates || !islandInCenter
  }
}
