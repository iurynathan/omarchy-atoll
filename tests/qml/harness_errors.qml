import QtQuick
import Quickshell
import "../../shell-plugin/ServiceModel.js" as Model

// Controle do harness: os erros abaixo não derrubam o qs e o marcador sai,
// mas o teste de runtime precisa falhar por causa deles.
ShellRoot {
  id: root
  // Avisos do Qt que não são exceção JS: atribuição inválida e ciclo de binding.
  property var empty: ({})
  property bool unassigned: empty.missing
  property int first: second
  property int second: first + 1
  Timer {
    interval: 50
    running: true
    onTriggered: { throw new Error("x") }
  }

  Timer {
    interval: 80
    running: true
    onTriggered: { throw new TypeError() }
  }

  Timer {
    interval: 100
    running: true
    onTriggered: Model.nextWater(new Date(), {}, null)
  }

  Timer {
    interval: 120
    running: true
    onTriggered: { throw "texto lançado" }
  }

  Timer {
    interval: 130
    running: true
    onTriggered: { throw "Unable to assign calendar source" }
  }

  Timer {
    interval: 140
    running: true
    onTriggered: {
      const error = new Error("nome próprio")
      error.name = "ProbeError"
      throw error
    }
  }

  Timer {
    interval: 200
    running: true
    onTriggered: {
      console.warn("aviso permitido: fixture.qml[42:1]: Error: texto de log")
      console.log("ISLAND_HARNESS_ERRORS_OK")
      Qt.quit()
    }
  }
}
