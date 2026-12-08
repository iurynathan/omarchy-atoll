import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.Commons
import "ServiceModel.js" as Model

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

  readonly property var capture: Model.capture(Pipewire.defaultAudioSource, nodes, function(name) {
    return AudioNodes.isShellLevelMeter(name) || AudioNodes.platformHides(name, nodeNames)
  })
  readonly property bool micActive: capture.active
  readonly property bool micMuted: capture.muted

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
