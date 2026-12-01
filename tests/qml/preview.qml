import QtQuick
import Quickshell
import qs.Commons as Commons
import "../../shell-plugin" as Island

ShellRoot {
  QtObject {
    id: store
    property int writes: 0
    property var data: ({
      bar_layout: [
        { id: "clock", enabled: true },
        { id: "title", enabled: false },
        { id: "art", enabled: true },
        { id: "volume", enabled: true },
        { id: "eq", enabled: true }
      ]
    })
    function value(key, fallback) { return data[key] === undefined ? fallback : data[key] }
    function set(key, value) { writes++ }
  }

  QtObject {
    id: strings
    property string language: "en"
    function t(key) { return key }
  }

  Island.PillDemo {
    id: demo
    store: store
    strings: strings
    selectedIndex: 1
    availableWidth: 900
    screenWidth: 1920
  }

  function renderer() {
    for (let i = 0; i < demo.children.length; i++) {
      if (demo.children[i].state) return demo.children[i]
    }
    throw new Error("Shared renderer missing")
  }

  Timer {
    interval: 300
    running: true
    onTriggered: {
      if (!demo.selectedHidden || demo.previewLayout[1].enabled !== true || store.data.bar_layout[1].enabled !== false)
        throw new Error("Preview changed enabled state")
      const pill = renderer()
      if (pill.pieces.length !== 5 || !pill.state.player.isPlaying || pill.art.length === 0)
        throw new Error("Inactive examples missing")
      const surface = pill.children.find(item => item.objectName === "islandPillBackground")
      if (!surface || surface.visible || !Qt.colorEqual(pill.foreground, Commons.Color.bar.text))
        throw new Error("Preview default does not use the bar appearance")
      store.data = Object.assign({}, store.data, {
        bg_color_override: true,
        bg_color: "#743190",
        text_color_override: true,
        text_color: "#eedd22"
      })
      if (!surface.visible || surface.border.width !== 1
          || !Qt.colorEqual(surface.color, "#743190")
          || !Qt.colorEqual(pill.foreground, "#eedd22"))
        throw new Error("Preview did not retain custom colors and border")
      if (pill.width > 900 || pill.height !== pill.barSize)
        throw new Error("Preview geometry invalid")
      pill.actionRequested("next")
      pill.timeRequested({ id: "time" })
      pill.noticeRequested("water")
      demo.scenario = "notification"
    }
  }

  Timer {
    interval: 500
    running: true
    onTriggered: {
      if (renderer().noticeData.kind !== "notification") throw new Error("Notification example missing")
      demo.scenario = "music"
    }
  }

  Timer {
    interval: 700
    running: true
    onTriggered: {
      if (renderer().noticeData.kind !== "track") throw new Error("Music example missing")
      demo.scenario = "water"
    }
  }

  Timer {
    interval: 900
    running: true
    onTriggered: {
      if (renderer().noticeData.kind !== "water") throw new Error("Water example missing")
      demo.scenario = "agenda"
    }
  }

  Timer {
    interval: 1100
    running: true
    onTriggered: {
      if (renderer().noticeData.kind !== "agenda" || store.writes !== 0)
        throw new Error("Preview caused a side effect")
      console.log("ISLAND_PREVIEW_OK")
      Qt.quit()
    }
  }
}
