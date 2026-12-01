import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "LayoutProfiles.js" as Profiles

ColumnLayout {
  id: root
  required property var store
  required property var strings
  signal applied()
  property bool opened: false
  property string selected: ""
  readonly property var profiles: Profiles.list(store.value("layout_profiles",[]))
  readonly property var selectedProfile: profiles.find(item=>item.name===selected) || null
  property string status: ""
  property string operation: ""
  property string pendingPath: ""
  property var pendingExport: null
  property string pendingDelete: ""
  readonly property bool writable: !store.unreadable && operation===""
  spacing: Style.spacing.md

  function saveProfile() {
    const name=Profiles.nameOf(nameInput.text)
    if (!name || !writable) return
    const values=Profiles.settings(store.data,true)
    if (!values) { status="profiles.invalid"; return }
    var next=profiles.slice(), index=next.findIndex(item=>item.name===name)
    if (index<0 && next.length>=Profiles.limit) { status="profiles.limit"; return }
    const profile={name:name,settings:values}
    if(index<0)next.push(profile)
    else next[index]=profile
    store.set("layout_profiles",next)
    select(name)
    status="profiles.saved"
  }
  function select(name) {
    selected=name
    picker.value=name
    nameInput.text=name
    pendingDelete=""
  }
  function applyProfile() {
    if (!writable || !selectedProfile) return
    store.update(selectedProfile.settings)
    applied()
    status="profiles.applied"
  }
  function removeProfile() {
    if (!writable || !selectedProfile) return
    if (pendingDelete!==selected) { pendingDelete=selected; return }
    store.set("layout_profiles",profiles.filter(item=>item.name!==selected))
    select("")
    status="profiles.deleted"
  }
  function transfer(action) {
    if (!writable || action==="export" && !selectedProfile) return
    if (action==="import" && profiles.length>=Profiles.limit) { status="profiles.limit"; return }
    const filePath=pathInput.text.trim()
    if (!filePath.startsWith("/") || !filePath.toLowerCase().endsWith(".json")) { status="profiles.pathInvalid"; return }
    pendingExport=action==="export"?selectedProfile:null
    operation=action
    status=""
    if (filePath===pendingPath) io.reload()
    else pendingPath=filePath
  }
  function finish(message) {
    operation=""
    pendingExport=null
    status=message
  }

  FileView {
    id: io
    path: root.pendingPath
    atomicWrites: true
    printErrors: false
    onLoaded: {
      if (root.operation==="export") { root.finish("profiles.exists"); return }
      if (root.operation!=="import") return
      const item=Profiles.parse(text())
      if (!item) { root.finish("profiles.invalid"); return }
      if (root.profiles.length>=Profiles.limit) { root.finish("profiles.limit"); return }
      const original=item.name
      var count=2
      while (root.profiles.some(existing=>existing.name===item.name))
        item.name=original.slice(0,42)+" ("+count++ +")"
      root.store.set("layout_profiles",root.profiles.concat([item]))
      root.select(item.name)
      root.finish("profiles.imported")
    }
    onLoadFailed: function(error) {
      if (root.operation==="") return
      if (root.operation==="export" && error===FileViewError.FileNotFound) {
        root.operation="writing"
        // Quickshell completes the failed read after this signal handler.
        Qt.callLater(function(){io.setText(Profiles.serialize(root.pendingExport))})
      } else root.finish("profiles.fileError")
    }
    onSaved: if (root.operation==="writing") root.finish("profiles.exported")
    onSaveFailed: if (root.operation==="writing") root.finish("profiles.fileError")
  }

  Button {
    text: root.strings.t("profiles.title")
    iconText: "\uf0c5"
    focusable: true
    bordered: true
    selected: root.opened
    onClicked: root.opened=!root.opened
  }

  ColumnLayout {
    Layout.fillWidth: true
    visible: root.opened
    spacing: Style.spacing.md

    RowLayout {
      Layout.fillWidth: true
      Dropdown {
        id: picker
        Layout.fillWidth: true
        value: ""
        options: [{value:"",label:root.strings.t("profiles.select")}].concat(root.profiles.map(item=>({value:item.name,label:item.name})))
        onChanged: function(value) { root.select(value) }
      }
      Button {
        text: root.strings.t("profiles.apply")
        enabled: root.writable && !!root.selectedProfile
        focusable: true
        bordered: true
        onClicked: root.applyProfile()
      }
      Button {
        text: root.strings.t(root.pendingDelete===""?"profiles.delete":"profiles.confirmDelete")
        enabled: root.writable && !!root.selectedProfile
        focusable: true
        onClicked: root.removeProfile()
      }
    }
    RowLayout {
      Layout.fillWidth: true
      TextField {
        id: nameInput
        objectName: "islandProfileName"
        Layout.fillWidth: true
        maximumLength: 48
        placeholderText: root.strings.t("profiles.name")
        Accessible.name: placeholderText
        onAccepted: root.saveProfile()
      }
      Button {
        text: root.strings.t(root.profiles.some(item=>item.name===Profiles.nameOf(nameInput.text))?"profiles.update":"profiles.save")
        enabled: root.writable && !!Profiles.nameOf(nameInput.text)
        focusable: true
        bordered: true
        onClicked: root.saveProfile()
      }
    }
    RowLayout {
      Layout.fillWidth: true
      TextField {
        id: pathInput
        objectName: "islandProfileFile"
        Layout.fillWidth: true
        maximumLength: 4096
        text: Quickshell.env("HOME")+"/omarchy-island-layout.json"
        Accessible.name: root.strings.t("profiles.path")
      }
      Button {
        text: root.strings.t("profiles.export")
        enabled: root.writable && !!root.selectedProfile
        focusable: true
        bordered: true
        onClicked: root.transfer("export")
      }
      Button {
        text: root.strings.t("profiles.import")
        enabled: root.writable
        focusable: true
        bordered: true
        onClicked: root.transfer("import")
      }
    }
    PanelText {
      Layout.fillWidth: true
      visible: root.status!==""
      text: visible ? root.strings.t(root.status) : ""
    }
  }
}
