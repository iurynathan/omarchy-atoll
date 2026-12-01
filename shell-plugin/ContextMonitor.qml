import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.Commons

Item {
  id: root
  property bool watchRecording: false
  property bool testInCall: false
  property bool testScreenSharing: false
  property bool recordingScreen: false

  readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []
  readonly property var nodeNames: {
    const names = []
    for (let i = 0; i < nodes.length; i++) {
      if (nodes[i] && nodes[i].name) names.push(String(nodes[i].name))
    }
    return names
  }

  readonly property bool micActive: {
    const source = Pipewire.defaultAudioSource
    if (source && source.audio && source.audio.muted) return false
    for (let i = 0; i < nodes.length; i++) {
      const node = nodes[i]
      if (!node || !node.isStream || node.isSink !== false || node.audio?.muted) continue
      const name = String(node.name || "")
      if (!node.audio) continue
      if (AudioNodes.isShellLevelMeter(name) || AudioNodes.platformHides(name, nodeNames)) continue
      return true
    }
    return false
  }

  readonly property bool portalSharing: {
    for (let i = 0; i < nodes.length; i++) {
      const node = nodes[i]
      if (!node) continue
      const name = String(node.name || "").toLowerCase()
      if (name.indexOf("xdph-streaming") >= 0 || name.indexOf("gsr-") === 0 || name.indexOf("wf-recorder") >= 0) {
        return true
      }
    }
    return false
  }

  readonly property bool inCall: testInCall || micActive
  readonly property bool screenSharing: testScreenSharing || portalSharing || (watchRecording && recordingScreen)

  PwObjectTracker {
    objects: Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : []
  }

  onWatchRecordingChanged: {
    if (!watchRecording) recordingScreen = false
    else checkRecording()
  }

  function checkRecording() {
    if (!watchRecording || recorderStatus.running) return
    recorderStatus.running = true
  }

  Timer {
    interval: 3000
    repeat: true
    running: root.watchRecording
    onTriggered: root.checkRecording()
  }

  Process {
    id: recorderStatus
    command: ["omarchy-capture-screenrecording", "--status"]
    onExited: function(code) {
      root.recordingScreen = code === 0
    }
  }
}
