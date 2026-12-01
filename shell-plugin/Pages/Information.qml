import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".."
import "../ExpandedModel.js" as Model

Column {
 id: root
 required property var store
 required property var strings
 signal pageRequested(string page)
 spacing: Style.spacing.huge
 onChildrenChanged: stretch()
 onWidthChanged: stretch()
 function stretch() {
   for (var i = 0; i < children.length; i++) children[i].width = width
 }
SettingSection { title: root.strings.t("section.clock")
SettingRow { title: root.strings.t("clock_24h"); 
IslandToggle { checked: root.store.value("clock_24h", true) === true; onToggled: root.store.set("clock_24h", !checked) }
}
SettingRow { title: root.strings.t("world_clock_mode"); 
Dropdown { width: Style.space(300); readonly property string currentMode: root.store.value("world_clock_mode", Model.defaultWorldClockMode); value:currentMode; onCurrentModeChanged:value=currentMode; options: [{ value: "both", label: root.strings.t("world_clock_mode.both") }, { value: "page", label: root.strings.t("world_clock_mode.page") }, { value: "home", label: root.strings.t("world_clock_mode.home") }, { value: "off", label: root.strings.t("world_clock_mode.off") }]; onChanged: function(v) { root.store.set("world_clock_mode", v) } }
}
WorldCitiesEditor { store:root.store; strings:root.strings }
}
SettingSection { title: root.strings.t("section.weather")
WeatherCityPicker { store:root.store; strings:root.strings }
SettingRow { title: root.strings.t("units"); 
Dropdown { width: Style.space(300); value: root.store.value("units", "celsius"); options: [{ value: "celsius", label: root.strings.t("units.celsius") }, { value: "fahrenheit", label: root.strings.t("units.fahrenheit") }]; onChanged: function(v) { root.store.set("units", v) } }
}
SettingRow {
  title: root.strings.t("weather.showFeelsLike")
  IslandToggle {
    checked: root.store.value("weather_feels_like", true) === true
    enabled: !root.store.unreadable
    Accessible.name: root.strings.t("weather.showFeelsLike")
    onToggled: root.store.set("weather_feels_like", !checked)
  }
}
}
SettingSection { title: root.strings.t("section.calendar")
// Os calendários ficam em Avisos; daqui só se aponta para lá.
SettingRow { title: root.strings.t("calendar.sources"); description: root.strings.t("calendar.sources.hint")
Button { objectName: "informationManageCalendars"; text: root.strings.t("calendar.sources.manage"); iconText: "\uf133"; bordered: true; focusable: true; onClicked: root.pageRequested("alerts") }
}
SettingRow { title: root.strings.t("week_start"); 
Dropdown { width: Style.space(300); value: root.store.value("week_start", "auto"); options: [{ value: "auto", label: root.strings.t("week_start.auto") }, { value: "monday", label: root.strings.t("week_start.monday") }, { value: "sunday", label: root.strings.t("week_start.sunday") }, { value: "saturday", label: root.strings.t("week_start.saturday") }]; onChanged: function(v) { root.store.set("week_start", v) } }
}

}
SettingSection { title: root.strings.t("expanded.home")
 HomeLayoutEditor { store:root.store; strings:root.strings }
}

}
