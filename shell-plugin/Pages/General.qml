import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".."
import "../Changelog.js" as Changelog

// Geral: como o painel abre (com miniatura de cada animação), hover e posição.
Column {
  id: root

  required property var store
  required property var strings
  property var services: null
  readonly property var integration: services ? services.integration : null
  signal resetDone()

  spacing: Style.spacing.huge
  // Cada seção ocupa a largura da página.
  onChildrenChanged: stretch()
  onWidthChanged: stretch()
  function stretch() {
    for (var i = 0; i < children.length; i++) children[i].width = width
  }

  readonly property var openStyles: ["below", "morph_keep", "morph"]

  SettingSection {
    title: root.strings.t("section.opening")

    Flow {
      spacing: Style.spacing.md
      topPadding: Style.spacing.md
      bottomPadding: Style.spacing.md
      Repeater {
        model: root.openStyles
        delegate: OptionCard {
          required property var modelData
          width: Style.space(176)
          label: root.strings.t("open." + modelData)
          selected: root.store.value("open_style", "below") === modelData
          onClicked: root.store.set("open_style", modelData)
          preview: Component {
            OpenPreview { style: modelData; active: root.store.value("open_style", "below") === modelData }
          }
        }
      }
    }

    SettingRow {
      title: root.strings.t("tabs.style")
      Dropdown {
        width: Style.space(300)
        value: root.store.value("expanded_tabs_style", "names")
        options: [{value:"names",label:root.strings.t("tabs.names")},{value:"icons",label:root.strings.t("tabs.icons")}]
        onChanged: function(v) { root.store.set("expanded_tabs_style",v) }
      }
    }
    SettingRow {
      icon: "\uf245"
      title: root.strings.t("hover")
      description: root.strings.t("hover.hint")
      IslandToggle {
        checked: root.store.value("hover_expand", true) === true
        onToggled: root.store.set("hover_expand", !checked)
      }
    }
    SettingRow {
      icon: "\uf252"
      title: root.strings.t("hoverDelay")
      NumberField {
        value: root.store.value("hover_delay_ms", 120)
        from: 0; to: 2000; stepSize: 20
        onModified: function(v) { root.store.set("hover_delay_ms", v) }
      }
    }
    SettingRow {
      icon: "\uf00d"
      title: root.strings.t("clickOutside")
      IslandToggle {
        checked: root.store.value("click_outside_close", true) === true
        onToggled: root.store.set("click_outside_close", !checked)
      }
    }

  }

  SettingSection {
    title: root.strings.t("section.integration")

    SettingRow {
      icon: "\uf11c"
      title: root.strings.t("integration.shortcuts")
      description: root.strings.t("integration.shortcuts.hint")
      IslandToggle {
        objectName: "generalShortcutsToggle"
        checked: !!root.integration && root.integration.shortcutsEnabled
        enabled: !!root.integration && !root.integration.busy && !root.integration.bindingsUnreadable && !root.store.unreadable
        Accessible.name: root.strings.t("integration.shortcuts")
        onToggled: if (root.integration) root.integration.setShortcutsEnabled(!checked)
      }
    }

    SettingRow {
      icon: "\uf0db"
      title: root.strings.t("integration.barCenter")
      description: root.integration && root.integration.islandCenteredAlone
        ? root.strings.t("integration.barCenter.active")
        : root.strings.t("integration.barCenter.hint")
      Button {
        objectName: "generalCenterIslandButton"
        text: root.integration && root.integration.islandCenteredAlone
          ? root.strings.t("integration.barCenter.done")
          : root.strings.t("integration.barCenter.action")
        bordered: !!root.integration && root.integration.canCenterCleanly
        focusable: true
        enabled: !!root.integration && !root.integration.busy && root.integration.canCenterCleanly
        onClicked: if (root.integration) root.integration.centerAndHideStockWidgets()
      }
    }

    PanelText {
      width: parent.width
      visible: !!root.integration && root.integration.errorKey !== ""
      color: Commons.Color.urgent
      font.pixelSize: Style.font.bodySmall
      text: root.integration && root.integration.errorKey !== "" ? root.strings.t(root.integration.errorKey) : ""
    }
  }

  SettingSection {
    title: root.strings.t("section.language")

    SettingRow {
      icon: "\uf1ab"
      title: root.strings.t("language")
      description: root.strings.t("language.hint")
      ButtonGroup {
        value: root.store.value("language", "auto")
        options: [
          { value: "auto", label: root.strings.t("language.auto") },
          { value: "pt", label: "Português" },
          { value: "en", label: "English" },
          { value: "es", label: "Español" }
        ]
        onChanged: function(v) { root.store.set("language", v) }
      }
    }
  }

  // Novidades das últimas versões, no idioma do painel (Changelog.js).
  SettingSection {
    objectName: "settingsChangelog"
    title: root.strings.t("section.changelog")

    Repeater {
      model: Changelog.entries(root.strings.language, 3)
      delegate: Column {
        required property var modelData
        required property int index
        spacing: Style.spacing.xs
        topPadding: index === 0 ? Style.spacing.md : Style.spacing.xl
        bottomPadding: Style.spacing.md
        PanelText {
          objectName: "settingsChangelogVersion"
          width: parent.width
          font.bold: true
          text: root.strings.t("changelog.version").arg(modelData.version).arg(modelData.date)
        }
        Repeater {
          model: modelData.items
          // Marcador à parte, para as linhas quebradas ficarem alinhadas ao texto.
          delegate: Row {
            required property string modelData
            width: parent.width
            leftPadding: Style.spacing.lg
            spacing: Style.spacing.md
            PanelText { id: bullet; text: "•"; font.pixelSize: Style.font.bodySmall; color: Qt.darker(Commons.Color.menu.text, 1.15) }
            PanelText {
              width: parent.width - parent.leftPadding - bullet.width - parent.spacing
              color: Qt.darker(Commons.Color.menu.text, 1.15)
              font.pixelSize: Style.font.bodySmall
              text: modelData
            }
          }
        }
      }
    }
  }

  // Redefinir tudo fica no fim de Geral, longe do topo: apaga todas as escolhas
  // e pede um segundo clique. Os calendários continuam conectados.
  SettingSection {
    title: root.strings.t("section.reset")
    SettingRow {
      icon: "\uf0e2"
      title: root.strings.t("action.resetAll")
      description: root.strings.t("action.resetAll.hint")
      Button {
        id: resetAll
        objectName: "settingsResetAll"
        property bool armed: false
        text: armed ? root.strings.t("action.resetAllConfirm") : root.strings.t("action.resetAll")
        bordered: true
        selected: armed
        accent: armed ? Commons.Color.urgent : Commons.Color.accent
        focusable: true
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: clicked()
        enabled: !root.store.unreadable
        onClicked: {
          if (!armed) { armed = true; resetAllDisarm.restart(); return }
          armed = false
          var keep = ({})
          var client = root.store.value("spotify_client_id", "")
          if (client) keep.spotify_client_id = client
          keep.agenda_sources = root.store.value("agenda_sources", {})
          root.store.replaceAll(keep)
          root.resetDone()
        }
        Timer { id: resetAllDisarm; interval: 4000; onTriggered: resetAll.armed = false }
      }
    }
  }
}
