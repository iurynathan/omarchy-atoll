import QtQuick
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "AgendaModel.js" as Agenda

Column {
 id: root
 required property var agenda
 required property var strings
 required property var store
 property bool adding: false
 property string feedback: ""
 spacing: Style.spacing.md

 SettingSection {
  width: parent.width
  title: root.strings.t("agenda.sources")
  Repeater {
   model: root.agenda ? root.agenda.sources : []
   delegate: Column {
    id: card
    required property var modelData
    width: parent.width
    spacing: Style.spacing.sm
    function update(values) {
     root.store.flush()
     root.agenda.updateSource(modelData.sourceId, values)
    }
    PanelText {
     width: parent.width
     text: (card.modelData.metadata.name || root.strings.t("agenda.defaultSource")) + " · "
           + root.strings.t("ical.status." + card.modelData.status)
           + (card.modelData.stale ? " · " + root.strings.t("ical.stale") : "")
           + (card.modelData.lastUpdated.getTime() > 0
              ? " · " + root.strings.t("agenda.updated").arg(card.modelData.lastUpdated.toLocaleString(Qt.locale(root.strings.language), Locale.ShortFormat)) : "")
    }
    Row {
     width: parent.width
     spacing: Style.spacing.sm
     TextField {
      width: (parent.width - Style.space(140)) / 2
      placeholderText: root.strings.t("agenda.sourceName")
      text: card.modelData.metadata.name || ""
      maximumLength: 60
      onEditingFinished: if (text.trim() && text.trim() !== card.modelData.metadata.name) card.update({name:text.trim()})
     }
     TextField {
      width: (parent.width - Style.space(140)) / 2
      placeholderText: root.strings.t("agenda.sourceAccount")
      text: card.modelData.metadata.account || ""
      maximumLength: 80
      onEditingFinished: if (text.trim() !== (card.modelData.metadata.account || "")) card.update({account:text.trim(), openAccount:false, copyAccount:false})
     }
     ColorField {
      strings: root.strings
      configKey: "calendar"
      fallback: card.modelData.sourceColor
      store: QtObject {
       function value(key, fallback) { return card.modelData.sourceColor }
       function set(key, value) {
        var match = /^rgba?\((\d+),\s*(\d+),\s*(\d+)/.exec(String(value))
        if (match) value = "#" + match.slice(1,4).map(part => ("0" + Number(part).toString(16)).slice(-2)).join("")
        if (/^#[0-9a-f]{6}$/i.test(String(value))) card.update({color:String(value)})
       }
      }
     }
    }
    SettingRow {
     width: parent.width
     visible: !!Agenda.accountEmail(card.modelData.metadata.account)
     title: root.strings.t("agenda.openAccount")
     description: root.strings.t("agenda.openAccountHint")
     IslandToggle {
      objectName: "agendaOpenAccount"
      checked: card.modelData.metadata.openAccount === true
      onToggled: card.update({openAccount:!checked})
     }
    }
    SettingRow {
     width: parent.width
     visible: !!Agenda.accountEmail(card.modelData.metadata.account) && card.modelData.metadata.openAccount === true
     title: root.strings.t("agenda.copyAccount")
     description: root.strings.t("agenda.copyAccountHint")
     IslandToggle {
      objectName: "agendaCopyAccount"
      checked: card.modelData.metadata.copyAccount === true
      onToggled: card.update({copyAccount:!checked})
     }
    }
    PanelText {
     width: parent.width
     visible: !Agenda.accountEmail(card.modelData.metadata.account)
     text: root.strings.t("agenda.accountEmailHint")
     color: Qt.darker(Commons.Color.menu.text, 1.25)
     font.pixelSize: Style.font.bodySmall
     wrapMode: Text.Wrap
    }
    Row {
     spacing: Style.spacing.md
     Button {
      text: root.strings.t(card.modelData.metadata.reminders === false ? "agenda.remindersOff" : "agenda.remindersOn")
      focusable: true
      onClicked: card.update({reminders:card.modelData.metadata.reminders === false})
     }
     Button {
      text: root.strings.t("ical.refresh")
      enabled: (card.modelData.connected && card.modelData.enabled || card.modelData.status === "keyring-error") && !card.modelData.busy
      focusable: true
      onClicked: card.modelData.refresh()
     }
     Button {
      property bool confirm: false
      text: root.strings.t(confirm ? "agenda.confirmRemove" : "ical.disconnect")
      enabled: !card.modelData.busy && (card.modelData.connected || card.modelData.status === "disconnected")
      focusable: true
      onClicked: {
       if (!confirm) { confirm = true; reset.start(); return }
       confirm = false
       root.store.flush()
       if(card.modelData.connected)card.modelData.disconnectCalendar()
       else root.agenda.updateSource(card.modelData.sourceId,null)
      }
      Timer {id: reset;interval:4000;onTriggered:parent.confirm=false}
     }
    }
   }
  }
  Button {
   text: root.strings.t("agenda.add")
   bordered: true
   focusable: true
   enabled: !!root.agenda && root.agenda.canAdd
   visible: !root.adding
   onClicked: { root.feedback = ""; root.adding = true; nameField.forceActiveFocus() }
  }
  Column {
   width: parent.width
   visible: root.adding
   spacing: Style.spacing.sm
   TextField { id:nameField;width:parent.width;placeholderText:root.strings.t("agenda.sourceName");maximumLength:60 }
   TextField { id:accountField;width:parent.width;placeholderText:root.strings.t("agenda.sourceAccount");maximumLength:80 }
   TextField { id:urlField;width:parent.width;placeholderText:"https://…";password:true;maximumLength:2048 }
   PanelText { width:parent.width;text:root.strings.t("agenda.urlHint");color:Qt.darker(Commons.Color.menu.text, 1.25);font.pixelSize:Style.font.bodySmall }
   Row {
    spacing: Style.spacing.sm
    Button {
     text: root.strings.t("ical.connect")
     bordered:true
     focusable:true
     enabled: !!root.agenda && root.agenda.canAdd && !!nameField.text.trim() && !!urlField.text.trim()
     onClicked: {
      root.store.flush()
      root.feedback = root.agenda.addSource(nameField.text, accountField.text, urlField.text)
      if (!root.feedback) { nameField.text=""; accountField.text=""; urlField.text=""; root.adding=false }
     }
    }
    Button {text:root.strings.t("agenda.cancel");focusable:true;onClicked:{urlField.text="";root.adding=false;root.feedback=""}}
   }
  }
  PanelText {
   width: parent.width
   visible: text !== ""
   text: !root.agenda ? "" : root.feedback ? root.strings.t(root.feedback)
       : root.agenda.pending ? root.strings.t("ical.status.loading")
       : root.agenda.sources.length >= 10 ? root.strings.t("agenda.sourceLimit")
       : !root.agenda.connected && !root.adding ? root.strings.t("ical.status."+root.agenda.status) : ""
  }
 }
}
