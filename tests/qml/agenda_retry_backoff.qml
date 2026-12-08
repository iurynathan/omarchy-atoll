import QtQuick
import Quickshell
import "../../shell-plugin" as Island

// Link revogado: todo download falha. As novas tentativas se espaçam (1, 2, 4 e 8
// vezes retryInterval) e depois só sobra o ciclo normal, em vez de uma por minuto.
ShellRoot {
  QtObject {
    id: config
    function value(key, fallback) { return fallback }
  }

  Island.AgendaFeed {
    id: agenda
    store: config
    retryInterval: 100
  }

  // 100 + 200 + 400 + 800 ms = 1,5 s; a janela de 3 s teria ~30 downloads com a regra antiga.
  Timer {
    interval: 3000
    running: true
    onTriggered: {
      if (agenda.status !== "fetch-error") throw new Error("Feed should still be failing: " + agenda.status)
      console.log("ISLAND_AGENDA_BACKOFF_OK")
      Qt.quit()
    }
  }
}
