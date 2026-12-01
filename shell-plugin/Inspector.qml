import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Glyphs.js" as Glyphs
import "BarLayout.js" as BarLayout
import "PieceOptions.js" as Options

// Cartão que edita a peça escolhida no palco: mostrar ou ocultar, mudar de
// lugar e, quando a peça tem, as opções dela (símbolo do separador, formato
// do tempo).
BorderSurface {
  id: root

  required property var store
  required property var strings
  property int index: -1
  // Um "Restaurar" armado na peça anterior não pode valer para a nova.
  onIndexChanged: pieceEditor.disarm()
  signal selectRequested(int index)

  readonly property var layout: BarLayout.current(store.data)
  readonly property var item: index >= 0 && index < layout.length ? layout[index] : null
  readonly property bool isSeparator: !!item && item.id === "separator"

  readonly property var separators: ["│", "·", "•", "/", "—", "◆"]


  radius: Style.cornerRadius
  color: Util.alpha(Commons.Color.menu.text, 0.045)
  borderSpec: Border.flat(Util.alpha(Commons.Color.menu.text, 0.09), 1)
  implicitHeight: body.implicitHeight + Style.spacing.panelPadding * 2

  function edit(key, value) {
    var next = root.layout.slice()
    var copy = ({})
    for (var k in next[root.index]) copy[k] = next[root.index][k]
    if(value===undefined)delete copy[key]
    else {if(Options.keys.indexOf(key)>=0&&!Options.valid(key,value))return;copy[key]=value}
    next[root.index] = copy
    root.store.set("bar_layout", next)
  }

  function step(delta) {
    var next = root.layout.slice()
    var target = root.index + delta
    if (target < 0 || target >= next.length) return
    var moved = next.splice(root.index, 1)[0]
    next.splice(target, 0, moved)
    root.store.set("bar_layout", next)
    root.selectRequested(target)
  }

  function remove() {
    var next = root.layout.slice()
    next.splice(root.index, 1)
    root.store.set("bar_layout", next)
    root.selectRequested(-1)
  }

  Column {
    id: body
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.spacing.panelPadding
    spacing: Style.spacing.xxl

    // Nada escolhido: um convite curto para clicar numa peça.
    Row {
      visible: !root.item
      spacing: Style.spacing.xxl
      Text {
        textFormat: Text.PlainText
        text: "\uf0a6"
        color: Commons.Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.iconLarge
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        textFormat: Text.PlainText
        text: root.strings.t("inspector.empty")
        color: Qt.darker(Commons.Color.menu.text, 1.25)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    // Cabeçalho: ícone grande, nome e situação; ações à direita.
    Item {
      visible: !!root.item
      width: parent.width
      height: Math.max(head.implicitHeight, actions.implicitHeight)

      Row {
        id: head
        spacing: Style.spacing.xxl
        anchors.verticalCenter: parent.verticalCenter

        BorderSurface {
          width: Style.space(40); height: Style.space(40)
          radius: Style.cornerRadius
          color: Style.selectedAccentFill
          borderSpec: Border.none()
          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: root.isSeparator ? (root.item ? root.item.text : "") : Glyphs.forItem(root.item ? root.item.id : "")
            color: Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.heading
          }
        }
        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.spacing.xs
          Text {
            textFormat: Text.PlainText
            text: root.item ? root.strings.t("item." + root.item.id) : ""
            color: Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: Style.font.title
            font.bold: true
          }
          Text {
            textFormat: Text.PlainText
            text: root.item ? root.strings.t(root.item.enabled ? "state.shown" : "state.hidden")
              + " · " + root.strings.t("note." + root.item.id) : ""
            color: Qt.darker(Commons.Color.menu.text, 1.45)
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
        }
      }

      Row {
        id: actions
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.spacing.md

        Button {
          iconText: "\uf053"
          tooltipText: root.strings.t("action.left")
          Accessible.name:tooltipText
          bordered: true
          focusable:true
          enabled: root.index > 0
          onClicked: root.step(-1)
        }
        Button {
          iconText: "\uf054"
          tooltipText: root.strings.t("action.right")
          Accessible.name:tooltipText
          bordered: true
          focusable:true
          enabled: root.index >= 0 && root.index < root.layout.length - 1
          onClicked: root.step(1)
        }
        Button {
          text: root.item && root.item.enabled ? root.strings.t("action.hide") : root.strings.t("action.show")
          iconText: root.item && root.item.enabled ? "\uf070" : "\uf06e"
          bordered: true
          focusable:true
          selected: !!root.item && !root.item.enabled
          onClicked: root.edit("enabled", !root.item.enabled)
        }
        Button {
          visible: root.isSeparator
          iconText: "\uf1f8"
          tooltipText: root.strings.t("action.remove")
          Accessible.role: Accessible.Button
          Accessible.name: tooltipText
          Accessible.onPressAction: clicked()
          bordered: true
          focusable:true
          onClicked: root.remove()
        }
      }
    }

    // Opções do separador.
    Column {
      visible: root.isSeparator
      width: parent.width
      spacing: Style.spacing.md
      PanelSectionHeader { text: root.strings.t("separator.symbol") }
      Row {
        spacing: Style.spacing.md
        Repeater {
          model: root.separators
          delegate: Button {
            required property var modelData
            text: modelData
            bordered: true
          focusable:true
            fontSize: Style.font.title
            selected: !!root.item && root.item.text === modelData
            onClicked: root.edit("text", modelData)
          }
        }
        TextField {
          id: customSep
          width: Style.space(96)
          placeholderText: root.strings.t("separator.custom")
          // O separador aceita até 2 caracteres; o campo para aí, em vez de
          // aceitar mais e descartar em silêncio no Enter.
          maximumLength: 2
          onAccepted: {
            var t = text.trim()
            if (t.length > 0 && Array.from(t).length <= 2) root.edit("text", t)
          }
        }
      }
    }

    PieceEditor {
      id:pieceEditor
      objectName:"pieceEditor"
      width:parent.width;visible:!!root.item
      item:root.item;store:root.store;strings:root.strings
      onEdited:function(key,value){root.edit(key,value)}
      onResetRequested:{
        var next=root.layout.slice(),copy=({})
        for(var k in next[root.index])if(Options.keys.indexOf(k)<0)copy[k]=next[root.index][k]
        next[root.index]=copy;root.store.set("bar_layout",next)
      }
    }
  }
}
