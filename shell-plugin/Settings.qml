import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Pages" as Pages
import "BarLayout.js" as BarLayout
import "PieceOptions.js" as PieceOptions

// Painel de configurações da omarchy-island, no estilo do omarchy-shell.
// No topo, o palco: a barra real ao vivo e as peças dela. Embaixo, as opções
// em seções, com miniaturas para as escolhas visuais.
Item {
  id: root

  property var shell: null
  readonly property var sharedService:shell?shell.serviceFor("iurynathan.island-settings"):null
  property bool opened: false
  property int selectedPiece: -1
  property string page: "bar"
  // Idioma já resolvido pela ilha, para os dois falarem a mesma língua em "auto".
  property string islandLanguage: ""

  Strings { id: catalog; directory: Qt.resolvedUrl("i18n"); choice: configStore.value("language", "auto") === "auto" && root.islandLanguage !== "" ? root.islandLanguage : String(configStore.value("language", "auto")) }
  ConfigStore { id: localConfigStore; active:!root.sharedService&&root.opened }
  readonly property var configStore: sharedService ? sharedService.settingsStore : localConfigStore
  // Caminho do config.json com ~ no lugar da home, para a mensagem de erro.
  readonly property string configLabel: {
    var path = String(configStore.path || "config.json"), home = Quickshell.env("HOME")
    return home && path.indexOf(home + "/") === 0 ? "~" + path.slice(home.length) : path
  }
  readonly property var barConfig:shell&&shell.barConfig?shell.barConfig:({})
  readonly property string barPosition:barConfig.position||"top"
  readonly property var previewWidget:sharedService&&sharedService.widgets&&panel.targetScreen
    ? sharedService.widgets.find(widget => widget&&widget.barScreen&&widget.barScreen.name===panel.targetScreen.name) || null : null
  readonly property real barThickness:previewWidget?previewWidget.barSize
    : shell&&shell.bar&&panel.targetScreen&&typeof shell.bar.barSizeFor==="function"
      ? shell.bar.barSizeFor(panel.targetScreen.name)||Style.bar.sizeHorizontal : Style.bar.sizeHorizontal

  readonly property var pages: [
    { id: "bar", icon: "\uf0c9" },
    { id: "media", icon: "\uf001" },
    { id: "look", icon: "\uf1fc" },
    { id: "information", icon: "\uf05a" },
    { id: "alerts", icon: "\uf0f3" },
    { id: "general", icon: "\uf013" }
  ]

  function open(payloadJson) {
    if(root.sharedService)root.sharedService.cava.refreshAvailability()
    var targetScreen=null
    try {
      var p = JSON.parse(String(payloadJson || "{}"))
      if (p && typeof p.page === "string") root.page = p.page
      if(p&&typeof p.piece==="string")root.selectedPiece=BarLayout.current(configStore.data).findIndex(function(item){return item.id===p.piece})
      if (p && typeof p.language === "string") root.islandLanguage = p.language
      if (p && typeof p.screen === "string") targetScreen=Quickshell.screens.find(screen => screen.name===p.screen)
    } catch (e) {}
    root.opened = true
    if(targetScreen)panel.targetScreen=targetScreen
    Qt.callLater(function() { keys.forceActiveFocus() })
  }
  function close() {
    configStore.flush()
    root.opened = false
  }
  function requestClose() {
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide("iurynathan.island-settings")
    else root.close()
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omarchy-menu"

    // Keep the bar itself clear for the live capture on any edge.
    Rectangle {
      anchors.fill: parent
      anchors.topMargin:root.barPosition==="top"?root.barThickness:0
      anchors.bottomMargin:root.barPosition==="bottom"?root.barThickness:0
      anchors.leftMargin:root.barPosition==="left"?root.barThickness:0
      anchors.rightMargin:root.barPosition==="right"?root.barThickness:0
      color: Commons.Color.menu.scrim
    }
    MouseArea { anchors.fill: parent; onClicked: root.requestClose() }

    BorderSurface {
      id: card
      width: Math.min(Style.space(1000), panel.width - Style.gapsOut * 4)
      // A altura acompanha a página aberta, até o limite; o topo fica parado
      // para o cabeçalho e as abas não pularem ao trocar de página.
      readonly property real maxHeight: Math.min(Style.space(820), panel.height - Style.gapsOut * 4)
      height: Math.min(maxHeight, Style.spacing.panelPadding * 2 + header.height + Style.spacing.xxl + pageLoader.implicitHeight)
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round((panel.height - maxHeight) / 2)
      Behavior on height { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
      radius: Style.cornerRadius
      color: Commons.Color.menu.background
      borderSpec: Border.surfaceSpec("menu", "border", Commons.Color.menu.border, Math.max(1, Style.space(2)))

      opacity: root.opened ? 1 : 0
      scale: root.opened ? 1 : 0.97
      Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            if (root.selectedPiece >= 0) root.selectedPiece = -1
            else root.requestClose()
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
            var content = scroller.contentItem
            var delta = scroller.availableHeight * (event.key === Qt.Key_PageDown ? 0.8 : -0.8)
            content.contentY = Math.max(0, Math.min(content.contentHeight - content.height, content.contentY + delta))
            event.accepted = true
          } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_6 && !(event.modifiers & Qt.ControlModifier)) {
            root.page = root.pages[event.key - Qt.Key_1].id
            event.accepted = true
          }
        }

        Column {
          id: header
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: Style.spacing.panelPadding
          spacing: Style.spacing.xxl

          // Título e o aviso de arquivo ilegível.
          Item {
            width: parent.width
            height: titleText.implicitHeight
            Text {
              id: titleText
              textFormat: Text.PlainText
              text: catalog.t("header.title")
              color: Commons.Color.menu.text
              font.family: Style.font.family
              font.pixelSize: Style.font.heading
              font.bold: true
            }
            Text {
              textFormat: Text.PlainText
              anchors.left: titleText.right
              anchors.leftMargin: Style.spacing.lg
              anchors.baseline: titleText.baseline
              anchors.right: parent.right
              elide: Text.ElideMiddle
              text: configStore.unreadable ? catalog.t("config.unreadable").arg(root.configLabel) : catalog.t("header.subtitle")
              color: configStore.unreadable ? Commons.Color.urgent : Qt.darker(Commons.Color.menu.text, 1.25)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }

          }

          Stage {
            width: parent.width
            store: configStore
            strings: catalog
            barConfig:root.barConfig
            barSize:root.barThickness
            targetScreen:panel.targetScreen
            widget:root.previewWidget
            selectedIndex:root.page==="bar"?root.selectedPiece:root.page==="media"?BarLayout.current(configStore.data).findIndex(function(item){return item.id==="eq"}):-1
            onSelected:function(index){root.page="bar";root.selectedPiece=index}
            showPieces: false
          }

          // Abas: ícone + nome; a ativa em destaque.
          Row {
            spacing: Style.spacing.md
            Repeater {
              model: root.pages
              delegate: Button {
                required property var modelData
                required property int index
                text: catalog.t("page." + modelData.id)
                iconText: modelData.icon
                selected: root.page === modelData.id
                bordered: root.page === modelData.id
                tooltipText: catalog.t("tab.shortcut").arg(index + 1)
                focusable: true
                Accessible.role: Accessible.PageTab
                Accessible.name: text
                Accessible.selectable: true
                Accessible.selected: selected
                Accessible.onPressAction: clicked()
                onClicked: root.page = modelData.id
              }
            }
          }

          PanelSeparator { width: parent.width }
        }

        ScrollView {
          id: scroller
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: header.bottom
          anchors.bottom: parent.bottom
          anchors.leftMargin: Style.spacing.panelPadding
          anchors.rightMargin: Style.spacing.panelPadding
          anchors.topMargin: Style.spacing.xxl
          anchors.bottomMargin: Style.spacing.panelPadding
          clip: true
          ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

          Loader {
            id: pageLoader
            width: scroller.availableWidth
            sourceComponent: root.page === "media" ? mediaPage
              : root.page === "look" ? lookPage
              : root.page === "information" ? informationPage
              : root.page === "alerts" ? alertsPage
              : root.page === "general" ? generalPage : barPage
          }
        }
      }
    }
  }

  Component { id: informationPage; Pages.Information { store: configStore; strings: catalog; onPageRequested: function(page) { root.page = page; scroller.contentItem.contentY = 0 } } }
  Component { id: alertsPage; Pages.Alerts { store: configStore; strings: catalog; services:root.sharedService } }

  // ---- páginas ----------------------------------------------------------
  Component {
    id: barPage
    Column {
      spacing: Style.spacing.xxl
      // As peças ficam aqui, abaixo das abas e acima da edição.
      Stage {
        width: parent.width
        store: configStore
        strings: catalog
        showShowcase: false
        selectedIndex: root.selectedPiece
        onSelected: function(i) { root.selectedPiece = (root.selectedPiece === i ? -1 : i) }
        onMoved: function(i) { root.selectedPiece = i }
      }
      ProfilesEditor {
        width: parent.width
        store: configStore
        strings: catalog
        onApplied: root.selectedPiece=-1
      }
      Inspector {
        width: parent.width
        store: configStore
        strings: catalog
        index: root.selectedPiece
        onSelectRequested: function(i) { root.selectedPiece = i }
      }
      // O espaçamento vale para a barra toda: vem depois das peças e do inspetor.
      SettingRow {
        width:parent.width;title:catalog.t("piece.spacing");description:catalog.t("piece.spacingHint")
        NumberField { from:2;to:16;value:PieceOptions.spacing(configStore.value("bar_spacing",6));onModified:function(v){configStore.set("bar_spacing",v)} }
      }
      Row {
        spacing: Style.spacing.md
        Button {
          text: catalog.t("action.addSeparator")
          iconText: "\uf067"
          bordered: true
          focusable: true
          Accessible.role: Accessible.Button
          Accessible.name: text
          Accessible.onPressAction: clicked()
          onClicked: {
            var next = BarLayout.current(configStore.data).slice()
            var at = root.selectedPiece >= 0 ? root.selectedPiece + 1 : next.length
            next.splice(at, 0, { id: "separator", enabled: true, text: "│" })
            configStore.set("bar_layout", next)
            root.selectedPiece = at
          }
        }
        // Restaurar layout apaga a ordem e as peças: pede um segundo clique.
        Button {
          id: resetLayout
          property bool armed: false
          text: catalog.t(armed ? "action.resetLayoutConfirm" : "action.resetLayout")
          iconText: "\uf0e2"
          selected: armed
          accent: Commons.Color.urgent
          focusable: true
          Accessible.role: Accessible.Button
          Accessible.name: text
          Accessible.onPressAction: clicked()
          onClicked: {
            if (!armed) { armed = true; resetLayoutDisarm.restart(); return }
            armed = false
            configStore.set("bar_layout", BarLayout.migrate({}))
            root.selectedPiece = -1
          }
          Timer { id: resetLayoutDisarm; interval: 4000; onTriggered: resetLayout.armed = false }
        }
      }
      Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.WordWrap
        text: catalog.t("bar.hint")
        color: Qt.darker(Commons.Color.menu.text, 1.25)
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  Component {
    id: mediaPage
    Pages.Media { store: configStore; strings: catalog; services:root.sharedService }
  }
  Component {
    id: lookPage
    Pages.Look { store: configStore; strings: catalog }
  }
  Component {
    id: generalPage
    Pages.General { store: configStore; strings: catalog; services: root.sharedService; onResetDone: root.selectedPiece = -1 }
  }
}
