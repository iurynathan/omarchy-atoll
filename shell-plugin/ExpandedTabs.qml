import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Rectangle {
 id:root
 required property var theme
 required property var store
 required property var strings
 required property var pages
 required property string page
 signal selected(string name)
 implicitHeight:Style.space(38)
 radius:height/2
 color:Util.alpha(theme.foreground,0.045)
 readonly property bool icons:store.value("expanded_tabs_style","names")==="icons"
 function icon(name){return {home:"\uf015",world:"\uf0ac",agenda:"\uf073",water:"\uf043"}[name]||""}
 Rectangle {
  width:(root.width-Style.space(8)-Style.spacing.xs*(root.pages.length-1))/root.pages.length
  height:root.height-Style.space(8);radius:height/2;y:Style.space(4)
  x:Style.space(4)+Math.max(0,root.pages.indexOf(root.page))*(width+Style.spacing.xs)
  color:Util.alpha(root.theme.foreground,0.14)
  Behavior on x { NumberAnimation { duration:Style.duration(180);easing.type:Easing.OutCubic } }
 }
 Row {
  anchors.fill:parent;anchors.margins:Style.space(4);spacing:Style.spacing.xs
  Repeater {
   model:root.pages
   delegate:QQC.AbstractButton {
    id:tab
    required property string modelData
    required property int index
    width:(parent.width-parent.spacing*(root.pages.length-1))/root.pages.length
    height:parent.height
    checkable:true;checked:root.page===modelData
    activeFocusOnTab:true
    Accessible.role:Accessible.PageTab
    Accessible.name:root.strings.t("expanded."+modelData)
    Accessible.description:root.strings.t("tab.shortcut").arg(index+1)
    // No modo ícones, a aba sem nome visível mostra nome e atalho ao passar o mouse.
    PanelToolTip {
     visible:tab.hovered&&root.icons&&!tab.checked
     delay:400
     text:root.strings.t("expanded."+tab.modelData)+" · "+root.strings.t("tab.shortcut").arg(tab.index+1)
    }
    onClicked:root.selected(modelData)
    background:Rectangle {
     radius:height/2
     color:Util.alpha(root.theme.foreground,tab.hovered&&!tab.checked?0.08:0)
     border.width:tab.activeFocus?1:0;border.color:root.theme.foreground
    }
    contentItem:Item {
     Row {
      anchors.centerIn:parent;spacing:Style.spacing.md
      Text { visible:root.icons;text:root.icon(tab.modelData);textFormat:Text.PlainText;font.family:Style.font.family;font.pixelSize:Style.space(14);color:root.theme.foreground;anchors.verticalCenter:parent.verticalCenter }
      Text {
       id:label
       property real reveal:!root.icons||tab.checked?1:0
       Behavior on reveal { NumberAnimation { duration:Style.duration(160);easing.type:Easing.OutCubic } }
       width:labelMetrics.advanceWidth*reveal;opacity:reveal;clip:true
       text:root.strings.t("expanded."+tab.modelData);textFormat:Text.PlainText;font.family:root.theme.family;font.pixelSize:Style.font.body;color:root.theme.foreground;anchors.verticalCenter:parent.verticalCenter
       TextMetrics { id:labelMetrics;font:label.font;text:label.text }
      }
     }
    }
   }
  }
 }
}
