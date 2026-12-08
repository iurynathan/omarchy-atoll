.pragma library

function ignored(player, names) {
  if (!player) return true
  var identity = String(player.identity || player.desktopEntry || "").toLowerCase()
  return String(names || "").split(",").some(function(name) {
    return name.trim() !== "" && identity.indexOf(name.trim().toLowerCase()) >= 0
  })
}
function automaticPlayer(players) {
  return players.find(player => player.isPlaying)
    || players.find(player => player.trackTitle || player.trackArtist)
    || players[0] || null
}
function duration(seconds) {
  var value = Math.max(0, Math.floor(Number(seconds) || 0))
  return Math.floor(value / 60) + ":" + ("0" + value % 60).slice(-2)
}
function trackTime(position, length, mode) {
  if (mode === "off") return ""
  var remaining = mode === "remaining" || mode === "remaining_total"
  var text = (remaining ? "-" : "") + duration(remaining ? Math.max(0, length - position) : position)
  return text + (mode === "elapsed_total" || mode === "remaining_total" ? " / " + duration(length) : "")
}
function visibleLayout(layout, available) {
  if (!Array.isArray(layout) || layout.length > 64) return []
  var out = [], separator = null, seen = {}
  for (var i = 0; i < layout.length; i++) {
    var item = layout[i]
    if (!item || item.enabled !== true || typeof item.id !== "string") continue
    if (item.id === "separator") {
      if (out.length && typeof item.text === "string" && item.text.length <= 32 && !/[\x00-\x1f]/.test(item.text)) separator = item
      continue
    }
    if (!available[item.id] || seen[item.id]) continue
    if (separator) out.push(separator)
    separator = null
    out.push(item); seen[item.id] = true
  }
  return out
}
function location(data) {
  if (!data || typeof data !== "object") return null
  var lat = data.latitude, lon = data.longitude
  if (typeof lat !== "number" || !isFinite(lat) || Math.abs(lat) > 90 || typeof lon !== "number" || !isFinite(lon) || Math.abs(lon) > 180) return null
  return { latitude: lat, longitude: lon }
}
function forecast(data) {
  var c = data && data.current
  if (!c || typeof c.temperature_2m !== "number" || !isFinite(c.temperature_2m) || Math.abs(c.temperature_2m) > 200 || typeof c.weather_code !== "number" || !isFinite(c.weather_code) || c.weather_code < 0 || c.weather_code > 99) return null
  var days=[], d=data.daily
  if(d && Array.isArray(d.time) && d.time.length<=5) {
    for(var i=0;i<d.time.length;i++) {
      var max=d.temperature_2m_max&&d.temperature_2m_max[i], min=d.temperature_2m_min&&d.temperature_2m_min[i], code=d.weather_code&&d.weather_code[i], rain=d.precipitation_probability_max&&d.precipitation_probability_max[i]
      if(typeof d.time[i]!=="string"||!/^\d{4}-\d{2}-\d{2}$/.test(d.time[i])||typeof max!=="number"||!isFinite(max)||Math.abs(max)>200||typeof min!=="number"||!isFinite(min)||Math.abs(min)>200||typeof code!=="number")continue
      days.push({date:d.time[i],max:Math.round(max),min:Math.round(min),code:code,rain:typeof rain==="number"&&rain>=0&&rain<=100?Math.round(rain):null})
    }
  }
  var apparent = c.apparent_temperature
  var feelsLike = typeof apparent === "number" && isFinite(apparent) && Math.abs(apparent) <= 200
    ? Math.round(apparent) : null
  var time = weatherTime(c.time)
  var hours = [], hourly = data.hourly
  if (hourly && Array.isArray(hourly.time)) {
    for (var h = 0; h < Math.min(hourly.time.length, 7) && hours.length < 6; h++) {
      var stamp = weatherTime(hourly.time[h])
      var temperature = hourly.temperature_2m && hourly.temperature_2m[h]
      var probability = hourly.precipitation_probability && hourly.precipitation_probability[h]
      if (!stamp || (time && stamp <= time) || !Number.isFinite(temperature) || Math.abs(temperature) > 200) continue
      hours.push({ time: stamp, temperature: Math.round(temperature),
        rain: Number.isFinite(probability) && probability >= 0 && probability <= 100 ? Math.round(probability) : null })
    }
  }
  return { temperature: Math.round(c.temperature_2m), feelsLike: feelsLike, code: c.weather_code, day: c.is_day !== 0,
    utcOffset: Number.isFinite(data.utc_offset_seconds) ? data.utc_offset_seconds : 0, time: time, hours: hours, days: days }
}
function weatherTime(value) {
  return typeof value === "string" && /^\d{4}-\d{2}-\d{2}T(?:[01]\d|2[0-3]):[0-5]\d$/.test(value) ? value : ""
}
function weatherIcon(code, day) {
  if (code <= 1) return day ? "☀" : "☾"
  if (code <= 3) return "☁"
  if (code <= 48) return "≋"
  if (code >= 95) return "ϟ"
  if (code >= 71 && code <= 77 || code === 85 || code === 86) return "❄"
  return "☂"
}


function trackPreviewAllowed(data,quiet) {
  return (data.peek_on_track===undefined||data.peek_on_track===true)&&(!quiet||data.peek_in_dnd===true)
}

// Aviso mostrado na pílula. Os avisos do serviço (notificação, fim do foco) passam à frente da
// reunião calma; a reunião a até 5 min ou em andamento fica na frente deles, para não esconder
// o Entrar. O aviso de teste das Configurações (inclusive o de água) continua imediato, e a água
// de verdade fica atrás da reunião.
function pillNotice(service, testing, meeting, track, focus) {
  var urgentMeeting=!!meeting&&meeting.level!=="calm"
  if(service&&(testing||(service.kind!=="water"&&!urgentMeeting)))return service
  return meeting||service||track||focus||null
}

// Contraste WCAG entre duas cores com canais 0..1 ({r,g,b}, como color do QML).
function luminance(color) {
  const channel = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
  return 0.2126 * channel(color.r) + 0.7152 * channel(color.g) + 0.0722 * channel(color.b)
}
function contrast(a, b) {
  const x = luminance(a), y = luminance(b)
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
}
// Das cores candidatas, a que mais se destaca sobre o fundo.
function readableOn(fill, candidates) {
  return candidates.reduce((best, color) => contrast(color, fill) > contrast(best, fill) ? color : best)
}
