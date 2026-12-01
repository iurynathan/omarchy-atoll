import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".."

// Aparência: cores (seguir o Omarchy ou fixar), fonte e forma.
Column {
  id: root

  required property var store
  required property var strings

  spacing: Style.spacing.huge
  // Cada seção ocupa a largura da página.
  onChildrenChanged: stretch()
  onWidthChanged: stretch()
  function stretch() {
    for (var i = 0; i < children.length; i++) children[i].width = width
  }

  // Cores lidas do tema do Omarchy para mostrar o que "seguir" significa.
  readonly property var swatches: [
    { key: "bg_color", label: "color.background", theme: Commons.Color.background },
    { key: "text_color", label: "color.text", theme: Commons.Color.foreground },
    { key: "accent_color", label: "color.accent", theme: Commons.Color.accent }
  ]

  SettingSection {
    title: root.strings.t("section.colors")

    Repeater {
      model: root.swatches
      delegate: SettingRow {
        required property var modelData
        title: root.strings.t(modelData.label)
        description: root.store.value(modelData.key + "_override", false)
          ? root.strings.t("color.custom")
          : root.strings.t(modelData.key === "bg_color" ? "color.follow.background"
            : modelData.key === "text_color" ? "color.follow.text" : "color.follow")
        Row {
          spacing: Style.spacing.md
          ColorField {
            strings: root.strings; store: root.store; configKey: modelData.key; fallback: modelData.theme
            enabled: root.store.value(modelData.key + "_override", false)
          }
          ButtonGroup {
            value: root.store.value(modelData.key + "_override", false) ? "custom" : "follow"
            options: [
              { value: "follow", label: root.strings.t("color.follow.short") },
              { value: "custom", label: root.strings.t("color.custom.short") }
            ]
            onChanged: function(v) { root.store.set(modelData.key + "_override", v === "custom") }
          }
        }
      }
    }

    SettingRow {
      icon: "\uf03e"
      title: root.strings.t("accentAuto")
      description: root.strings.t("accentAuto.hint")
      IslandToggle {
        checked: root.store.value("accent_auto", true) === true
        onToggled: root.store.set("accent_auto", !checked)
      }
    }
  }

  SettingSection {
    title: root.strings.t("section.font")

    SettingRow {
      icon: "\uf031"
      title: root.strings.t("font.source")
      ButtonGroup {
        value: root.store.value("font_mode", "omarchy")
        options: [
          { value: "omarchy", label: root.strings.t("font.omarchy") },
          { value: "current", label: root.strings.t("font.current") },
          { value: "custom", label: root.strings.t("color.custom.short") }
        ]
        onChanged: function(v) { root.store.set("font_mode", v) }
      }
    }
SettingRow { title: root.strings.t("font_family"); 
TextField { width: Style.space(340); maximumLength: 160; text: root.store.value("font_family", "Sans"); onTextEdited: root.store.set("font_family", text) }
}
    SettingRow {
      icon: "\uf034"
      title: root.strings.t("font.size")
      NumberField {
        value: root.store.value("font_size", 12)
        from: 8; to: 24
        onModified: function(v) { root.store.set("font_size", v) }
      }
    }
  }

  SettingSection {
    title: root.strings.t("section.shape")

    SettingRow {
      icon: "\uf0c8"
      title: root.strings.t("radius")
      description: root.strings.t("radius.hint")
      NumberField {
        value: root.store.value("radius_expanded", 30)
        from: 8; to: 48
        onModified: function(v) { root.store.set("radius_expanded", v) }
      }
    }
    SettingRow {
      icon: "\uf096"
      title: root.strings.t("border")
      description: root.strings.t("border.hint")
      IslandToggle {
        checked: root.store.value("border", true) === true
        onToggled: root.store.set("border", !checked)
      }
    }
  }
}
