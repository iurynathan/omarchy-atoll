import QtQuick
import Quickshell
import "../../shell-plugin" as Island

ShellRoot {
  QtObject {
    id: store
    property var data: ({ bar_layout: [{ id: "date", enabled: true }] })
    function value(key, fallback) { return data[key] === undefined ? fallback : data[key] }
    function set(key, value) {
      const next = Object.assign({}, data)
      next[key] = value
      data = next
    }
  }

  QtObject {
    id: strings
    property string language: "en"
    function t(key) { return key === "piece.fontLimit" ? "8–%1" : key }
  }

  Island.Inspector {
    id: inspector
    width: 950
    store: store
    strings: strings
    index: 0
  }

  function find(item, name) {
    if (item.objectName === (name || "pieceEditor")) return item
    const kids = item.children || []
    for (let i = 0; i < kids.length; i++) {
      const found = find(kids[i], name)
      if (found) return found
    }
    return null
  }

  Timer {
    interval: 200
    running: true
    onTriggered: {
      inspector.edit("font_size", 20)
      if (store.data.bar_layout[0].font_size !== 20) throw new Error("Font option not saved")
      inspector.edit("font_size", 999)
      if (store.data.bar_layout[0].font_size !== 20) throw new Error("Out-of-range font accepted")
      inspector.edit("font_size", undefined)
      if (store.data.bar_layout[0].font_size !== undefined) throw new Error("Inheritance not restored")
      inspector.edit("year_format", "yyyy")
      inspector.edit("color", "rgba(68,170,136,0.42)")
      if (store.data.bar_layout[0].year_format !== "yyyy"
          || store.data.bar_layout[0].color !== "rgba(68,170,136,0.42)")
        throw new Error("Piece options not saved")
      // Restaurar pede dois cliques e um clique armado não vale para outra peça.
      const reset = find(inspector, "pieceReset")
      reset.clicked()
      if (store.data.bar_layout[0].year_format !== "yyyy") throw new Error("Reset applied on the first click")
      inspector.index = -1
      inspector.index = 0
      reset.clicked()
      if (store.data.bar_layout[0].year_format !== "yyyy") throw new Error("Armed reset survived a piece change")
      reset.clicked()
      if (JSON.stringify(store.data.bar_layout) !== '[{"id":"date","enabled":true}]')
        throw new Error("Reset changed the layout or kept styling")
      console.log("ISLAND_PIECE_EDITOR_OK")
      Qt.quit()
    }
  }
}
