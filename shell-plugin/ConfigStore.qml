import QtQuick
import Quickshell
import Quickshell.Io

// Configuração compartilhada pelo painel, pílula e serviços QML.
Item {
  id: root

  readonly property string directory: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/linux-island"
  readonly property string path: directory + "/config.json"
  property var data: ({})
  property bool loaded: false
  property bool unreadable: false
  property bool active: true
  property string lastWrittenRaw: ""

  // Um objeto novo a cada mudança: bindings que leem data[...] só reavaliam
  // quando a propriedade inteira é reatribuída.
  function value(key, fallback) {
    var v = root.data[key]
    return v === undefined ? fallback : v
  }

  function set(key, v) {
    var values = ({})
    values[key] = v
    update(values)
  }

  function update(values) {
    if (root.unreadable) return
    var next = Object.assign({}, root.data, values)
    if (JSON.stringify(next) === JSON.stringify(root.data)) return
    root.data = next
    saveTimer.restart()
  }

  // Troca o arquivo inteiro (Redefinir tudo). A ilha relê e o que faltar
  // volta ao padrão dela.
  function replaceAll(values) {
    if (root.unreadable) return
    root.data = values
    saveTimer.stop()
    root.save()
  }

  function flush() {
    if (!saveTimer.running) return
    saveTimer.stop()
    root.save()
  }

  function save() {
    if (root.unreadable) return
    if (!root.directoryReady) { createDirectory.running=true; return }
    var serialized = JSON.stringify(root.data, null, 2)
    root.lastWrittenRaw = serialized
    file.setText(serialized)
  }

  property bool directoryReady:false
  Process {
    id:createDirectory
    command:["mkdir","-p",root.directory]
    onExited:function(code) {
      root.directoryReady=code===0
      if(root.directoryReady)root.save()
      else root.unreadable=true
    }
  }

  // Junta toques rápidos (setas, digitação) numa só gravação.
  Timer { id: saveTimer; interval: 180; onTriggered: root.save() }

  FileView {
    id: file
    path: root.active?root.path:""
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: {
      if (saveTimer.running) return  // a gravação pendente é a mais nova
      root.directoryReady=true
      var raw = text()
      if (root.loaded && raw === root.lastWrittenRaw) return
      try {
        var parsed = JSON.parse(raw || "{}")
        if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed)) throw "not an object"
        root.lastWrittenRaw = JSON.stringify(parsed, null, 2)
        if (JSON.stringify(parsed) !== JSON.stringify(root.data)) {
          root.data = parsed
        }
        root.unreadable = false
      } catch (e) {
        // Nunca sobrescrever um arquivo que não entendemos.
        console.warn("island-settings: config.json ilegível, sem gravar:", e)
        root.unreadable = true
      }
      root.loaded = true
    }
    onLoadFailed: function(error) {
      root.data = ({})
      root.unreadable = error !== FileViewError.FileNotFound
      root.loaded = true
    }
    onSaveFailed: root.unreadable=true
    onFileChanged: if(root.active)reload()
  }
}
