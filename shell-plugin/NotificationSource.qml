import QtQuick
import Quickshell.Io
import "ServiceModel.js" as Model
Item {
 id:root
 required property var store
 property bool quiet:false
 property var message:null
 property var fields:[]
 property bool collecting:false
 property string error:""
 function clear(){message=null;expiry.stop()}
 onQuietChanged:if(quiet)clear()
 Connections { target:root.store; function onDataChanged(){if(root.store.value("notif_enabled",true)!==true||root.store.value("notif_dnd",false)===true)root.clear()} }
 Timer { id:expiry; interval:Model.integer(root.store.value("notif_duration_s",5),5,2,15)*1000; onTriggered:root.message=null }
 Process {
  command:["dbus-monitor","type='method_call',interface='org.freedesktop.Notifications',member='Notify'"]
  running:root.store.loaded&&root.store.value("notif_enabled",true)===true
  stdout:SplitParser {
   onRead:function(line){
    if(line.indexOf("method call ")===0){root.fields=[];root.collecting=line.indexOf("member=Notify")>=0;return}
    if(!root.collecting||line.length>16384)return
    var match=/^\s*string (".*")\s*$/.exec(line)
    if(!match)return
    try{root.fields.push(JSON.parse(match[1]))}catch(e){root.collecting=false;return}
    if(root.fields.length!==4)return
    root.collecting=false
    if(root.quiet||root.store.value("notif_dnd",false)===true)return
    var next=Model.notification(root.fields[0],root.fields[2],root.fields[3],root.store.value("notif_ignore","Spotify"),root.store.value("notif_show_body",true)===true)
    root.fields=[]
    if(next){root.message=next;expiry.restart()}
   }
  }
  onExited:function(code,status){if(root.store.value("notif_enabled",true)===true&&code!==0)root.error="Notification monitor unavailable"}
 }
}
