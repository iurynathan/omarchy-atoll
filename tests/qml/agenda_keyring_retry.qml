import QtQuick
import Quickshell
import "../../shell-plugin" as Island

// Chaveiro travado no boot: o secret-tool sai com 1 nas primeiras leituras.
// locked escreve na saída de erro; ical-url não escreve nada, mas está cadastrada
// (nome em agenda_sources); os outros espaços do serviço estão vazios e não
// devem ser lidos de novo.
ShellRoot {
  QtObject {
    id: config
    function value(key, fallback) { return fallback }
  }
  Island.ConfigStore { id: store }

  Island.AgendaFeed { id: locked; sourceId: "locked"; store: config; retryInterval: 100 }
  Island.AgendaService { id: service; store: store }

  // Antes de qualquer leitura terminar: os processos só saem no laço de eventos.
  Component.onCompleted: { for (const feed of service.feeds) feed.retryInterval = 100 }

  property bool sawKeyringError: false
  property bool sawDisconnected: false

  Timer {
    interval: 20
    running: true
    repeat: true
    onTriggered: {
      if (locked.status === "keyring-error") sawKeyringError = true
      const named = service.feeds[0]
      if (!named) return
      if (named.initialized && !named.connected && named.status === "disconnected") sawDisconnected = true
    }
  }

  Timer {
    interval: 2500
    running: true
    onTriggered: {
      const named = service.feeds[0]
      if (!sawKeyringError) throw new Error("Keyring failure was shown as " + locked.status)
      if (!sawDisconnected) throw new Error("Missing item was not reported as disconnected")
      for (const feed of [locked, named])
        if (!feed.connected || feed.status !== "ready" || feed.events.length !== 1)
          throw new Error(feed.sourceId + " did not reconnect: " + feed.status)
      if (service.feeds.slice(1).some(feed => feed.connected || feed.status !== "disconnected"))
        throw new Error("Empty slot changed")
      console.log("ISLAND_AGENDA_KEYRING_RETRY_OK")
      Qt.quit()
    }
  }
}
