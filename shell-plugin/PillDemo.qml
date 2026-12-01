import QtQuick
import qs.Commons
import qs.Commons as Commons
import "BarLayout.js" as Layout
import "IslandModel.js" as Model
import "PieceOptions.js" as Options
import "PreviewModel.js" as Preview

Item {
 id:root
 required property var store
 required property var strings
 property int selectedIndex:-1
 property real availableWidth:900
 property real screenWidth:1920
 property string scenario:"normal"
 signal pieceSelected(int index)
 implicitWidth:pill.implicitWidth
 implicitHeight:pill.implicitHeight
 property date now:new Date()
 property real phase:0
 property var lastNotice:null
 Timer { interval:1000;repeat:true;running:root.visible;onTriggered:root.now=new Date() }
 NumberAnimation on phase { from:0;to:Math.PI*2;duration:Style.duration(1600);loops:Animation.Infinite;running:root.visible&&!Style.reduceMotion }
 readonly property string previewLayoutJson:JSON.stringify(Preview.layout(Layout.current(store.data),selectedIndex))
 readonly property var previewLayout:JSON.parse(previewLayoutJson)
 readonly property bool selectedHidden:selectedIndex>=0&&selectedIndex<Layout.current(store.data).length&&Layout.current(store.data)[selectedIndex].enabled!==true
 QtObject {
  id:sample
  readonly property bool preview:true
  readonly property bool vertical:false
  readonly property int barSize:Style.bar.sizeHorizontal
  readonly property real maxPillWidth:Math.min(Style.space(900),root.screenWidth*0.55,root.availableWidth)
  readonly property real fontSize:Options.fontSize({},Number(root.store.value("font_size",12))||12,barSize,Style.space(1))
  readonly property string family:root.store.value("font_mode","omarchy")==="current"?"Sans":root.store.value("font_mode","omarchy")==="custom"?String(root.store.value("font_family","Sans")).slice(0,160):Style.font.family
  readonly property color barForeground:Commons.Color.bar.text
  readonly property color background:root.store.value("bg_color_override",false)===true?Options.color(root.store.value("bg_color",""),Commons.Color.background):Commons.Color.background
  readonly property color accent:root.store.value("accent_color_override",false)===true?Options.color(root.store.value("accent_color",""),Commons.Color.accent):Commons.Color.accent
  readonly property color coverAccent:"#7aa2f7"
  readonly property color mediaAccent:root.store.value("accent_auto",true)===true?coverAccent:accent
  readonly property string art:Qt.resolvedUrl("preview-cover.svg")
  readonly property var player:({isPlaying:true})
  readonly property real playbackVolume:0.65
  readonly property real pillOpacity:1
  readonly property var equalizerLevels:[0,1,2,3,4].map(function(i){return 0.25+0.7*Math.abs(Math.sin(root.phase+i*1.3))})
  readonly property var pieces:Model.visibleLayout(root.previewLayout,{art:true,title:true,artist:true,controls:true,time:true,clock:true,date:true,weather:true,eq:true,volume:true})
  readonly property var noticeData:root.scenario==="music"?{kind:"track",title:root.strings.t("preview.song"),body:root.strings.t("preview.artist")}:root.scenario==="notification"?{kind:"notification",title:root.strings.t("preview.app"),body:root.strings.t("preview.message")}:root.scenario==="water"?{kind:"water",title:root.strings.t("service.waterDue"),body:"750 / "+root.store.value("water_goal_ml",2000)+" ml"}:root.scenario==="agenda"?{kind:"agenda",title:root.strings.t("preview.event"),body:"14:30"}:null
  onNoticeDataChanged:if(noticeData)root.lastNotice=noticeData
  readonly property var retainedNotice:root.lastNotice
  function label(id,item){
   if(id==="clock")return root.now.toLocaleTimeString(Qt.locale(root.strings.language),Options.clockPattern(item,root.store.value("clock_24h",true)===true))
   if(id==="date")return root.now.toLocaleDateString(Qt.locale(root.strings.language),Options.datePattern(item))
   if(id==="title")return root.strings.t("preview.song")
   if(id==="artist")return root.strings.t("preview.artist")
   if(id==="time"){var mode=Options.get(item,"time_mode",root.store.value("time_mode","elapsed_total"));return Model.trackTime(83,240,mode==="off"?"elapsed_total":mode)}
   if(id==="separator")return item.text
   if(id==="weather"){var mode=Options.get(item,"weather_mode","both"),temp=root.store.value("units","celsius")==="fahrenheit"?81:27;return mode==="icon"?"☀":mode==="temperature"?temp+"°":"☀ "+temp+"°"}
   return ""
  }
 }
 PillView {
  id:pill;anchors.centerIn:parent;state:sample;config:root.store;strings:root.strings
  Behavior on implicitWidth { NumberAnimation { duration:Style.duration(200);easing.type:Easing.OutCubic } }
  onPieceSelected:function(index){root.pieceSelected(index)}
 }
}
