import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ExpandedModel.js" as Model

ColumnLayout {
  id: root
  required property var store
  required property var strings
  readonly property var cities: Model.cities(store.value("world_cities", Model.defaultCities))
  property bool editing: false
  property int editIndex: -1
  property var original: null
  property var draft: null
  spacing: Style.spacing.sm

  function begin(index) {
    editIndex = index
    original = index >= 0 ? cities[index] : null
    choose(original)
    editing = true
  }
  function choose(city) {
    draft = city
    nameInput.text = city ? city.name : ""
  }
  function cancel() {
    editing = false
    editIndex = -1
    original = null
    draft = null
  }
  function remove(index) {
    const next = cities.slice()
    next.splice(index, 1)
    cancel()
    store.set("world_cities",next)
  }
  readonly property string name: nameInput.text.trim()
  readonly property bool canSave: !!draft && !!name && !store.unreadable
    && (editIndex < 0 ? cities.length < 12 : cities[editIndex]?.name === original?.name && cities[editIndex]?.zone === original?.zone)
    && !cities.some((item,i) => i !== editIndex && item.name === name && item.zone === draft.zone)
  function save() {
    if (!canSave) return
    const next = cities.slice()
    next[editIndex < 0 ? next.length : editIndex] = {name:name, zone:draft.zone}
    cancel()
    store.set("world_cities", next)
  }

  PanelText { text: root.strings.t("world_cities"); font.pixelSize: Style.font.subtitle }
  Repeater {
    model: root.cities
    delegate: RowLayout {
      id: row
      required property int index
      required property var modelData
      Layout.fillWidth: true
      ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        PanelText { Layout.fillWidth: true; text: row.modelData.name }
        PanelText { Layout.fillWidth: true; text: row.modelData.zone; font.pixelSize: Style.font.caption }
      }
      Button {
        text: root.strings.t("world.edit")
        Accessible.name: text+" · "+row.modelData.name
        focusable:true; enabled:!root.store.unreadable
        onClicked:root.begin(row.index)
      }
      // Remover apaga a cidade salva: pede um segundo clique.
      Button {
        id:removeCity
        property bool armed:false
        text:root.strings.t(armed?"world.removeConfirm":"world.remove")
        Accessible.name:text+" · "+row.modelData.name
        objectName:"cityRemove"+row.index
        selected:armed
        accent:armed?Commons.Color.urgent:Commons.Color.accent
        focusable:true; enabled:!root.store.unreadable
        onClicked:{if(!armed){armed=true;removeCityDisarm.restart();return}armed=false;root.remove(row.index)}
        Timer { id:removeCityDisarm;interval:4000;onTriggered:removeCity.armed=false }
      }
    }
  }
  PanelText { visible: root.cities.length >= 12; text: root.strings.t("world.limit"); font.pixelSize: Style.font.bodySmall }
  Button {
    visible: !root.editing
    text:root.strings.t("world.add")
    enabled:!root.store.unreadable && root.cities.length < 12
    bordered:true; focusable:true
    onClicked:root.begin(-1)
  }
  Loader {
    Layout.fillWidth:true
    active:root.editing
    visible:active
    sourceComponent: CitySearch {
      store:root.store; strings:root.strings; requireZone:true
      onSelected: place => root.choose({name:place.name, zone:place.zone})
    }
  }
  TextField {
    id:nameInput
    Layout.fillWidth:true
    visible:root.editing && !!root.draft
    maximumLength:100
    placeholderText:root.strings.t("world.displayName")
    Accessible.name:placeholderText
  }
  Repeater {
    model:root.draft ? [root.draft] : []
    WorldClock {
      required property var modelData
      Layout.fillWidth:true
      city:root.name || modelData.name; zone:modelData.zone
      language:root.strings.language; localLabel:root.strings.t("world.local")
      active:visible; clock24h:root.store.value("clock_24h",true)===true
    }
  }
  RowLayout {
    visible:root.editing
    Button {
      text:root.strings.t("world.save")
      enabled:root.canSave; focusable:true; bordered:true
      onClicked:root.save()
    }
    Button { text:root.strings.t("color.cancel"); focusable:true; onClicked:root.cancel() }
  }
}
