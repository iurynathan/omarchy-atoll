import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island
import "../../shell-plugin/Pages" as Pages

// Carrega as páginas de Configurações que nenhum outro teste abre e confere
// os interruptores (nome e teclado) e a janela da água já invertida.
ShellRoot {
  id: root
  Island.ConfigStore { id: store; active: true }
  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }

  PanelWindow {
    screen: Quickshell.screens[0]
    visible: false
    implicitWidth: 900
    implicitHeight: 600
    Column {
      width: 860
      Pages.Alerts { id: alerts; width: 860; store: store; strings: strings }
      Pages.Information { id: information; width: 860; store: store; strings: strings }
      Pages.Look { id: look; width: 860; store: store; strings: strings }
      Pages.Media { id: media; width: 860; store: store; strings: strings }
      Pages.General { id: general; width: 860; store: store; strings: strings }
    }
  }

  function collect(item, out) {
    if (!item) return out
    if (typeof item.keyToggle === "function") out.push(item)
    for (const child of item.children || []) collect(child, out)
    return out
  }
  function find(item, predicate) {
    if (!item) return null
    if (predicate(item)) return item
    for (const child of item.children || []) {
      const found = find(child, predicate)
      if (found) return found
    }
    return null
  }

  Timer {
    interval: 600
    running: true
    onTriggered: {
      const before = JSON.stringify(store.data)
      const toggles = [alerts, information, look, media, general].reduce((all, page) => collect(page, all), [])
      if (toggles.length < 15) throw new Error("Expected the settings toggles, found " + toggles.length)
      const unnamed = toggles.filter(t => !t.Accessible.name)
      if (unnamed.length) throw new Error(unnamed.length + " toggles without an accessible name")
      if (toggles.some(t => !t.activeFocusOnTab)) throw new Error("A toggle is out of the Tab order")
      if (JSON.stringify(store.data) !== before) throw new Error("Loading the pages wrote to the config")

      // Teclado: um toque alterna uma vez; repetição da tecla segurada é ignorada.
      const notify = toggles.find(t => t.Accessible.name === strings.t("notif_show_body"))
      if (!notify) throw new Error("notif_show_body toggle missing")
      const start = notify.checked
      notify.keyToggle({ isAutoRepeat: false })
      if (store.value("notif_show_body", true) === start) throw new Error("Space/Enter did not toggle")
      notify.keyToggle({ isAutoRepeat: true })
      if (store.value("notif_show_body", true) !== !start) throw new Error("Key auto-repeat toggled again")

      // Janela invertida já salva aparece com os valores reais ao lado do aviso.
      store.set("water_enabled", true)
      store.set("water_start_h", 20)
      store.set("water_end_h", 10)
      if (!alerts.waterWindowInverted) throw new Error("Inverted water window not detected")
      const startField = find(alerts, item => item.value === 20 && item.from === 0 && item.to === 23)
      const endField = find(alerts, item => item.value === 10 && item.from === 1 && item.to === 24)
      if (!startField || !endField) throw new Error("Inverted water window was hidden by coupled limits")
      store.set("water_end_h", 22)
      if (!find(alerts, item => item.value === 20 && item.to === 21)) throw new Error("Valid window lost its coupled limits")

      // Novidades: a versão mais nova aparece primeiro, com os itens dela.
      const news = find(general, item => item.objectName === "settingsChangelog")
      if (!news) throw new Error("What's new section missing")
      const heading = find(news, item => item.objectName === "settingsChangelogVersion")
      if (!heading || heading.text.indexOf("Version " + Quickshell.env("ISLAND_VERSION") + " · ") !== 0)
        throw new Error("What's new does not start at the current version: " + (heading ? heading.text : "none"))
      if (!find(news, item => typeof item.text === "string" && item.text === "•"))
        throw new Error("What's new has no items")

      // Redefinir tudo pede dois cliques e mantém os calendários.
      store.set("agenda_sources", { work: { name: "Work" } })
      const reset = find(general, item => item.objectName === "settingsResetAll")
      reset.clicked()
      if (store.value("water_start_h", 8) !== 20) throw new Error("Reset applied on the first click")
      reset.clicked()
      if (store.value("water_start_h", 8) !== 8 || !store.value("agenda_sources", {}).work)
        throw new Error("Reset did not restore defaults while keeping calendars")
      console.log("ISLAND_SETTINGS_PAGES_OK")
      Qt.quit()
    }
  }
}
