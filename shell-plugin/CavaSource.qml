import QtQuick
import Quickshell.Io
import "ServiceModel.js" as Model
Item {
 id:root
 property bool active:false
 property bool available:false
 property var levels:[0,0,0,0,0]
 property string error:""
 Component.onCompleted:check.running=true
 function refreshAvailability(){if(!check.running)check.running=true}
 Process { id:check; command:["test","-x","/usr/bin/cava"]; onExited:function(code,status){root.available=code===0} }
 Process {
  id:cava
  command:["cava","-p",String(Qt.resolvedUrl("cava.conf")).replace(/^(file|qs):\/\//,"")]
  running:root.active&&root.available
  stdout:SplitParser { onRead:function(line){var next=Model.levels(line);if(next)root.levels=next} }
  stderr:StdioCollector { onStreamFinished:if(text.trim())root.error=text.trim().slice(0,300) }
  onExited:function(code,status){root.levels=[0,0,0,0,0];if(root.active&&code!==0){root.error="Cava failed";root.available=false}}
 }
}
