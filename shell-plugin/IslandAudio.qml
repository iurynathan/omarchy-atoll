import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire

// Follow the same physical output used by Omarchy's volume keys.
Item {
 id:root
 readonly property var defaultSink:Pipewire.defaultAudioSink
 property string resolvedName:""
 readonly property var output: {
  if(!defaultSink)return null
  if(String(defaultSink.name).indexOf("alsa_output.")===0)return defaultSink
  var nodes=Pipewire.nodes.values
  for(var i=0;i<nodes.length;i++)if(nodes[i].name===resolvedName)return nodes[i]
  return null
 }
 readonly property bool available:!!(output&&output.audio)
 readonly property real volume:available?(output.audio.muted?0:output.audio.volume):0
 function setVolume(value) {
  if(!available||typeof value!=="number"||!isFinite(value))return
  output.audio.muted=false
  output.audio.volume=Math.max(0,Math.min(1,value))
 }
 PwObjectTracker { objects:root.output?[root.output]:[] }
 onDefaultSinkChanged:{resolvedName="";resolve.restart()}
 Component.onCompleted:resolve.restart()
 Connections { target:Pipewire.nodes; function onValuesChanged(){resolve.restart()} }
 Connections { target:Pipewire.linkGroups; function onValuesChanged(){resolve.restart()} }
 Timer { id:resolve; interval:100; onTriggered:if(root.defaultSink&&String(root.defaultSink.name).indexOf("alsa_output.")!==0&&!probe.running)probe.running=true }
 Process {
  id:probe
  property var requestedSink:null
  command:["omarchy","audio","output","sink"]
  onStarted:requestedSink=root.defaultSink
  stdout:StdioCollector { onStreamFinished:if(probe.requestedSink===root.defaultSink)root.resolvedName=text.trim() }
  onExited:function(code,status){if(probe.requestedSink!==root.defaultSink)resolve.restart()}
 }
}
