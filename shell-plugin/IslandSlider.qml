import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
QQC.Slider {
 id:root
 required property var theme
 // Nome para o leitor de tela; as setas já movem o controle quando ele tem foco.
 property string accessibleName:""
 Accessible.name:accessibleName
 focusPolicy:Qt.StrongFocus
 implicitHeight:Style.space(24)
 padding:0
 background:Rectangle {
  x:root.leftPadding; y:root.topPadding+root.availableHeight/2-height/2
  width:root.availableWidth; height:Style.space(4); radius:height/2
  color:Qt.rgba(root.theme.foreground.r,root.theme.foreground.g,root.theme.foreground.b,0.14)
  Rectangle { width:root.visualPosition*parent.width; height:parent.height; radius:parent.radius; color:root.theme.accent }
 }
 handle:Rectangle {
  x:root.leftPadding+root.visualPosition*(root.availableWidth-width)
  y:root.topPadding+root.availableHeight/2-height/2
  width:Style.space(10); height:width; radius:width/2; color:root.theme.foreground
  border.width:root.activeFocus?Math.max(1,Style.space(2)):0; border.color:root.theme.accent
 }
}
