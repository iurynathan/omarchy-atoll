import QtQuick
import Quickshell
import Quickshell.Io
import "ExpandedModel.js" as Model

Item {
  id: root
  property var state: Model.waterState(null,new Date())
  property bool loaded: false
  property bool unreadable: false
  property string error: ""
  readonly property string directory:(Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/linux-island"
  // Caminho do arquivo com ~ no lugar da home, para a mensagem de erro.
  readonly property string displayPath: {
    var path = directory + "/water.json", home = Quickshell.env("HOME")
    return home && path.indexOf(home + "/") === 0 ? "~" + path.slice(home.length) : path
  }
  Process {
    command:["mkdir","-p",root.directory]; running:true
    onExited:function(code,status) { if(code!==0){root.unreadable=true;root.error="Water directory unavailable"} }
  }
  readonly property int consumed: Model.waterState(state,new Date()).consumed
  function change(amount) {
    if (!loaded || unreadable || !Number.isInteger(amount) || Math.abs(amount) < 50 || Math.abs(amount) > 1500) return
    state = Model.drink(state,amount,new Date())
    file.setText(JSON.stringify(state,null,2))
  }
  // Tira a última dose registrada; sem histórico (arquivo antigo), um copo.
  function undo(fallback) {
    if (!loaded || unreadable || consumed <= 0) return
    state = Model.undoDrink(state, Math.max(50, Math.min(1500, Number(fallback) || 250)), new Date())
    file.setText(JSON.stringify(state,null,2))
  }
  function snooze(minutes) {
    if(!loaded||unreadable||!Number.isInteger(minutes)||minutes<1||minutes>120)return
    var next=Model.waterState(state,new Date());next.snooze_until=Date.now()/1000+minutes*60;state=next
    file.setText(JSON.stringify(state,null,2))
  }
  function resetToday() {
    if(!loaded||unreadable)return
    state=Model.waterState(null,new Date());file.setText(JSON.stringify(state,null,2))
  }
  Timer { interval:60000; running:true; repeat:true; onTriggered: root.state = Model.waterState(root.state,new Date()) }
  FileView {
    id: file
    path: root.directory+"/water.json"
    watchChanges:true; atomicWrites:true; printErrors:false
    onLoaded: {
      try { root.state = Model.waterState(JSON.parse(text()),new Date()); root.unreadable = false }
      catch (e) { root.unreadable = true; root.error = "Invalid water state" }
      root.loaded = true
    }
    onLoadFailed: function(error) { root.loaded = true; root.unreadable = error !== FileViewError.FileNotFound; root.error = root.unreadable ? "Water state unavailable" : "" }
    onSaveFailed: function(error) { root.error = "Water state could not be saved"; root.unreadable = true; reload() }
    onFileChanged: reload()
  }
}
