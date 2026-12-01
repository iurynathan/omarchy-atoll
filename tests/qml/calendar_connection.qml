import QtQuick
import Quickshell
import "../../shell-plugin" as Island

// Card de fonte: a chave de copiar com a conta só aparece com e-mail na conta,
// e a dica do e-mail aparece no lugar dela.
ShellRoot {
  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }
  QtObject {
    id: store
    function value(key, fallback) { return fallback }
    function set(key, value) {}
    function flush() {}
  }
  QtObject {
    id: agenda
    property bool canAdd: false
    property var pending: null
    property bool connected: true
    property string status: "ready"
    property var updates: []
    property var sources: [source("work", { name: "Work", account: "me@example.com" }), source("org", { name: "Org", account: "Example company" })]
    function source(id, metadata) {
      return { sourceId: id, metadata: metadata, status: "ready", stale: false, lastUpdated: new Date(0),
               connected: true, enabled: true, busy: false, refresh: function() {}, disconnectCalendar: function() {} }
    }
    function updateSource(id, values) { updates = updates.concat([[id, values]]) }
  }

  PanelWindow {
    screen: Quickshell.screens[0]
    visible: false
    implicitWidth: 900
    implicitHeight: 900
    Island.CalendarConnection { id: card; width: 860; agenda: agenda; store: store; strings: strings }
  }

  function findAll(item, predicate, out) {
    if (predicate(item)) out.push(item)
    for (const child of item.children || []) findAll(child, predicate, out)
    return out
  }

  Timer {
    interval: 400
    running: true
    onTriggered: {
      const toggles = findAll(card, item => item.objectName === "agendaCopyAccount", [])
      const hints = findAll(card, item => item.text === strings.t("agenda.accountEmailHint"), [])
      if (toggles.length !== 2 || hints.length !== 2) throw new Error("Expected one toggle and one hint per source")
      if (!toggles[0].parent.parent.visible || toggles[1].parent.parent.visible)
        throw new Error("Copy toggle visibility does not follow the account email")
      if (hints[0].visible || !hints[1].visible) throw new Error("Email hint visibility is wrong")
      if (toggles[0].checked || toggles[0].Accessible.name !== strings.t("agenda.copyAccount"))
        throw new Error("Copy toggle must start off and carry its title")
      toggles[0].keyToggle({ isAutoRepeat: false })
      if (JSON.stringify(agenda.updates) !== JSON.stringify([["work", { copyAccount: true }]]))
        throw new Error("Copy toggle did not save on its source: " + JSON.stringify(agenda.updates))
      console.log("ISLAND_CALENDAR_CONNECTION_OK")
      Qt.quit()
    }
  }
}
