import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island

ShellRoot {
  readonly property bool longMode: Quickshell.env("ISLAND_AGENDA_LONG") === "true"
  readonly property bool statusMode: Quickshell.env("ISLAND_AGENDA_STATUS") === "true"
  readonly property bool detailsMode: Quickshell.env("ISLAND_AGENDA_DETAILS") === "true"

  PanelWindow {
    id: window
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true; left: true }
    margins { left: 1000; top: 70 }
    implicitWidth: 460
    implicitHeight: 900
    color: "#1a1b26"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    QtObject {
      id: theme
      property color foreground: "#a9b1d6"
      property color accent: "#7aa2f7"
      property string family: "monospace"
    }
    QtObject {
      id: config
      function value(key, fallback) { return fallback }
    }
    QtObject {
      id: backend
      property bool connected: true
      property bool enabled: true
      property bool busy: false
      property string status: "ready"
      property date lastUpdated: new Date(2026, 10, 16, 10)
      property int lastMonth: -1
      property var events: [
        {
          id: "one",
          title: "Example · Design review",
          start: +new Date(2026, 10, 16, 10, 10),
          end: +new Date(2026, 10, 16, 11),
          allDay: false,
          sourceId: "work",
          sourceName: "Work",
          sourceColor: "#7aa2f7",
          account: "Example company",
          description: {
            text: "<b>Review the agenda</b><br><ul><li>Decisions</li><li>Next steps</li></ul><img src='https://example.invalid/pixel'><script>Suppressed payload</script><a href='javascript:alert(1)'>Unsafe</a> <a href='https://example.invalid/notes'>Meeting notes</a>"
          },
          location: "Studio",
          meeting: "https://meet.google.com/abc-defg-hij",
          url: ""
        },
        {
          id: "two",
          title: "Example · Project milestone",
          start: +new Date(2026, 10, 17),
          end: +new Date(2026, 10, 18),
          allDay: true,
          sourceId: "personal",
          sourceName: "Personal",
          sourceColor: "#9ece6a",
          location: "",
          meeting: "",
          url: ""
        }
      ]
      property var calendarEvents: events
      property var sources: [
        { sourceId: "work", metadata: { name: "Work", account: "Example company" }, status: "partial", issues: ["durationLimit"], lastUpdated: lastUpdated },
        { sourceId: "personal", metadata: { name: "Personal" }, status: "ready", lastUpdated: lastUpdated }
      ]
      function setMonth(year, month) { lastMonth = month }
      function refresh() {}
    }
    QtObject {
      id: services
      property var agenda: backend
      property var dismissedAgenda: ({})
      property var agendaAlert: !dismissedAgenda.one ? backend.events[0] : null
      function dismissAgenda(id) {
        const copy = Object.assign({}, dismissedAgenda)
        copy[id] = true
        dismissedAgenda = copy
      }
    }

    Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }
    Island.AgendaView {
      id: view
      x: 12; y: 12
      width: parent.width - 24
      theme: theme
      store: config
      strings: strings
      services: services
      now: new Date(2026, 10, 16, 10)
    }

    function find(item, name) {
      if (item.objectName === name) return item
      for (const child of item.children || []) {
        const found = find(child, name)
        if (found) return found
      }
      return null
    }

    Timer {
      interval: 200
      running: longMode
      onTriggered: {
        backend.events = backend.events.concat(Array.from({ length: 25 }, (_, i) => ({
          id: "long-" + i,
          title: "Example · Appointment " + (i + 1),
          start: +new Date(2026, 10, 17, 12, i * 10),
          end: +new Date(2026, 10, 17, 12, i * 10 + 8),
          sourceId: i % 2 ? "work" : "personal",
          sourceName: i % 2 ? "Work" : "Personal",
          sourceColor: i % 2 ? "#7aa2f7" : "#9ece6a",
          url: "",
          meeting: ""
        })))
        Qt.callLater(function () { window.find(view, "agendaEventScroll").contentY = 180 })
      }
    }

    Timer {
      interval: 400
      running: statusMode
      onTriggered: window.find(view, "agendaSyncStatus").clicked()
    }

    Timer {
      interval: 300
      running: detailsMode
      onTriggered: view.openDetails(backend.events[0])
    }

    Timer {
      interval: 800
      running: true
      onTriggered: {
        if (longMode) {
          backend.events = backend.events.slice(0, 2)
          view.resetList()
        }
        if (view.grouped.length !== 1 || view.highlighted.id !== "one")
          throw new Error("Grouping or next meeting failed")
        const marked = window.find(view, "agendaDay17")
        if (!marked || !marked.marked) throw new Error("Event marker missing")
        view.sourceFilter = "personal"
        if (view.events.length !== 1 || view.highlighted) throw new Error("Source filter failed")
        view.sourceFilter = ""
        view.selected = +new Date(2026, 10, 17)
        if (view.grouped.length !== 1 || view.grouped[0].events[0].id !== "two")
          throw new Error("Day selection failed")
        view.selected = +new Date(2026, 10, 18)
        if (view.grouped.length) throw new Error("All-day exclusive end failed")
        view.selected = 0
        view.sourceFilter = "personal"
        view.openReminder("one")
        if (view.sourceFilter !== "") throw new Error("Reminder did not clear the calendar filter")
        if (!view.details || view.details.id !== "one") throw new Error("Details failed")
        const description = window.find(view, "agendaDescription")
        if (!description.getText(0, description.length).includes("Next steps")
            || description.text.includes("Suppressed payload")
            || description.text.includes("javascript:")
            || description.text.includes("pixel"))
          throw new Error("Unsafe or missing rich text in Qt document")
        view.closeDetails()
        const copyButton = window.find(view, "agendaCopyHighlight")
        copyButton.clicked()
        if (view.copiedWithAccount || copyButton.text !== "Copied")
          throw new Error("Copy added an account without an email source")
        const original = backend.events
        const meet = "https://meet.google.com/abc-defg-hij"
        // O destaque vem só da fonte "work" (sem e-mail); a conta vem da cópia do mesmo evento em outra fonte.
        const shared = { uid: "shared-one", reminderId: "shared-one" }
        const twin = Object.assign({}, original[0], shared, { id: "one-twin", sourceId: "personal", account: "me@example.com", openAccount: true, copyAccount: true })
        backend.events = [Object.assign({}, original[0], shared), twin].concat(original.slice(1))
        copyButton.clicked()
        if (!view.copiedWithAccount || copyButton.text !== "Copied with account"
            || view.copiedLink !== meet + "?authuser=me%40example.com")
          throw new Error("Copy ignored the account of the shared event: " + view.copiedLink)
        backend.events = [Object.assign({}, original[0], { meeting: meet + "?authuser=me%40example.com" })].concat(original.slice(1))
        copyButton.clicked()
        if (view.copiedWithAccount || copyButton.text !== "Copied" || view.copiedLink !== meet)
          throw new Error("Copy kept an authuser the source did not allow: " + view.copiedLink)
        backend.events = original
        window.find(view, "agendaDismiss").clicked()
        if (view.highlighted !== null) throw new Error("Dismiss failed")
        window.find(view, "agendaNextMonth").clicked()
        if (view.month !== 11 || backend.lastMonth !== 11) throw new Error("Month navigation failed")
        view.today()
        if (view.month !== 10 || view.selected !== 0) throw new Error("Today failed")
        if (backend.events.length !== 2) throw new Error("View changed calendar events")
        const connect = window.find(view, "agendaConnect")
        if (!connect || connect.visible) throw new Error("Connect button shown with a connected calendar")
        let requested = ""
        const onRequested = function(page) { requested = page }
        view.settingsRequested.connect(onRequested)
        backend.connected = false
        backend.status = "disconnected"
        if (!connect.visible) throw new Error("Disconnected agenda did not offer to connect a calendar")
        connect.clicked()
        view.settingsRequested.disconnect(onRequested)
        backend.connected = true
        backend.status = "ready"
        if (requested !== "alerts") throw new Error("Connect calendar did not ask for the Alerts page")
        const scroll = window.find(view, "agendaEventScroll")
        const fixedHeader = window.find(view, "agendaCalendarHeader")
        const status = window.find(view, "agendaSyncStatus")
        const originalY = fixedHeader.mapToItem(view, 0, 0).y
        if (!view.showSyncStatus) status.clicked()
        if (!view.showSyncStatus || !view.hasSyncWarning) throw new Error("Sync disclosure failed")
        if (view.issueLabel("durationLimit").indexOf("date range") < 0)
          throw new Error("Duration reason missing")
        status.clicked()
        backend.events = backend.events.concat(Array.from({ length: 25 }, (_, i) => ({
          id: "extra-" + i,
          title: "Extra event " + i,
          start: +new Date(2026, 10, 17, 13, i),
          end: +new Date(2026, 10, 17, 14, i),
          sourceId: "personal",
          sourceName: "Personal",
          sourceColor: "#9ece6a"
        })))
        Qt.callLater(function () {
          if (scroll.contentHeight <= scroll.height || view.visibleCount !== 20)
            throw new Error("Event list must be bounded")
          scroll.contentY = 120
          if (fixedHeader.mapToItem(view, 0, 0).y !== originalY)
            throw new Error("Calendar moved during list scrolling")
          view.openDetails(backend.events[2])
          view.closeDetails()
          Qt.callLater(function () {
            if (scroll.contentY !== 120) throw new Error("List position was not restored")
            view.selected = +new Date(2026, 10, 17)
            if (scroll.contentY !== 0) throw new Error("Selected day should reset the list scroll")
            console.log("ISLAND_AGENDA_VIEW_OK")
            Qt.quit()
          })
        })
      }
    }
  }
}
