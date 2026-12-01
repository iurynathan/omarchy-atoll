import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".."
import "../ServiceModel.js" as ServiceModel

Column {
 id: root
 required property var store
 property var services:null
 required property var strings
 // Uma janela invertida já salva aparece como está, ao lado do aviso; o
 // acoplamento de limites só vale para janelas válidas.
 readonly property bool waterWindowInverted: ServiceModel.integer(store.value("water_end_h", 22), 22, 1, 24) <= ServiceModel.integer(store.value("water_start_h", 8), 8, 0, 23)
 spacing: Style.spacing.huge
 onChildrenChanged: stretch()
 onWidthChanged: stretch()
 function stretch() {
   for (var i = 0; i < children.length; i++) children[i].width = width
 }
// Nomes e contas dos calendários não aparecem numa tela compartilhada.
CalendarConnection { visible:!(root.services&&root.services.presenting);width:parent.width;store:root.store;agenda:root.services?root.services.agenda:null;strings:root.strings }
PanelText { visible:!!root.services&&root.services.presenting===true;width:parent.width;text:root.strings.t("presentation.calendarsHidden");color:Qt.darker(Commons.Color.menu.text, 1.25) }
// Linhas que dependem de um interruptor só aparecem com ele ligado.
SettingSection { title: root.strings.t("section.agenda")
AlertTest { kind:"agenda";strings:root.strings;services:root.services }
SettingRow { title: root.strings.t("agenda_enabled"); 
IslandToggle { checked: root.store.value("agenda_enabled", true) === true; onToggled: root.store.set("agenda_enabled", !checked) }
}
SettingRow { visible: root.store.value("agenda_enabled", true) === true; title: root.strings.t("agenda_days"); 
NumberField { value: root.store.value("agenda_days", 7); from: 1; to: 30; onModified: function(v) { root.store.set("agenda_days", v) } }
}
SettingRow { visible: root.store.value("agenda_enabled", true) === true; title: root.strings.t("agenda_alert"); 
IslandToggle { checked: root.store.value("agenda_alert", true) === true; onToggled: root.store.set("agenda_alert", !checked) }
}
SettingRow { visible: root.store.value("agenda_enabled", true) === true && root.store.value("agenda_alert", true) === true; title: root.strings.t("agenda_lead_min"); 
NumberField { value: root.store.value("agenda_lead_min", 10); from: 0; to: 60; onModified: function(v) { root.store.set("agenda_lead_min", v) } }
}
SettingRow { visible: root.store.value("agenda_enabled", true) === true && root.store.value("agenda_alert", true) === true; title: root.strings.t("agenda_sound"); 
IslandToggle { checked: root.store.value("agenda_sound", true) === true; onToggled: root.store.set("agenda_sound", !checked) }
}
SettingRow { visible: root.store.value("agenda_enabled", true) === true && root.store.value("agenda_alert", true) === true && root.store.value("agenda_sound", true) === true; title: root.strings.t("agenda_sound_name"); 
Dropdown { width: Style.space(300); value: root.store.value("agenda_sound_name", "bell"); options: [{ value: "message-new-instant", label: root.strings.t("agenda_sound_name.message-new-instant") }, { value: "complete", label: root.strings.t("agenda_sound_name.complete") }, { value: "bell", label: root.strings.t("agenda_sound_name.bell") }, { value: "dialog-information", label: root.strings.t("agenda_sound_name.dialog-information") }, { value: "window-attention", label: root.strings.t("agenda_sound_name.window-attention") }, { value: "alarm-clock-elapsed", label: root.strings.t("agenda_sound_name.alarm-clock-elapsed") }]; onChanged: function(v) { root.store.set("agenda_sound_name", v) } }
}
SettingRow { visible: root.store.value("agenda_enabled", true) === true && root.store.value("agenda_alert", true) === true && root.store.value("agenda_sound", true) === true; title: root.strings.t("agenda_sound_volume"); 
NumberField { value: root.store.value("agenda_sound_volume", 70); from: 0; to: 100; onModified: function(v) { root.store.set("agenda_sound_volume", v) } }
}
}
SettingSection { title: root.strings.t("section.water")
AlertTest { kind:"water";strings:root.strings;services:root.services }
SettingRow { title: root.strings.t("water.design")
ButtonGroup { value:root.store.value("water_style","ring");options:[{value:"classic",label:root.strings.t("water.classic")},{value:"ring",label:root.strings.t("water.ring")}];onChanged:function(v){root.store.set("water_style",v)} }
}

SettingRow { title: root.strings.t("water_enabled"); 
IslandToggle { checked: root.store.value("water_enabled", true) === true; onToggled: root.store.set("water_enabled", !checked) }
}
SettingRow { visible: root.store.value("water_enabled", true) === true; title: root.strings.t("water_interval_min"); 
NumberField { value: root.store.value("water_interval_min", 60); from: 5; to: 360; onModified: function(v) { root.store.set("water_interval_min", v) } }
}
SettingRow { visible: root.store.value("water_enabled", true) === true; title: root.strings.t("water_snooze_min"); 
NumberField { value: root.store.value("water_snooze_min", 10); from: 1; to: 120; onModified: function(v) { root.store.set("water_snooze_min", v) } }
}
SettingRow { title: root.strings.t("water_goal_ml"); 
NumberField { value: root.store.value("water_goal_ml", 2000); from: 250; to: 8000; onModified: function(v) { root.store.set("water_goal_ml", v) } }
}
SettingRow { title: root.strings.t("water_cup_ml"); 
NumberField { value: root.store.value("water_cup_ml", 250); from: 50; to: 1500; onModified: function(v) { root.store.set("water_cup_ml", v) } }
}
SettingRow { visible: root.store.value("water_enabled", true) === true; title: root.strings.t("water_start_h"); 
// Início e fim limitam um ao outro: não dá para salvar uma janela invertida.
NumberField { value: root.store.value("water_start_h", 8); from: 0; to: root.waterWindowInverted ? 23 : Math.max(0, ServiceModel.integer(root.store.value("water_end_h", 22), 22, 1, 24) - 1); onModified: function(v) { root.store.set("water_start_h", v) } }
}
SettingRow { visible: root.store.value("water_enabled", true) === true; title: root.strings.t("water_end_h"); description: ServiceModel.integer(root.store.value("water_end_h", 22), 22, 1, 24) <= ServiceModel.integer(root.store.value("water_start_h", 8), 8, 0, 23) ? root.strings.t("water.windowInvalid") : ""; 
NumberField { value: root.store.value("water_end_h", 22); from: root.waterWindowInverted ? 1 : Math.min(24, ServiceModel.integer(root.store.value("water_start_h", 8), 8, 0, 23) + 1); to: 24; onModified: function(v) { root.store.set("water_end_h", v) } }
}
SettingRow { visible: root.store.value("water_enabled", true) === true; title: root.strings.t("water_notify"); 
IslandToggle { checked: root.store.value("water_notify", false) === true; onToggled: root.store.set("water_notify", !checked) }
}
SettingRow { visible: root.store.value("water_enabled", true) === true; title: root.strings.t("water_sound"); 
IslandToggle { checked: root.store.value("water_sound", true) === true; onToggled: root.store.set("water_sound", !checked) }
}
SettingRow { visible: root.store.value("water_enabled", true) === true && root.store.value("water_sound", true) === true; title: root.strings.t("water_sound_name"); 
Dropdown { width: Style.space(300); value: root.store.value("water_sound_name", "message-new-instant"); options: [{ value: "message-new-instant", label: root.strings.t("water_sound_name.message-new-instant") }, { value: "complete", label: root.strings.t("water_sound_name.complete") }, { value: "bell", label: root.strings.t("water_sound_name.bell") }, { value: "dialog-information", label: root.strings.t("water_sound_name.dialog-information") }, { value: "window-attention", label: root.strings.t("water_sound_name.window-attention") }, { value: "alarm-clock-elapsed", label: root.strings.t("water_sound_name.alarm-clock-elapsed") }]; onChanged: function(v) { root.store.set("water_sound_name", v) } }
}
SettingRow { visible: root.store.value("water_enabled", true) === true && root.store.value("water_sound", true) === true; title: root.strings.t("water_sound_volume"); 
NumberField { value: root.store.value("water_sound_volume", 70); from: 0; to: 100; onModified: function(v) { root.store.set("water_sound_volume", v) } }
}
}
SettingSection { title: root.strings.t("section.notif")
AlertTest { kind:"notification";strings:root.strings;services:root.services }
SettingRow { title: root.strings.t("notif_enabled"); 
IslandToggle { checked: root.store.value("notif_enabled", true) === true; onToggled: root.store.set("notif_enabled", !checked) }
}
SettingRow {
 title: root.strings.t("notif_dnd")
 description: root.services && root.services.quiet ? root.strings.t("dnd.system")
   : root.services && root.services.dndEndTime
     ? root.strings.t("dnd.until").arg(root.services.dndEndTime)
     : root.strings.t("dnd.scope")
 ButtonGroup {
  enabled: !!root.services && !root.store.unreadable
  value: root.services ? root.services.quietMode : "off"
  options: root.services ? root.services.quietModeOptions : []
  onChanged:function(mode){if(root.services)root.services.setQuietMode(mode)}
 }
}
SettingRow {
 title: root.strings.t("dnd.showInHome")
 IslandToggle {
  checked: root.store.value("notif_dnd_home", false) === true
  enabled: !root.store.unreadable
  Accessible.name: root.strings.t("dnd.showInHome")
  onToggled: root.store.set("notif_dnd_home", !checked)
 }
}
SettingRow { title: root.strings.t("notif_duration_s"); 
NumberField { value: root.store.value("notif_duration_s", 5); from: 2; to: 15; onModified: function(v) { root.store.set("notif_duration_s", v) } }
}
SettingRow { title: root.strings.t("notif_show_body"); 
IslandToggle { checked: root.store.value("notif_show_body", true) === true; onToggled: root.store.set("notif_show_body", !checked) }
}
SettingRow { title: root.strings.t("notif_ignore"); description: root.strings.t("notif_ignore.hint")
TextField { width: Style.space(340); maximumLength: 500; text: root.store.value("notif_ignore", "Spotify"); onTextEdited: root.store.set("notif_ignore", text) }
}
SettingRow {
 title: root.strings.t("context.autoPresent")
 description: root.strings.t("context.autoPresent.hint")
 IslandToggle {
  objectName: "alertsAutoPresentToggle"
  checked: root.store.value("auto_present_capture", false) === true
  enabled: !root.store.unreadable
  Accessible.name: root.strings.t("context.autoPresent")
  onToggled: root.store.set("auto_present_capture", !checked)
 }
}
SettingRow {
 title: root.strings.t("context.callQuiet")
 description: root.strings.t("context.callQuiet.hint")
 IslandToggle {
  objectName: "alertsCallQuietToggle"
  checked: root.store.value("call_quiet_alerts", false) === true
  enabled: !root.store.unreadable
  Accessible.name: root.strings.t("context.callQuiet")
  onToggled: root.store.set("call_quiet_alerts", !checked)
 }
}
SettingRow {
 title: root.strings.t("focus.muteAlerts")
 description: root.strings.t("focus.muteAlerts.hint")
 IslandToggle {
  objectName: "alertsFocusMuteToggle"
  checked: root.store.value("focus_mute_alerts", true) === true
  enabled: !root.store.unreadable
  Accessible.name: root.strings.t("focus.muteAlerts")
  onToggled: root.store.set("focus_mute_alerts", !checked)
 }
}
}
}
