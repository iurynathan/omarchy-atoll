import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "ExpandedModel.js" as Model

Column {
  id: root
  required property var store
  required property var strings
  readonly property var order: Model.homeOrder(store.value("home_order", []))
  readonly property var labels: ({weather:"section.weather", media:"page.media", upnext:"home.upNext",
                                  focus:"home.focus", quiet:"notif_dnd", calendar:"section.calendar", world:"home.worldClocks"})
  spacing: Style.spacing.xs

  function move(id, direction) {
    const next = order.slice()
    const from = next.indexOf(id)
    const to = from + direction
    if (from < 0 || to < 0 || to >= next.length) return
    next.splice(from, 1)
    next.splice(to, 0, id)
    store.set("home_order", next)
    Qt.callLater(function() {
      const row = rows.itemAt(to)
      if (row) row.focusMove(direction)
    })
  }

  Repeater {
    id: rows
    model: root.order
    delegate: RowLayout {
      id: row
      required property string modelData
      required property int index
      readonly property string label: root.strings.t(root.labels[modelData])
      width: root.width
      spacing: Style.spacing.md
      function focusMove(direction) {
        const preferred = direction < 0 ? up : down
        const alternate = direction < 0 ? down : up
        if (preferred.enabled) preferred.forceActiveFocus()
        else alternate.forceActiveFocus()
      }
      PanelText { Layout.fillWidth: true; text: row.label }
      Button {
        id: up
        text: "↑"
        tooltipText: root.strings.t("home.moveUp").arg(row.label)
        Accessible.name: tooltipText
        focusable: true
        enabled: !root.store.unreadable && row.index > 0
        onClicked: root.move(row.modelData, -1)
      }
      Button {
        id: down
        text: "↓"
        tooltipText: root.strings.t("home.moveDown").arg(row.label)
        Accessible.name: tooltipText
        focusable: true
        enabled: !root.store.unreadable && row.index < root.order.length-1
        onClicked: root.move(row.modelData, 1)
      }
      IslandToggle {
        checked: Model.showsOnHome(root.store,row.modelData)
        enabled: !root.store.unreadable
        Accessible.name: row.label
        onToggled: Model.setHomeVisibility(root.store,row.modelData,!checked)
      }
    }
  }
}
