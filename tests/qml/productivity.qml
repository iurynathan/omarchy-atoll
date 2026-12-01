import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "../../shell-plugin" as Island

ShellRoot {
  id: root
  property real starts: Date.now() + 480000
  property var sampleEvent: ({
    id: "standup",
    title: "Product sync",
    sourceName: "Work",
    sourceColor: "#e1bd00",
    start: starts,
    end: starts + 1800000,
    allDay: false,
    description: { text: "Sync notes", truncated: false },
    meeting: "https://meet.google.com/abc-defg-hij",
    url: "",
    location: ""
  })
  property string lastSummon: ""
  property string todayStr: ""
  property int popoutRequests: 0
  property int popoutReleases: 0
  property int dataChangesAfterQuiet: 0
  property bool trackDataEcho: false

  Island.Services { id: services }
  Connections {
    target: services.settingsStore
    function onDataChanged() {
      if (root.trackDataEcho) root.dataChangesAfterQuiet++
    }
  }

  QtObject {
    id: hostShell
    function serviceFor(name) { return services }
    function summon(id, payload) { root.lastSummon = payload }
  }

  QtObject {
    id: hostBar
    property var shell: hostShell
    property bool vertical: false
    property int barSize: 33
    property color barForeground: "#e5e9f0"
    property string position: "top"
    property var activePopout: null
    property var clickTargets: []
    function registerClickTarget(target) {
      if (target && clickTargets.indexOf(target) < 0) clickTargets = clickTargets.concat([target])
    }
    function unregisterClickTarget(target) {
      clickTargets = clickTargets.filter(item => item !== target)
    }
    function clickable(target) {
      return target && target.visible !== false && target.opacity !== 0
        && target.interactive !== false && target.pressable !== false
        && target.concealed !== true && typeof target.triggerPress === "function"
    }
    function pressAt(slotItem, x, y) {
      for (let i = clickTargets.length - 1; i >= 0; i--) {
        const t = clickTargets[i]
        if (!clickable(t)) continue
        if (Util.itemContainsPoint(t, slotItem, x, y)) {
          t.triggerPress(Qt.LeftButton)
          return true
        }
      }
      return false
    }
    function requestPopout(owner) { activePopout = owner; root.popoutRequests++ }
    function releasePopout(owner) {
      if (activePopout === owner) { activePopout = null; root.popoutReleases++ }
    }
    function setCenterHoverRevealSuppressed(v) {}
  }

  PanelWindow {
    screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") || Quickshell.screens[0]
    anchors { top: true }
    implicitWidth: 520
    implicitHeight: 33
    color: "#1a1b26"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    Item {
      id: slotBox
      anchors.centerIn: parent
      width: widget.implicitWidth
      height: widget.implicitHeight
      Island.Island { id: widget; bar: hostBar; anchors.fill: parent }
    }
  }

  function simulateBarClick(targetItem) {
    const center = targetItem.mapToItem(slotBox, targetItem.width / 2, targetItem.height / 2)
    if (!hostBar.pressAt(slotBox, center.x, center.y)) {
      if (widget.expandedOpen) widget.closeExpanded()
      else widget.openExpanded("home")
    }
  }

  function find(item, name) {
    if (!item) return null
    if (item.objectName === name) return item
    const list = item.data || item.children || []
    for (let i = 0; i < list.length; i++) {
      const found = find(list[i], name)
      if (found) return found
    }
    if (item.contentItem) return find(item.contentItem, name)
    return null
  }

  Timer {
    interval: 700
    running: true
    onTriggered: {
      const feed0 = services.agenda.feeds[0]
      feed0.connected = true
      feed0.status = "ready"
      feed0.events = [root.sampleEvent]
      feed0.calendarEvents = [root.sampleEvent]

      if (!widget.noticeData || widget.noticeData.kind !== "meeting" || widget.noticeData.actionKind !== "join")
        throw new Error("Meeting quick action missing in pill")
      const quickBtn = find(widget, "islandNoticeQuickAction")
      if (!quickBtn || !quickBtn.visible) throw new Error("Quick action button not visible on meeting notice")

      widget.openExpanded("home")
      if (hostBar.activePopout !== widget || root.popoutRequests !== 1)
        throw new Error("Opening island did not register with bar popout coordinator")

      const expanded = find(widget, "islandExpanded")
      const upNext = find(expanded, "islandHomeUpNext")
      const upNextJoin = find(expanded, "islandHomeUpNextJoin")
      const upNextCopy = find(expanded, "islandHomeUpNextCopy")
      if (!upNext || !upNext.visible || !upNextJoin || !upNextJoin.visible || !upNextCopy || !upNextCopy.visible)
        throw new Error("Home Up Next card or Join/Copy actions missing")
      const gear = find(expanded, "islandSettingsButton")
      if (!gear || !gear.visible || gear.Accessible.name !== "Settings")
        throw new Error("Visible Settings button missing from the expanded header")
      upNextCopy.clicked()
      if (!expanded.homeCopied) throw new Error("Home Up Next Copy did not copy link")

      const focus25 = find(expanded, "islandFocus25")
      if (!focus25) throw new Error("Focus 25m button missing on Home")

      services.settingsStore.set("notif_dnd_home", true)
      const quietButtonsRow = find(expanded, "islandHomeQuietButtons")
      const quiet30 = find(expanded, "islandHomeQuiet_30")
      const quietOff = find(expanded, "islandHomeQuiet_off")
      if (!quietButtonsRow || !quiet30 || !quietOff) throw new Error("Home DND buttons missing")
      const clockRefBefore = find(expanded, "worldTabClock0")
      const piecesRefBefore = widget.pieces
      const pagesRefBefore = expanded.pages
      const quietHeightBefore = quietButtonsRow.implicitHeight
      quiet30.clicked()
      if (services.quietMode !== "30" || !services.doNotDisturb || !quiet30.selected)
        throw new Error("Home DND 30 min button did not activate timed DND")
      if (find(expanded, "worldTabClock0") !== clockRefBefore
          || widget.pieces !== piecesRefBefore
          || expanded.pages !== pagesRefBefore
          || quietButtonsRow.implicitHeight !== quietHeightBefore)
        throw new Error("Toggling DND rebuilt unrelated Repeaters or shifted row height")
      quietOff.clicked()
      if (services.quietMode !== "off" || services.doNotDisturb || !quietOff.selected)
        throw new Error("Home DND Off button did not clear DND")
      root.dataChangesAfterQuiet = 0
      root.trackDataEcho = true

      focus25.clicked()
      if (!services.focusing || services.focusRemainingSec < 1400)
        throw new Error("Focus 25m did not start")
      find(expanded, "islandFocusExtend").clicked()
      if (services.focusRemainingSec < 1700)
        throw new Error("Focus +5m did not extend timer")

      feed0.events = []
      feed0.calendarEvents = []
      if (!widget.noticeData || widget.noticeData.kind !== "focus" || widget.noticeData.actionKind !== "stopFocus")
        throw new Error("Focus notice did not appear in pill: " + JSON.stringify(widget.noticeData))
      widget.closeExpanded()
      step2FocusClick.start()
    }
  }

  Timer {
    id: step2FocusClick
    interval: 260
    property int attempts: 0
    onTriggered: {
      root.trackDataEcho = false
      if (root.dataChangesAfterQuiet !== 0)
        throw new Error("ConfigStore self-write triggered redundant dataChanged reload: " + root.dataChangesAfterQuiet)
      const quickBtn = find(widget, "islandNoticeQuickAction")
      if (widget.expandedOpen) throw new Error("Panel failed to close before bar click test")
      // The pill eases its width when the notice changes; under load the ease can
      // outlast the interval and leave Stop outside the clipped pill for a moment.
      const center = quickBtn.mapToItem(slotBox, quickBtn.width / 2, quickBtn.height / 2)
      if (!Util.itemContainsPoint(quickBtn, slotBox, center.x, center.y) && ++attempts < 10) { start(); return }
      simulateBarClick(quickBtn)
      if (services.focusing || widget.expandedOpen)
        throw new Error("Clicking Stop on the pill opened expanded panel or failed to stop focus")

      services.startFocus(25)
      services.focusUntil = Date.now() - 50
      services.tick()
      if (services.focusing || !services.alert || services.alert.kind !== "focusDone")
        throw new Error("Focus completion notice did not trigger")
      services.focusDoneNotice = null

      const d = new Date()
      root.todayStr = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2)
      services.water.state = { date: root.todayStr, consumed: 0, anchor: Date.now() / 1000 - 600, last_drink: null, snooze_until: null }
      services.settingsStore.set("water_enabled", true)
      services.settingsStore.set("water_interval_min", 5)
      services.settingsStore.set("water_start_h", 0)
      services.settingsStore.set("water_end_h", 24)
      services.sessionStart = Date.now() / 1000 - 600
      services.tick()
      step3WaterClick.start()
    }
  }

  Timer {
    id: step3WaterClick
    interval: 260
    onTriggered: {
      const expanded = find(widget, "islandExpanded")
      const quickBtn = find(widget, "islandNoticeQuickAction")
      if (!widget.noticeData || widget.noticeData.kind !== "water" || widget.noticeData.actionKind !== "drink")
        throw new Error("Water quick action missing in pill")
      simulateBarClick(quickBtn)
      if (services.water.consumed !== 250 || widget.expandedOpen)
        throw new Error("Pill water quick action failed or opened panel")

      widget.openExpanded("water")
      services.settingsStore.set("water_style", "classic")
      const add500 = find(expanded, "waterAdd500")
      if (!add500 || add500.width <= 0)
        throw new Error("Water +500 ml preset missing or zero-width in classic style")
      add500.clicked()
      if (services.water.consumed !== 750)
        throw new Error("Water +500 ml preset failed: " + services.water.consumed)
      services.settingsStore.set("water_style", "ring")
      const addPrimaryRing = find(expanded, "waterAddPrimary")
      if (!addPrimaryRing || addPrimaryRing.width <= 0)
        throw new Error("Water primary button zero-width in ring style")

      services.settingsStore.set("auto_present_capture", true)
      services.context.testScreenSharing = true
      if (!services.presenting || !services.autoPresenting)
        throw new Error("Auto presentation did not activate on screen capture")
      services.setPresentation(false)
      if (services.presenting)
        throw new Error("Manual unlock did not override auto presentation")
      services.context.testScreenSharing = false
      services.context.testScreenSharing = true
      if (!services.presenting)
        throw new Error("New screen capture session did not re-arm auto presentation")
      services.context.testScreenSharing = false

      services.settingsStore.set("call_quiet_alerts", true)
      services.water.state = { date: root.todayStr, consumed: 0, anchor: Date.now() / 1000 - 600, last_drink: null, snooze_until: null }
      services.context.testInCall = true
      services.tick()
      if (services.alert !== null)
        throw new Error("Call quiet mode leaked water alert during active mic call")
      services.context.testInCall = false

      widget.openExpanded("world")
      step5WorldCheck.start()
    }
  }

  Timer {
    id: step5WorldCheck
    interval: 900
    onTriggered: {
      const expanded = find(widget, "islandExpanded")
      const slider = find(expanded, "islandWorldSlider")
      if (expanded.worldOffsetMin !== 0 || !slider || slider.value !== 24)
        throw new Error("World slider did not start centered at Now")
      const clockItem = find(expanded, "worldTabClock0")
      if (!clockItem || clockItem.time === "—")
        throw new Error("London clock did not resolve offset")
      const beforeTime = clockItem.time
      expanded.worldOffsetMin = 180
      if (clockItem.time === beforeTime)
        throw new Error("Time travel shift did not update London clock")
      const resetBtn = find(expanded, "islandWorldResetNow")
      if (!resetBtn || !resetBtn.visible)
        throw new Error("World Now reset button not visible when shifted")
      resetBtn.clicked()
      if (expanded.worldOffsetMin !== 0 || clockItem.time !== beforeTime)
        throw new Error("World Now reset did not restore current time")

      expanded.page = "agenda"
      expanded.settings()
      if (expanded.opened || hostBar.activePopout !== null || root.popoutReleases < 1)
        throw new Error("Closing expanded panel did not release bar popout coordinator")
      if (root.lastSummon.indexOf('"page":"alerts"') < 0)
        throw new Error("Contextual settings from agenda did not open alerts page: " + root.lastSummon)

      console.log("ISLAND_PRODUCTIVITY_OK")
      Qt.quit()
    }
  }
}
