import QtQuick
import Quickshell
import "../../shell-plugin" as Island

// A pílula abre as Configurações com {page, screen}. No Omarchy 4.6.1 o
// targetScreen do OverlayWindow é só leitura e open() não pode tentar gravá-lo.
// Fecha no mesmo instante para a sobreposição quase não aparecer na tela.
ShellRoot {
  Island.Settings { id: settings }

  Timer {
    interval: 100
    running: true
    onTriggered: {
      const screen = Quickshell.screens.length ? Quickshell.screens[0].name : ""
      // Sem tela com nome, open() nem tentaria gravar targetScreen.
      if (!screen) throw new Error("No named screen to exercise the payload")
      settings.open(JSON.stringify({ page: "alerts", screen: screen }))
      const opened = settings.opened, page = settings.page
      settings.close()
      if (!opened || page !== "alerts") throw new Error("Settings did not open on the requested page")
      console.log("ISLAND_SETTINGS_OPEN_OK")
      Qt.quit()
    }
  }
}
