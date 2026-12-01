import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "PieceOptions.js" as Options

Column {
 id:root
 required property var item
 required property var store
 required property var strings
 signal edited(string key,var value)
 signal resetRequested()
 spacing:Style.spacing.md
 readonly property var values:item||({})
 readonly property string kind:values.id||""
 readonly property bool textPiece:["title","artist","time","clock","date","weather","volume","separator"].indexOf(kind)>=0
 readonly property int maxFont:Options.fontLimit(Style.bar.sizeHorizontal,Style.space(1))
 readonly property int maxImage:Options.imageLimit(Style.bar.sizeHorizontal,Style.space(1))
 readonly property var fonts:[{value:"",label:strings.t("piece.inherit")}].concat(Qt.fontFamilies().filter(function(n){return n.length<=160&&!/[\x00-\x1f]/.test(n)}).slice(0,256).map(function(n){return {value:n,label:n.replace(/</g,"‹").replace(/>/g,"›")}}))
 readonly property var optionRows:{
  var defs={
   clock:[{key:"clock_mode",values:["24h","12h"]},{key:"clock_seconds",bool:true}],
   date:[{key:"date_order",values:["dmy","mdy","ymd"]},{key:"weekday_format",values:["none","ddd","dddd"]},{key:"day_format",values:["d","dd"]},{key:"month_format",values:["MM","MMM","MMMM"]},{key:"year_format",values:["none","yy","yyyy"]},{key:"date_separator",values:["/","-","."]}],
   time:[{key:"time_mode",values:["elapsed","elapsed_total","remaining","remaining_total"]}],
   weather:[{key:"weather_mode",values:["both","icon","temperature"]}],
   volume:[{key:"volume_mode",values:["both","icon","percent"]},{key:"volume_always",bool:true}],
   art:[{key:"art_shape",values:["circle","rounded","square"]}],
   controls:[{key:"controls_mode",values:["all","play"]}],
   eq:[{key:"eq_style",values:["bars","mirror","wave","dots"]}]
  };return defs[kind]||[]
 }
 QtObject { id:colorStore;function value(key,fallback){return Options.get(root.values,"color",fallback)}function set(key,value){root.edited("color",value)} }
 PanelSectionHeader { text:root.strings.t("piece.appearance") }
 SettingRow {
  width:parent.width;visible:root.textPiece;title:root.strings.t("piece.font")
  Dropdown { width:Style.space(300);value:Options.get(root.values,"font_family","");options:root.fonts;onChanged:function(v){root.edited("font_family",v||undefined)} }
 }
 SettingRow {
  width:parent.width;visible:root.kind!=="art"&&root.kind!=="eq";title:root.strings.t("piece.fontSize");description:root.strings.t("piece.fontLimit").arg(root.maxFont)
  Row { spacing:Style.spacing.md
   NumberField { from:8;to:root.maxFont;value:Options.get(root.values,"font_size",Math.min(root.maxFont,Number(root.store.value("font_size",12))||12));onModified:function(v){root.edited("font_size",v)} }
   Button { text:root.strings.t("piece.inherit");focusable:true;enabled:root.values.font_size!==undefined;onClicked:root.edited("font_size",undefined) }
  }
 }
 SettingRow {
  width:parent.width;visible:root.textPiece;title:root.strings.t("piece.bold")
  IslandToggle { checked:Options.get(root.values,"bold",false);onToggled:root.edited("bold",!checked) }
 }
 SettingRow {
  width:parent.width;title:root.strings.t(root.kind==="art"?"piece.outline":"piece.color")
  Row { spacing:Style.spacing.md
   ColorField { store:colorStore;strings:root.strings;configKey:"color";fallback:root.kind==="eq"?Commons.Color.accent:Commons.Color.foreground }
   Button { text:root.strings.t("piece.inherit");focusable:true;enabled:root.values.color!==undefined;onClicked:root.edited("color",undefined) }
  }
 }
 SettingRow {
  width:parent.width;visible:root.kind==="art"||root.kind==="eq";title:root.strings.t("piece.height")
  NumberField { from:12;to:root.maxImage;value:Options.get(root.values,"image_size",root.kind==="eq"?20:18);onModified:function(v){root.edited("image_size",v)} }
 }
 SettingRow {
  width:parent.width;visible:root.kind==="eq";title:root.strings.t("piece.width")
  NumberField { from:16;to:48;value:Options.get(root.values,"eq_width",22);onModified:function(v){root.edited("eq_width",v)} }
 }
 SettingRow {
  width:parent.width;visible:root.kind==="title"||root.kind==="artist";title:root.strings.t("piece.textWidth")
  NumberField { from:60;to:260;stepSize:10;value:Options.get(root.values,"text_width",root.kind==="title"?180:120);onModified:function(v){root.edited("text_width",v)} }
 }
 Repeater {
  model:root.optionRows
  delegate:SettingRow {
   id:optionRow
   required property var modelData
   width:root.width;title:root.strings.t("piece.field."+modelData.key)
   Loader {
    sourceComponent:optionRow.modelData.bool?toggle:choice
    Component { id:toggle;IslandToggle { checked:Options.get(root.values,optionRow.modelData.key,false);onToggled:root.edited(optionRow.modelData.key,!checked) } }
    Component { id:choice;Dropdown {
     width:Style.space(300)
     value:Options.get(root.values,optionRow.modelData.key,"inherit")
     options:[{value:"inherit",label:root.strings.t("piece.inherit")}].concat(optionRow.modelData.values.map(function(v){return {value:v,label:root.strings.t("piece.value."+optionRow.modelData.key+"."+v)}}))
     onChanged:function(v){root.edited(optionRow.modelData.key,v==="inherit"?undefined:v)}
    } }
   }
  }
 }
 PanelText { width:parent.width;visible:root.kind==="date";text:root.strings.t("piece.preview")+": "+new Date().toLocaleDateString(Qt.locale(root.strings.language),Options.datePattern(root.values)) }
 // Restaurar apaga as opções da peça: pede um segundo clique, como os outros "Restaurar".
 // O editor é reaproveitado entre peças: o Inspector desarma ao trocar de peça.
 function disarm(){resetPiece.armed=false;resetPieceDisarm.stop()}
 Button {
  id:resetPiece
  objectName:"pieceReset"
  property bool armed:false
  text:root.strings.t(armed?"piece.resetConfirm":"piece.reset")
  selected:armed
  accent:armed?Commons.Color.urgent:Commons.Color.accent
  Accessible.role:Accessible.Button
  Accessible.name:text
  Accessible.onPressAction:clicked()
  focusable:true
  onClicked:{if(!armed){armed=true;resetPieceDisarm.restart();return}armed=false;root.resetRequested()}
  Timer { id:resetPieceDisarm;interval:4000;onTriggered:resetPiece.armed=false }
 }
}
