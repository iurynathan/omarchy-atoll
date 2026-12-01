import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "WeatherLocations.js" as Locations

Item {
  id: root
  required property var store
  required property var strings
  readonly property var saved: store.value("city", "")
  readonly property string savedLabel: Locations.label(Locations.place(saved))
    || (typeof saved === "string" ? saved.trim().slice(0,100) : "")
  implicitHeight: content.implicitHeight + Style.spacing.lg
  ColumnLayout {
    id: content
    width: parent.width
    spacing: Style.spacing.md
    RowLayout {
      Layout.fillWidth: true
      spacing: Style.spacing.lg
      ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.spacing.xs
        PanelText { text: root.strings.t("city"); font.pixelSize: Style.font.subtitle }
        PanelText {
          Layout.fillWidth: true
          text: root.savedLabel || root.strings.t("city.automatic")
          font.pixelSize: Style.font.bodySmall
        }
      }
      Button {
        text: root.strings.t("city.useAutomatic")
        visible: root.savedLabel !== ""
        enabled: !root.store.unreadable
        bordered: true
        focusable: true
        onClicked: { search.clear(); root.store.set("city","") }
      }
    }

    CitySearch {
      id: search
      Layout.fillWidth: true
      store: root.store
      strings: root.strings
      onSelected: place => root.store.set("city",place)
    }
  }
}
