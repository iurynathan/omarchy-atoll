import QtQuick
import Quickshell
import "../../shell-plugin" as Island

// Card de fonte: a chave de abrir na conta só aparece com e-mail na conta, e a
// dica do e-mail aparece no lugar dela; a de copiar com a conta só aparece com
// a de abrir ligada.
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
    property var sources: [source("work", { name: "Work", account: "me@example.com" }),
                           source("org", { name: "Org", account: "Example company" }),
                           source("home", { name: "Home", account: "home@example.com", openAccount: true })]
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
    implicitHeight: 1200
    Island.CalendarConnection { id: card; width: 860; agenda: agenda; store: store; strings: strings }
  }

  function findAll(item, predicate, out) {
    if (predicate(item)) out.push(item)
    for (const child of item.children || []) findAll(child, predicate, out)
    return out
  }
  function shown(toggle) { return toggle.parent.parent.visible }

  Timer {
    interval: 400
    running: true
    onTriggered: {
      const open = findAll(card, item => item.objectName === "agendaOpenAccount", [])
      const copy = findAll(card, item => item.objectName === "agendaCopyAccount", [])
      const hints = findAll(card, item => item.text === strings.t("agenda.accountEmailHint"), [])
      if (open.length !== 3 || copy.length !== 3 || hints.length !== 3) throw new Error("Expected both toggles and one hint per source")
      if (!shown(open[0]) || shown(open[1]) || !shown(open[2]))
        throw new Error("Open toggle visibility does not follow the account email")
      if (shown(copy[0]) || shown(copy[1]) || !shown(copy[2]))
        throw new Error("Copy toggle must wait for the open toggle")
      if (hints[0].visible || !hints[1].visible || hints[2].visible) throw new Error("Email hint visibility is wrong")
      if (open[0].checked || !open[2].checked || open[0].Accessible.name !== strings.t("agenda.openAccount"))
        throw new Error("Open toggle must start off and carry its title")
      if (copy[2].checked || copy[2].Accessible.name !== strings.t("agenda.copyAccount"))
        throw new Error("Copy toggle must start off and carry its title")
      open[0].keyToggle({ isAutoRepeat: false })
      copy[2].keyToggle({ isAutoRepeat: false })
      if (JSON.stringify(agenda.updates) !== JSON.stringify([["work", { openAccount: true }], ["home", { copyAccount: true }]]))
        throw new Error("Toggles did not save on their source: " + JSON.stringify(agenda.updates))
      // Trocar o e-mail desliga as duas chaves: a permissão era para o endereço anterior.
      const accountField = findAll(card, item => item.text === "home@example.com" && item.placeholderText === strings.t("agenda.sourceAccount"), [])[0]
      if (!accountField) throw new Error("Account field missing")
      accountField.text = "other@example.com"
      accountField.editingFinished()
      if (JSON.stringify(agenda.updates[2]) !== JSON.stringify(["home", { account: "other@example.com", openAccount: false, copyAccount: false }]))
        throw new Error("Changing the account kept its permissions: " + JSON.stringify(agenda.updates[2]))
      console.log("ISLAND_CALENDAR_CONNECTION_OK")
      Qt.quit()
    }
  }
}
