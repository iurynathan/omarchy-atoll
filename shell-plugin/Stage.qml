import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "BarLayout.js" as BarLayout

// O palco: a barra de verdade, capturada ao vivo da tela, e logo abaixo as
// peças da barra na mesma ordem, prontas para arrastar e clicar.
Column {
  id: root

  required property var store
  required property var strings
  property int selectedIndex: -1
  // As peças (mostrar, ocultar e reorganizar) só fazem sentido na aba Barra.
  property bool showPieces: true
  property bool showShowcase: true
  property bool activePreview:true
  property string previewScenario:"normal"
  property var barConfig: ({})
  property var targetScreen:null
  property var widget:null
  property real barSize:Style.bar.sizeHorizontal
  readonly property string edge:barConfig.position||"top"
  readonly property bool lateral:edge==="left"||edge==="right"
  signal selected(int index)
  signal moved(int index)

  readonly property var layout: BarLayout.current(store.data)

  spacing: Style.spacing.lg

  // ---- vitrine ao vivo -------------------------------------------------
  BorderSurface {
    id: showcase
    visible: root.showShowcase
    width: parent.width
    height: Style.space(root.lateral?128:116)
    radius: Style.cornerRadius
    color: Qt.darker(Commons.Color.menu.background, 1.25)
    borderSpec: Border.flat(Util.alpha(Commons.Color.menu.text, 0.10), 1)
    clip: true

    Item {
      id:crop
      objectName:"islandLivePreview"
      visible:!root.activePreview
      anchors.horizontalCenter:parent.horizontalCenter
      y:Style.space(16)
      width:root.lateral?root.barSize:Math.min(parent.width-Style.space(32),capture.width)
      height:root.lateral?Math.min(Style.space(64),capture.height):root.barSize+Style.space(10)
      clip:true

      function offset(center,viewport,extent){
        return -Util.clamp(center-viewport/2,0,Math.max(0,extent-viewport))
      }
      ScreencopyView {
        id:capture
        captureSource:live?root.targetScreen:null
        live:root.showShowcase&&!root.activePreview&&root.visible
        width:root.targetScreen?root.targetScreen.width:1920
        height:root.targetScreen?root.targetScreen.height:1080
        x:root.lateral?(root.edge==="left"?0:crop.width-width)
          : crop.offset(root.widget?root.widget.barOrigin.x+root.widget.width/2:width/2,crop.width,width)
        y:root.lateral?crop.offset(root.widget?root.widget.barOrigin.y+root.widget.height/2:height/2,crop.height,height)
          : (root.edge==="top"?0:crop.height-height)
      }
    }

    Rectangle {
      anchors.fill: demo
      visible: demo.active
      color: {
        var look = root.barConfig.background || (root.barConfig.transparent === true ? "none" : "opaque")
        var background = Commons.Color.bar.background
        return look === "none" ? "transparent"
          : look === "glassy" ? Util.alpha(background, Math.min(background.a, 0.35)) : background
      }
    }

    Loader {
      id:demo
      active:root.showShowcase&&root.activePreview
      anchors.horizontalCenter:parent.horizontalCenter
      y:Style.space(22)
      width:parent.width-Style.space(32);height:Style.bar.sizeHorizontal
      sourceComponent:Component {
        PillDemo {
          store:root.store;strings:root.strings;selectedIndex:root.selectedIndex
          availableWidth:demo.width;screenWidth:root.targetScreen?root.targetScreen.width:1920
          scenario:root.previewScenario
          onPieceSelected:function(index){root.selected(index)}
        }
      }
    }
    Row {
      anchors.left:parent.left;anchors.right:parent.right;anchors.bottom:parent.bottom
      anchors.margins:Style.spacing.lg;spacing:Style.spacing.md
      PanelText {
        width:parent.width-mode.implicitWidth-(scenario.visible?scenario.width+parent.spacing:0)-parent.spacing
        anchors.verticalCenter:parent.verticalCenter;font.pixelSize:Style.font.caption
        text:root.activePreview?root.strings.t("preview.caption")+(demo.item&&demo.item.selectedHidden?" · "+root.strings.t("preview.hidden"):""):capture.hasContent?root.strings.t("stage.live"):root.strings.t("stage.waiting")
        color:Qt.darker(Commons.Color.menu.text, 1.25)
      }
      Dropdown {
        id:scenario;visible:root.activePreview;width:Style.space(190)
        value:root.previewScenario
        options:[{value:"normal",label:root.strings.t("preview.normal")},{value:"music",label:root.strings.t("preview.music")},{value:"notification",label:root.strings.t("preview.notification")},{value:"water",label:root.strings.t("expanded.water")},{value:"agenda",label:root.strings.t("expanded.agenda")}]
        onChanged:function(v){root.previewScenario=v}
      }
      ButtonGroup {
        id:mode;value:root.activePreview?"active":"live"
        options:[{value:"active",label:root.strings.t("preview.active")},{value:"live",label:root.strings.t("preview.live")}]
        onChanged:function(v){root.activePreview=v==="active"}
      }
    }
  }

  // ---- peças da barra --------------------------------------------------
  Item {
    visible: root.showPieces
    width: parent.width
    height: pieces.height

    Flow {
      id: pieces
      width: parent.width
      spacing: Style.spacing.md

      Repeater {
        model: root.layout

        delegate: PieceChip {
          required property var modelData
          required property int index
          item: modelData
          strings: root.strings
          selected: root.selectedIndex === index
          onClicked: root.selected(index)
          onDropped: function(target) { root.move(index, target) }
          dragHost: pieces
          slotIndex: index
        }
      }
    }
  }

  function move(source, target) {
    var next = root.layout.slice()
    if (source < 0 || source >= next.length) return
    var item = next.splice(source, 1)[0]
    if (target > source) target -= 1
    target = Math.max(0, Math.min(target, next.length))
    next.splice(target, 0, item)
    root.store.set("bar_layout", next)
    root.moved(target)
  }
}
