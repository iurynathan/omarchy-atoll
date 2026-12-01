.pragma library
function localDay(now) {
  return now.getFullYear() + "-" + ("0" + (now.getMonth()+1)).slice(-2) + "-" + ("0" + now.getDate()).slice(-2)
}
function waterState(data, now) {
  var fresh = {date:localDay(now), consumed:0, last_drink:null, snooze_until:null, anchor:now.getTime()/1000, doses:[]}
  if (!data || data.date !== fresh.date) return fresh
  if (!Number.isInteger(data.consumed) || data.consumed < 0 || data.consumed > 100000) return fresh
  for (var i = 0; i < 3; i++) {
    var key = ["last_drink","snooze_until","anchor"][i]
    if (data[key] !== null && data[key] !== undefined && (typeof data[key] !== "number" || !isFinite(data[key]) || data[key] < 0)) return fresh
  }
  // Doses do dia, na ordem, para o Desfazer tirar a última de verdade.
  // Arquivos antigos não têm a lista; uma lista inválida é descartada sozinha.
  var doses = Array.isArray(data.doses) && data.doses.every(function(d){return Number.isInteger(d) && d >= 50 && d <= 1500})
    ? data.doses.slice(-maxDoses) : []
  return {date:fresh.date, consumed:data.consumed, last_drink:data.last_drink || null, snooze_until:data.snooze_until || null, anchor:data.anchor || fresh.anchor, doses:doses}
}
var maxDoses = 50
function drink(data, amount, now) {
  var next = waterState(data, now)
  next.consumed = Math.max(0, Math.min(100000, next.consumed + amount))
  next.last_drink = now.getTime()/1000
  next.snooze_until = null
  if (amount > 0) next.doses = next.doses.concat([amount]).slice(-maxDoses)
  return next
}
// Quanto o Desfazer vai tirar: a última dose registrada ou, sem histórico,
// um copo. Nunca mais do que o consumido.
function lastDose(data, fallback, now) {
  var state = waterState(data, now)
  var dose = state.doses.length ? state.doses[state.doses.length - 1] : fallback
  return Math.max(0, Math.min(state.consumed, dose))
}
function undoDrink(data, fallback, now) {
  var next = waterState(data, now)
  var amount = lastDose(next, fallback, now)
  next.consumed -= amount
  next.doses = next.doses.slice(0, -1)
  return next
}
var defaultCities = "Maceió|America/Maceio, London|Europe/London, Los Angeles|America/Los_Angeles"
function validZone(zone) {
  return typeof zone === "string" && zone.length <= 100 &&
    (zone === "UTC" || /^[A-Za-z_+-]+(?:\/[A-Za-z0-9_+.-]+)+$/.test(zone)) && !zone.includes("..")
}
function cities(value) {
  const entries = typeof value === "string" ? value.slice(0,1000).split(",") : value
  if (!Array.isArray(entries)) return []
  return entries.slice(0,12).map(entry => {
    if (typeof entry === "string") {
      const parts = entry.split("|")
      if (parts.length !== 2) return null
      entry = {name:parts[0], zone:parts[1].trim()}
    }
    if (!entry || typeof entry.name !== "string" || !entry.name.trim() || !validZone(entry.zone)) return null
    return {name:entry.name.trim().slice(0,100), zone:entry.zone}
  }).filter(entry => entry !== null)
}
var homeSections = ["weather","media","upnext","focus","quiet","calendar","world"]
function homeOrder(value) {
  const order = Array.isArray(value) ? value.filter(id => homeSections.includes(id)) : []
  return [...new Set(order.concat(homeSections))]
}
// O que importa agora sobe para o topo do Início: uma reunião em andamento ou
// a até 30 min, depois um bloco de foco ativo. O resto mantém a ordem salva.
function contextualHomeOrder(order, context) {
  const first = []
  if (context && context.meetingSoon) first.push("upnext")
  if (context && context.focusing) first.push("focus")
  return first.concat(order.filter(id => !first.includes(id)))
}
function meetingSoon(event, nowMs) {
  if (!event || event.allDay || !Number.isFinite(event.start) || !Number.isFinite(nowMs)) return false
  return event.start - nowMs <= 30 * 60000 && event.end > nowMs
}
// Os 7 dias da semana corrente, a partir do primeiro dia escolhido.
function week(now, firstDay) {
  const back = (now.getDay() - firstDay + 7) % 7
  const days = []
  for (let i = 0; i < 7; i++) days.push(new Date(now.getFullYear(), now.getMonth(), now.getDate() - back + i))
  return days
}
var defaultWorldClockMode = "page"
function showsOnHome(store, id) {
  if (id === "quiet") return store.value("notif_dnd_home",false) === true
  if (id === "world") return ["both","home"].includes(store.value("world_clock_mode",defaultWorldClockMode))
  return store.value("home_show_"+id,true) === true
}
function setHomeVisibility(store, id, show) {
  if (id === "quiet") store.set("notif_dnd_home",show)
  else if (id === "world") {
    const page = ["both","page"].includes(store.value("world_clock_mode",defaultWorldClockMode))
    store.set("world_clock_mode", show ? (page ? "both" : "home") : (page ? "page" : "off"))
  } else store.set("home_show_"+id,show)
}
function waterQuickAmounts(cup) {
  const base = Number.isFinite(cup) ? Math.round(cup) : 250
  return [150, 500, 350].filter(amount => Math.abs(amount - base) >= 50).slice(0, 2).sort((a, b) => a - b)
}
function parseZoneOffset(raw) {
  const match = /^([+-])(\d{2})(\d{2})$/.exec(String(raw || "").trim())
  if (!match) return null
  const sign = match[1] === "-" ? -1 : 1
  const hours = Number(match[2]), minutes = Number(match[3])
  if (hours > 14 || minutes > 59) return null
  return sign * (hours * 60 + minutes)
}
function formatRelativeOffset(diffMinutes, localLabel) {
  if (!Number.isFinite(diffMinutes)) return ""
  if (diffMinutes === 0) return localLabel || "0h"
  const sign = diffMinutes > 0 ? "+" : "-"
  const abs = Math.abs(Math.round(diffMinutes))
  const hours = Math.floor(abs / 60), mins = abs % 60
  return sign + hours + "h" + (mins ? ("0" + mins).slice(-2) : "")
}
function shiftedZoneParts(epochMs, zoneOffsetMinutes, clock24h, amLabel, pmLabel) {
  if (!Number.isFinite(epochMs) || !Number.isFinite(zoneOffsetMinutes)) return null
  const shifted = new Date(epochMs + zoneOffsetMinutes * 60000)
  const hour = shifted.getUTCHours(), minute = shifted.getUTCMinutes()
  const mm = ("0" + minute).slice(-2)
  let time = ""
  if (clock24h) {
    time = ("0" + hour).slice(-2) + ":" + mm
  } else {
    const h12 = hour % 12 || 12
    const suffix = hour < 12 ? (amLabel || "AM") : (pmLabel || "PM")
    time = h12 + ":" + mm + " " + suffix
  }
  return {
    time: time,
    year: shifted.getUTCFullYear(),
    month: shifted.getUTCMonth(),
    day: shifted.getUTCDate(),
    hour: hour,
    daytime: hour >= 8 && hour < 19
  }
}
function formatTimeShift(minutes, nowLabel) {
  const snapped = Math.round((Number(minutes) || 0) / 30) * 30
  if (snapped === 0) return nowLabel || "Now"
  const sign = snapped > 0 ? "+" : "-"
  const abs = Math.abs(snapped)
  const h = Math.floor(abs / 60), m = abs % 60
  return sign + (h > 0 ? h + "h" : "") + (m > 0 ? (h > 0 ? " " : "") + m + "m" : "")
}
function nextHomeEvent(events, nowMs) {
  if (!Array.isArray(events) || !Number.isFinite(nowMs)) return { event: null, todayCount: 0 }
  const now = new Date(nowMs)
  const dayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
  const dayEnd = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1).getTime()
  const active = events.filter(item => item && Number.isFinite(item.start) && Number.isFinite(item.end) && item.end >= nowMs)
    .slice()
    .sort((a, b) => a.start - b.start || a.end - b.end)
  const todayRemaining = active.filter(item => item.start < dayEnd && item.end > dayStart)
  // Uma reunião com horário a até 30 min vence um evento de dia inteiro ou um
  // evento longo já em andamento, que viriam antes pela ordem de início; entre
  // elas, a que ainda vai começar vence a que já está rolando.
  const soon = active.filter(item => meetingSoon(item, nowMs))
  return {
    event: soon.find(item => item.start >= nowMs) || soon[0] || todayRemaining[0] || active[0] || null,
    todayCount: todayRemaining.length
  }
}
function calendar(year, month, firstDay) {
  var start = (new Date(year,month,1).getDay() - firstDay + 7) % 7
  var count = new Date(year,month+1,0).getDate()
  var cells = []
  for (var i=0;i<Math.ceil((start+count)/7)*7;i++) cells.push(i>=start && i<start+count ? i-start+1 : 0)
  return cells
}
