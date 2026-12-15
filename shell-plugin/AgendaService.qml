import QtQuick
import qs.Commons as Commons

Item {
 id: root
 required property var store
 property var pending: null
 property var failedFeed: null
 readonly property bool enabled: store.value("agenda_enabled", true) === true
 readonly property string agendaSourcesJson: JSON.stringify(store.value("agenda_sources", {}))
 readonly property var agendaSourcesMap: JSON.parse(agendaSourcesJson)
 // Cores das agendas sem cor escolhida: a primeira é o destaque do tema e as
 // outras giram o matiz dele (ângulo áureo), para distinguir até 10 fontes em
 // qualquer tema, inclusive nos de destaque cinza.
 readonly property var palette: {
  const base = Commons.Color.accent, colors = [base]
  const saturation = Math.max(0.45, base.hslSaturation), lightness = Math.min(0.72, Math.max(0.55, base.hslLightness))
  for (let i = 1; i < 10; i++) colors.push(Qt.hsla((Math.max(0, base.hslHue) + i * 0.381966) % 1, saturation, lightness, 1))
  return colors
 }
 property var feeds: []
 readonly property var sources: feeds.filter(feed => feed.connected || feed.metadata.name || feed === root.failedFeed)
 readonly property bool ready: feeds.length === slots.count && feeds.every(feed => feed.initialized)
 readonly property bool connected: sources.some(feed => feed.connected)
 readonly property bool busy: sources.some(feed => feed.busy) || pending !== null
 readonly property bool canAdd: ready && !store.unreadable && !pending && feeds.some(feed => !feed.connected && !feed.metadata.name && !feed.busy && feed.status !== "keyring-error")
 readonly property string status: !enabled ? "disabled" : !ready ? "loading" : connected ? "ready" : sources.length ? sources[0].status : feeds.some(feed => feed.status === "keyring-error") ? "keyring-error" : "disconnected"
 readonly property var events: collect("events")
 readonly property var calendarEvents: collect("calendarEvents")

 function collect(field) {
  var result = []
  for (var feed of sources) {
   if (!feed.connected) continue
   for (var event of feed[field]) {
    result.push(Object.assign({}, event, {
     id: feed.sourceId + "|" + event.id,
     reminderId: event.uid ? JSON.stringify([event.uid, event.start, event.end]) : feed.sourceId + "|" + event.id,
     sourceId: feed.sourceId, sourceName: feed.metadata.name || "",
     account: feed.metadata.account || "", openAccount: feed.metadata.openAccount === true, copyAccount: feed.metadata.copyAccount === true,
     sourceColor: feed.sourceColor,
     reminders: feed.metadata.reminders !== false, stale: feed.stale
    }))
   }
  }
  return result.sort((a, b) => a.start - b.start)
 }

 function updateSource(id, values) {
  if (store.unreadable) return
  var all = Object.assign({}, store.value("agenda_sources", {}))
  if (values === null) delete all[id]
  else all[id] = Object.assign({}, all[id], values)
  store.set("agenda_sources", all)
  store.flush()
 }

 function addSource(name, account, url) {
  name = name.trim()
  if (!canAdd || !name) return "agenda.addFailed"
  if (!/^https:\/\/|^webcal:\/\//i.test(url.trim())) return "ical.status.invalid-url"
  var normalized = url.trim().replace(/^webcal:\/\//i, "https://")
  if (feeds.some(feed => feed.secretUrl === normalized)) return "agenda.duplicate"
  var feed = feeds.find(item => !item.connected && !item.metadata.name && !item.busy && item.status !== "keyring-error")
  if (!feed.connectCalendar(url)) return "ical.status.invalid-url"
  failedFeed = null
  pending = { feed: feed, name: name.slice(0,60), account: account.trim().slice(0,80) }
  return ""
 }

 function refresh() {
  for (var feed of sources) feed.refresh()
 }

 function setMonth(year, month) {
  for (var feed of feeds) feed.setMonth(year, month)
 }

 Repeater {
  id: slots
  model: 10
  onItemAdded:function(index,item){root.feeds=root.feeds.concat(item)}
  delegate: AgendaFeed {
   id: feed
   required property int index
   sourceId: index === 0 ? "ical-url" : "ical-url-" + (index + 1)
   store: root.store
   readonly property string metadataJson: JSON.stringify(root.agendaSourcesMap?.[sourceId] || {})
   readonly property var metadata: JSON.parse(metadataJson)
   expected: !!metadata.name
   readonly property color sourceColor: /^#[0-9a-f]{6}$/i.test(metadata.color || "") ? metadata.color : root.palette[index]
   onSaved: {
    if (!root.pending || root.pending.feed !== feed) return
    root.updateSource(sourceId, {name: root.pending.name, account: root.pending.account})
    root.pending = null
   }
   onStatusChanged: {
    if (status === "keyring-error" && root.pending && root.pending.feed === feed) {
     root.failedFeed = feed
     root.pending = null
    }
   }
   onRemoved: root.updateSource(sourceId, null)
  }
 }
}
