import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
 id:root
 required property string kind
 required property var strings
 property var services:null
 property string result:""
 width:parent.width
 spacing:Style.spacing.sm
 SettingRow {
  width:parent.width
  title:root.strings.t("test."+root.kind)
  description:root.strings.t("test.hint")
  Row {
   spacing:Style.spacing.sm
   Button { bordered:true;focusable:true
    objectName:"alertTest."+root.kind
    text:root.strings.t("test.show")
    enabled:!!root.services
    onClicked:root.result=root.services.testAlert(root.kind)
   }
   Button { bordered:true;focusable:true
    visible:root.kind!=="notification"
    objectName:"soundTest."+root.kind
    text:root.strings.t("test.sound")
    enabled:!!root.services
    onClicked:root.result=root.services.testSound(root.kind)
   }
  }
 }
 PanelText {
  width:parent.width
  visible:root.result!==""
  text:root.result?root.strings.t(root.result==="test.played"&&root.services&&root.services.soundTestKind===root.kind&&root.services.soundTestFailed?"test.soundFailed":root.result):""
  color:root.result==="test.dnd"?Commons.Color.urgent:Commons.Color.menu.text
 }
}
