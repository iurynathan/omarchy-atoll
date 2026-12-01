import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "WeatherLocations.js" as Locations

Item {
  id: root
  required property var store
  required property var strings
  property bool requireZone: false
  signal selected(var place)
  readonly property int limit: 6
  property var request: null
  property var results: []
  property string status: ""
  readonly property string query: Locations.cityQuery(searchInput.text)
  readonly property bool readyToSearch: !store.unreadable && query !== ""

  implicitHeight: content.implicitHeight + Style.spacing.lg

  function cancelSearch() {
    debounce.stop()
    timeout.stop()
    if (!request) return
    const pending = request
    request = null
    pending.abort()
  }
  function search() {
    if (!readyToSearch) return
    cancelSearch()
    results = []
    status = "city.searching"
    const xhr = new XMLHttpRequest()
    request = xhr
    xhr.open("GET", Locations.searchUrl(query, limit, strings.language))
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr) return
      root.request = null
      timeout.stop()
      if (xhr.status !== 200 || xhr.responseText.length > 262144) {
        root.status = "city.searchError"
        return
      }
      try {
        const data = JSON.parse(xhr.responseText)
        if (!data || data.error) throw new Error("Invalid geocoding response")
        root.results = Locations.matches(data, root.limit, requireZone)
        root.status = root.results.length ? "" : "city.noResults"
      } catch (error) {
        root.status = "city.searchError"
      }
    }
    timeout.start()
    xhr.send()
  }
  function apply(value) {
    if (store.unreadable) return
    selected(value)
    clear()
    searchInput.forceActiveFocus()
  }
  function clear() {
    cancelSearch()
    results = []
    status = ""
    searchInput.text = ""
  }
  Component.onDestruction: cancelSearch()

  Timer { id: debounce; interval: 400; onTriggered: root.search() }
  Timer {
    id: timeout
    interval: 10000
    onTriggered: { root.cancelSearch(); root.status = "city.searchError" }
  }

  ColumnLayout {
    id: content
    width: parent.width
    anchors.top: parent.top
    anchors.topMargin: Style.spacing.sm
    spacing: Style.spacing.md

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.spacing.md
      TextField {
        id: searchInput
        objectName: root.requireZone ? "islandWorldCitySearch" : "islandCitySearch"
        Layout.fillWidth: true
        maximumLength: 100
        enabled: !root.store.unreadable
        placeholderText: root.strings.t("city.searchHint")
        Accessible.name: placeholderText
        onTextEdited: {
          root.cancelSearch()
          root.results = []
          root.status = ""
          if (root.readyToSearch && root.query.length >= 3) debounce.restart()
        }
        onAccepted: root.search()
      }
      Button {
        text: root.strings.t("city.search")
        enabled:root.readyToSearch
        bordered: true
        focusable: true
        onClicked: root.search()
      }
    }

    PanelText {
      Layout.fillWidth: true
      visible: root.status !== ""
      text: visible ? root.strings.t(root.status) : ""
      color: root.status === "city.searchError" ? Commons.Color.urgent : Commons.Color.menu.text
      font.pixelSize: Style.font.bodySmall
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.spacing.xs
      visible: root.results.length > 0
      Repeater {
        model: root.results
        delegate: QQC.AbstractButton {
          id: result
          required property var modelData
          Layout.fillWidth: true
          implicitHeight: Style.spacing.controlHeight
          text: Locations.label(modelData)
          Accessible.name: text
          focusPolicy: Qt.StrongFocus
          hoverEnabled: true
          onClicked: root.apply(modelData)

          background: BorderSurface {
            radius: Style.cornerRadius
            color: Style.controlFill(result.activeFocus,result.hovered,Commons.Color.menu.text,Commons.Color.accent)
            borderSpec: Border.controlSpec(result.activeFocus?"focus":result.hovered?"hover-cursor":"normal",
              Commons.Color.menu.text,Commons.Color.accent)
          }
          contentItem: PanelText {
            text: result.text
            leftPadding: Style.spacing.controlPaddingX
            rightPadding: Style.spacing.controlPaddingX
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
          }
        }
      }
    }
  }
}
