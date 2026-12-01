import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".."

// Mídia: estilo do equalizador com miniatura animada de cada um, cor do
// equalizador e o comportamento do player.
Column {
  id: root

  required property var store
  property var services:null
  required property var strings

  spacing: Style.spacing.huge
  // Cada seção ocupa a largura da página.
  onChildrenChanged: stretch()
  onWidthChanged: stretch()
  function stretch() {
    for (var i = 0; i < children.length; i++) children[i].width = width
  }

  readonly property var eqStyles: ["bars", "mirror", "wave", "dots", "off"]

  PanelText { width:parent.width;text:root.strings.t(root.services&&root.services.cava.available?"cava.installed":"cava.missing") }
  Button { text:root.strings.t("cava.install");focusable:true;visible:root.services&&!root.services.cava.available;onClicked:root.services.installCava() }
  SettingSection {
    title: root.strings.t("section.equalizer")

    Flow {
      spacing: Style.spacing.md
      topPadding: Style.spacing.md
      bottomPadding: Style.spacing.md
      Repeater {
        model: root.eqStyles
        delegate: OptionCard {
          required property var modelData
          label: root.strings.t("eq." + modelData)
          selected: root.store.value("eq_style", "bars") === modelData
          onClicked: root.store.set("eq_style", modelData)
          preview: Component {
            EqPreview { style: modelData; active: root.store.value("eq_style", "bars") === modelData }
          }
        }
      }
    }

    SettingRow {
      icon: "\uf1fc"
      title: root.strings.t("eq.color")
      ButtonGroup {
        value: root.store.value("eq_color_mode", "theme")
        options: [
          { value: "theme", label: root.strings.t("eq.color.theme") },
          { value: "art", label: root.strings.t("eq.color.art") },
          { value: "text", label: root.strings.t("eq.color.text") },
          { value: "custom", label: root.strings.t("color.custom.short") }
        ]
        onChanged: function(v) { root.store.set("eq_color_mode", v) }
      }
    }
SettingRow { title: root.strings.t("eq.custom"); 
ColorField { strings: root.strings; store: root.store; configKey: "eq_color"; fallback: "#7aa2f7"; enabled: root.store.value("eq_color_mode", "theme") === "custom" }
}
    SettingRow {
      icon: "\uf130"
      title: root.strings.t("eq.reactive")
      description: root.strings.t("eq.reactive.hint")
      IslandToggle {
        checked: root.store.value("eq_reactive", true) === true
        onToggled: root.store.set("eq_reactive", !checked)
      }
    }
  }

  SettingSection {
    title: root.strings.t("section.playback")

SettingRow { title: root.strings.t("player_ignore"); description: root.strings.t("player_ignore.hint")
TextField { width: Style.space(340); maximumLength: 300; text: root.store.value("player_ignore", ""); onTextEdited: root.store.set("player_ignore", text) }
}
    SettingRow {
      icon: "\uf017"
      title: root.strings.t("time.format")
      description: root.strings.t("time.hint")
      ButtonGroup {
        value: root.store.value("time_mode", "elapsed_total")
        options: [
          { value: "elapsed", label: "1:23" },
          { value: "elapsed_total", label: "1:23 / 4:00" },
          { value: "remaining", label: "-2:37" },
          { value: "remaining_total", label: "-2:37 / 4:00" }
        ]
        onChanged: function(v) { root.store.set("time_mode", v) }
      }
    }
    SettingRow {
      icon: "\uf001"
      title: root.strings.t("peek")
      description: root.strings.t("peek.hint")
      IslandToggle {
        checked: root.store.value("peek_on_track", true) === true
        onToggled: root.store.set("peek_on_track", !checked)
      }
    }
    SettingRow {
      icon: "\uf001"
      title: root.strings.t("peek.dnd")
      description: root.strings.t("peek.dnd.hint")
      IslandToggle {
        enabled: root.store.value("peek_on_track",true)===true
        checked: root.store.value("peek_in_dnd",false)===true
        onToggled: root.store.set("peek_in_dnd",!checked)
      }
    }
    SettingRow {
      icon: "\uf028"
      title: root.strings.t("scrollVolume")
      description: root.strings.t("scrollVolume.hint")
      IslandToggle {
        checked: root.store.value("scroll_volume", true) === true
        onToggled: root.store.set("scroll_volume", !checked)
      }
    }
  }
}
