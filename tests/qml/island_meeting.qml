import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island

ShellRoot {
  id: fixture
  property real starts: Date.now() + 470000
  property var event: ({
    id: "source|example",
    title: "Example weekly meeting",
    sourceName: "Example calendar",
    start: starts,
    end: starts + 1800000,
    description: { text: "An example for the meeting countdown.", truncated: false },
    meeting: "https://meet.google.com/example",
    url: "",
    location: ""
  })

  QtObject {
    id: calendar
    property var events: [fixture.event]
    property var calendarEvents: events
    property var sources: []
    property bool connected: true
    property bool enabled: true
    property bool busy: false
    function setMonth(year, month) {}
    function refresh() {}
  }

  Island.ConfigStore { id: settings }
  Island.WaterStore { id: fixtureWater }

  QtObject {
    id: service
    property var settingsStore: settings
    property var water: fixtureWater
    property var weather: ({ label: "", report: null })
    property var player: null
    property var players: []
    property string selectedPlayerName: ""
    property var widgets: []
    function registerWidget(widget) { widgets = widgets.concat([widget]) }
    function unregisterWidget(widget) { widgets = widgets.filter(item => item !== widget) }
    property var agendaAlert: fixture.event
    property var agenda: calendar
    property bool presenting: false
    property bool doNotDisturb: false
    property bool waterAlert: false
    property var alert: null
    property var testNotice: null
    property var cava: ({ levels: [0, 0, 0, 0, 0] })
    function setPresentation(value) { presenting = value }
  }

  QtObject {
    id: hostShell
    function serviceFor(name) { return service }
  }

  QtObject {
    id: host
    property var shell: hostShell
    property bool vertical: false
    property int barSize: 33
    property color barForeground: "#ebc766"
    property string position: "top"
  }

  PanelWindow {
    id: panel
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true }
    implicitWidth: 460
    implicitHeight: 33
    color: "#1a1b26"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    Island.Island { id: widget; bar: host; anchors.centerIn: parent }
    Island.Island { id: peer; bar: host; visible: false }
  }

  // Um erro lançado num Timer só vira aviso no log do qs; a falha guardada impede o marcador final.
  property string failure: ""
  function fail(message) {
    if (!failure) failure = message
    throw new Error(message)
  }

  function find(item, name) {
    if (!item) return null
    if (item.objectName === name) return item
    const children = item.data || item.children || []
    for (let i = 0; i < children.length; i++) {
      const found = find(children[i], name)
      if (found) return found
    }
    if (item.contentItem) return find(item.contentItem, name)
    return null
  }

  Timer {
    interval: 500
    running: true
    onTriggered: {
      if (service.widgets.length !== 2 || peer.config !== widget.config || peer.weather !== widget.weather)
        fail("Widget instances did not share the service state")
      const surface = find(widget, "islandPillBackground")
      const pill = surface.parent
      if (surface.visible || !Qt.colorEqual(pill.foreground, host.barForeground))
        fail("The default pill did not inherit the host bar")
      host.barForeground = "#aabbcc"
      if (!Qt.colorEqual(pill.foreground, host.barForeground))
        fail("The pill did not track the live bar foreground")
      if (widget.noticeData.kind !== "meeting" || widget.noticeData.title !== "Meeting in 8 min")
        fail("Wrong countdown")
      if (widget.noticeData.level !== "calm" || find(widget, "islandNoticeLevel").opacity !== 0)
        fail("A meeting 8 min away should keep the calm pill")
    }
  }

  Timer {
    interval: 900
    running: true
    onTriggered: {
      find(widget, "islandNoticeButton").clicked()
    }
  }

  Timer {
    interval: 1350
    running: true
    onTriggered: {
      const expanded = find(widget, "islandExpanded")
      const agenda = find(expanded, "islandAgenda")
      if (!agenda.visible || !agenda.details || agenda.details.id !== fixture.event.id)
        fail("Countdown failed to open its event")
      service.alert = { kind: "notification", title: "Private notification" }
      const button = find(expanded, "islandPresentationButton")
      button.clicked()
      if (agenda.visible || widget.noticeData.kind !== "presentation" || widget.retainedNotice.title !== "Presentation mode")
        fail("Presentation leaked event or notification")
      button.clicked()
      if (widget.presenting || widget.noticeData.kind !== "notification")
        fail("Presentation did not restore normal mode")
      // A reunião a até 5 min ou em andamento não some atrás de uma notificação comum.
      fixture.starts = Date.now() + 170000
      if (widget.noticeData.kind !== "meeting" || widget.noticeData.level !== "attention" || widget.noticeData.actionKind !== "join")
        fail("A notification hid the meeting starting in 3 min: " + JSON.stringify(widget.noticeData))
      fixture.starts = Date.now() - 60000
      if (widget.noticeData.kind !== "meeting" || widget.noticeData.level !== "now" || widget.noticeData.actionKind !== "join")
        fail("A notification hid the ongoing meeting: " + JSON.stringify(widget.noticeData))
      // O aviso de teste pedido nas Configurações aparece na hora.
      service.testNotice = { kind: "notification", title: "Test notification" }
      service.alert = service.testNotice
      if (widget.noticeData.title !== "Test notification")
        fail("The settings test notice waited behind the meeting")
      service.testNotice = null
      fixture.starts = Date.now() + 470000
      service.alert = null
      service.doNotDisturb = true
      if (widget.meetingNotice !== null) fail("DND exposed the countdown")
      service.doNotDisturb = false
      host.position = "bottom"
      const card = find(expanded, "islandExpandedCard")
      if (card.y <= 0 || card.y + card.height >= expanded.height - host.barSize)
        fail("Bottom bar did not open upwards")
      host.position = "right"
      host.vertical = true
      if (card.x + card.width >= expanded.width - host.barSize || !find(widget, "islandCompactPill").visible)
        fail("Right bar did not open inwards or show compact content")
      host.position = "left"
      if (card.x <= host.barSize) fail("Left bar did not open inwards")
      host.vertical = false
      host.position = "top"
      widget.openExpanded("home")
    }
  }

  Timer {
    interval: 1950
    running: true
    onTriggered: {
      const expanded = find(widget, "islandExpanded")
      const agenda = find(expanded, "islandAgenda")
      const date = new Date(fixture.event.start)
      if (agenda.month !== date.getMonth()) agenda.changeMonth(1)
      const day = find(expanded, "homeDay" + date.getDate())
      if (!day || !day.marked) fail("Event missing on Home calendar")
      day.activated()
      verifyDay.start()
    }
  }

  Timer {
    id: verifyDay
    interval: 120
    repeat: true
    property int attempts: 0
    onTriggered: {
      const expanded = find(widget, "islandExpanded")
      const agenda = find(expanded, "islandAgenda")
      if (!agenda.visible && ++attempts < 20) return
      if (!agenda.visible || agenda.listed.length !== 1 || agenda.listed[0].id !== fixture.event.id
          || new Date(agenda.selected).getDate() !== new Date(fixture.event.start).getDate()) {
        fail("Home day selection failed")
      }
      stop()
      if (failure) console.log("ISLAND_MEETING_FAILED: " + failure)
      else console.log("ISLAND_MEETING_OK")
      Qt.quit()
    }
  }
}
