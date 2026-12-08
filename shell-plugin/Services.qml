import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import Quickshell.Services.Mpris
import "ServiceModel.js" as Model
import "AgendaModel.js" as Agenda
import "ExpandedModel.js" as WaterModel
import "BarLayout.js" as Layout
import "PieceOptions.js" as Options
import "IslandModel.js" as IslandModel

Item {
 id:root
 property var shell:null
 ConfigStore { id:store }
 readonly property alias settingsStore:store
 property var widgets:[]
 function registerWidget(widget){
  if(widgets.indexOf(widget)<0)widgets=widgets.concat([widget])
 }
 function unregisterWidget(widget){
  widgets=widgets.filter(item => item && item!==widget)
 }
 function activeWidget(){
  const mounted=root.widgets.filter(item => item&&item.barScreen)
  const focused=Hyprland.focusedMonitor
  return (focused?mounted.find(item => item.barScreen.name===focused.name):null)||mounted[0]||null
 }
 IslandWeather { id:weather;store:store;active:store.loaded&&root.widgets.length>0 }
 readonly property alias weather:weather
 Strings { id:strings; directory:Qt.resolvedUrl("i18n"); choice:String(store.value("language","auto")) }
 WaterStore { id:water }
 AgendaService { id:agenda; store:store }
 HostIntegration { id:hostIntegration; store:store }
 readonly property alias integration:hostIntegration
 ContextMonitor { id:contextMonitor; watchRecording:store.loaded&&store.value("auto_present_capture",false)===true }
 readonly property alias context:contextMonitor
 CavaSource { id:cava; active:store.loaded&&root.playing&&store.value("eq_reactive",true)===true&&Options.get(Layout.current(store.data).find(function(item){return item.id==="eq"}),"eq_style",store.value("eq_style","bars"))!=="off"&&Layout.current(store.data).some(function(item){return item.id==="eq"&&item.enabled}) }
 NotificationSource { id:notifications; store:store; quiet:root.doNotDisturb||root.focusMuteActive||root.callQuietActive }
 readonly property alias water:water
 readonly property alias agenda:agenda
 readonly property alias cava:cava
 readonly property var players:{
  const ignored=String(store.value("player_ignore","")).slice(0,300)
  return Mpris.players.values.filter(item => !IslandModel.ignored(item,ignored))
 }
 property string selectedPlayerName:""
 readonly property var selectedPlayer:players.find(item => item.dbusName===selectedPlayerName) || null
 readonly property var player:selectedPlayer || IslandModel.automaticPlayer(players)
 readonly property bool playing:!!player&&player.isPlaying
 onPlayersChanged:if(selectedPlayerName&&!players.some(item => item.dbusName===selectedPlayerName))selectedPlayerName=""
 function selectPlayer(name){
  if(name===""||players.some(item => item.dbusName===name))selectedPlayerName=name
 }
 property bool quiet:false
 property bool manualPresenting:false
 property bool autoPresentDismissed:false
 Connections {
  target:contextMonitor
  function onScreenSharingChanged(){
   if(!contextMonitor.screenSharing)root.autoPresentDismissed=false
  }
 }
 readonly property bool autoPresenting:store.value("auto_present_capture",false)===true&&contextMonitor.screenSharing&&!autoPresentDismissed
 readonly property bool presenting:manualPresenting||autoPresenting
 function setPresentation(active) {
  if(active){
   manualPresenting=true
   autoPresentDismissed=false
  } else {
   manualPresenting=false
   if(contextMonitor.screenSharing)autoPresentDismissed=true
  }
 }
 readonly property bool inCall:contextMonitor.inCall
 readonly property bool callQuietActive:store.value("call_quiet_alerts",false)===true&&inCall

 property real focusUntil:0
 property int focusDurationMin:0
 property var focusDoneNotice:null
 Timer { id:focusDoneExpiry; interval:5000; onTriggered:root.focusDoneNotice=null }
 readonly property bool focusing:focusUntil>now.getTime()
 readonly property int focusRemainingSec:focusing?Math.max(1,Math.ceil((focusUntil-now.getTime())/1000)):0
 readonly property bool focusMuteActive:focusing&&store.value("focus_mute_alerts",true)===true
 function startFocus(minutes){
  const mins=Model.integer(minutes,25,1,180)
  now=new Date()
  focusDurationMin=mins
  focusDoneNotice=null
  focusDoneExpiry.stop()
  focusUntil=now.getTime()+mins*60000
  return true
 }
 function addFocus(minutes){
  const extra=Model.integer(minutes,5,1,60)
  now=new Date()
  const base=focusUntil>now.getTime()?focusUntil:now.getTime()
  const capped=Math.min(now.getTime()+180*60000,base+extra*60000)
  focusDurationMin=Math.max(1,Math.round((capped-now.getTime())/60000))
  focusUntil=capped
  return true
 }
 function stopFocus(){
  focusUntil=0
  focusDurationMin=0
  focusDoneNotice=null
  focusDoneExpiry.stop()
 }

 readonly property real dndUntil: {
  const until=store.value("notif_dnd_until",0)
  return Number.isFinite(until)&&until>now.getTime()?until:0
 }
 readonly property string quietMode: store.value("notif_dnd",false)===true?"manual"
   : dndUntil?(store.value("notif_dnd_duration",30)===60?"60":"30"):"off"
 readonly property var quietModeOptions: [
  {value:"off",label:strings.t("dnd.off")},
  {value:"30",label:strings.t("dnd.minutes").arg(30)},
  {value:"60",label:strings.t("dnd.hour")},
  {value:"manual",label:strings.t("dnd.manual")}
 ]
 readonly property bool doNotDisturb:quiet||quietMode!=="off"
 readonly property string dndEndTime: dndUntil > 0 && quietMode !== "manual"
   ? new Date(dndUntil).toLocaleTimeString(Qt.locale(strings.language),
       store.value("clock_24h", true) === true ? "HH:mm" : "h:mm AP")
   : ""
 function setQuietMode(mode) {
  if(!["off","30","60","manual"].includes(mode))return
  const duration=mode==="30"||mode==="60"?Number(mode):0
  store.update({
   notif_dnd:mode==="manual",
   notif_dnd_duration:duration,
   notif_dnd_until:duration?Date.now()+duration*60000:0
  })
 }
 property real manualWaterUntil:0
 property string manualWaterState:""
 Connections { target:water;function onStateChanged(){if(JSON.stringify(water.state)!==root.manualWaterState)root.manualWaterUntil=0} }
 property date now:new Date()
 property real sessionStart:Date.now()/1000
 property string soundedWater:""
 property var soundedAgenda:({})
 readonly property int waterCupMl:Model.integer(store.value("water_cup_ml",250),250,50,1500)
 readonly property real waterDue:{var due=Model.nextWater(now,WaterModel.waterState(water.state,now),store.data,sessionStart);return due===null?-1:due}
 readonly property bool scheduledWaterAlert:water.loaded&&!water.unreadable&&waterDue>=0&&waterDue<=now.getTime()/1000
 readonly property bool waterAlert:scheduledWaterAlert||manualWaterUntil>now.getTime()
 property var dismissedAgenda:({})
 function dismissAgenda(id){var next=Object.assign({},dismissedAgenda);next[id]=true;dismissedAgenda=next}
 readonly property var agendaAlert:{
  if(store.value("agenda_enabled",true)!==true||store.value("agenda_alert",true)!==true)return null
  var lead=Model.integer(store.value("agenda_lead_min",10),10,0,60)
  return Agenda.dueEvent(agenda.events,now,lead,dismissedAgenda)
 }
 property var testNotice:null
 Timer { id:testExpiry;interval:5000;onTriggered:root.testNotice=null }
 onDoNotDisturbChanged:if(doNotDisturb){testNotice=null;testExpiry.stop();focusDoneNotice=null;focusDoneExpiry.stop()}
 readonly property var alert: doNotDisturb ? null
   : testNotice ? testNotice
   : focusDoneNotice ? focusDoneNotice
   : notifications.message ? notifications.message
   : (waterAlert && !callQuietActive && !focusMuteActive) ? {
       kind:"water",
       title:strings.t("service.waterDue"),
       body:water.consumed+" / "+store.value("water_goal_ml",2000)+" ml",
       canDrink:true,
       actionKind:"drink",
       actionLabel:"+"+waterCupMl+" ml"
     }
   : null
 property string soundTestKind:""
 property bool soundTestActive:false
 property bool soundTestFailed:false
 function playNamedSound(name, volumePercent, isTest, prefix){
  if(["message-new-instant","complete","bell","dialog-information","window-attention","alarm-clock-elapsed"].indexOf(name)<0||soundPlayer.running)return false
  soundTestKind=isTest===true?(prefix||""):""
  soundTestActive=isTest===true;soundTestFailed=false
  soundPlayer.command=["pw-play","--volume="+(Model.integer(volumePercent,70,0,100)/100),"/usr/share/sounds/freedesktop/stereo/"+name+".oga"];soundPlayer.running=true
  return true
 }
 function sound(prefix, force){
  if(doNotDisturb||(!force&&(callQuietActive||store.value(prefix+"_sound",true)!==true))||soundPlayer.running)return false
  var name=String(store.value(prefix+"_sound_name",prefix==="water"?"message-new-instant":"bell"))
  return playNamedSound(name, store.value(prefix+"_sound_volume",70), force===true, prefix)
 }
 // Explicit samples never change water, agenda, notification settings or schedules.
 function testAlert(kind){
  if(["notification","water","agenda"].indexOf(kind)<0)return "test.unavailable"
  if(doNotDisturb)return "test.dnd"
  testNotice={kind:kind,title:strings.t("test."+kind+".title"),body:kind==="notification"&&store.value("notif_show_body",true)!==true?"":strings.t("test."+kind+".body")}
  testExpiry.interval=Model.integer(store.value("notif_duration_s",5),5,2,15)*1000
  testExpiry.restart()
  if(kind!=="notification")sound(kind,false)
  return "test.shown"
 }
 function testSound(kind){
  if(["water","agenda"].indexOf(kind)<0)return "test.unavailable"
  if(doNotDisturb)return "test.dnd"
  if(soundPlayer.running)return "test.busy"
  return sound(kind,true)?"test.played":"test.soundFailed"
 }
 function notifyWater(forceDesktop){
  if(doNotDisturb||(!forceDesktop&&(callQuietActive||focusMuteActive)))return
  sound("water")
  if((forceDesktop||store.value("water_notify",false)===true)&&!desktopNotice.running){desktopNotice.command=["notify-send","--app-name=Atoll","--action=drink="+strings.t("service.drink"),"--action=snooze="+strings.t("service.snooze"),"--wait",strings.t("service.waterDue"),water.consumed+" ml"];desktopNotice.running=true}
 }
 function previewWater(){
  if(doNotDisturb||!water.loaded||water.unreadable||desktopNotice.running)return false
  now=new Date();manualWaterState=JSON.stringify(water.state);manualWaterUntil=now.getTime()+120000;notifyWater(true);return true
 }
 function tick(){
  if(!store.loaded)return
  var current=new Date()
  if(focusUntil>0&&current.getTime()>=focusUntil){
   var finishedMins=focusDurationMin||25
   focusUntil=0
   focusDurationMin=0
   now=current
   if(!doNotDisturb&&!presenting){
    focusDoneNotice={kind:"focusDone",title:strings.t("focus.done"),body:strings.t("focus.doneBody").arg(finishedMins)}
    focusDoneExpiry.restart()
    if(!callQuietActive)playNamedSound("complete",70,false,"")
   }
  } else {
   now=current
  }
  if(scheduledWaterAlert&&!callQuietActive&&!focusMuteActive&&soundedWater!==String(waterDue)){
   soundedWater=String(waterDue);notifyWater(false)
  }
  if(agendaAlert&&!callQuietActive&&!soundedAgenda[agendaAlert.reminderId||agendaAlert.id]){var next=soundedAgenda;next[agendaAlert.reminderId||agendaAlert.id]=true;soundedAgenda=next;sound("agenda")}
 }
 ShellIpc {
  target:"atoll"
  function show(page:string):void {
   const widget=root.activeWidget()
   if(widget)widget.openExpanded(page)
  }
  function hide():void {
   for(const widget of root.widgets)if(widget)widget.closeExpanded()
  }
  function toggle(page:string):void {
   const widget=root.activeWidget()
   if(!widget)return
   const requested=page||"home"
   if(widget.expandedOpen&&widget.expandedPage===requested)widget.closeExpanded()
   else widget.openExpanded(requested)
  }
  function settings(page:string):void {
   const widget=root.activeWidget()
   if(widget)widget.openSettings(page||"bar")
  }
  function drink(ml:int):int {
   if(!water.loaded||water.unreadable)return -1
   const amount=ml>0?Math.min(1500,ml):root.waterCupMl
   water.change(amount)
   return water.consumed
  }
  function focus(minutes:int):bool {
   if(minutes<=0){root.stopFocus();return false}
   return root.startFocus(minutes)
  }
  function stopFocus():void {
   root.stopFocus()
  }
 }
 ShellIpc {
  target:"atoll-services"
  function presentation(active:bool):bool { root.setPresentation(active); return root.presenting }
  function presentationStatus():bool { return root.presenting }
  function testWater():bool{return root.previewWater()}
  function testAlert(kind:string):string{return root.testAlert(kind)}
  function testSound(kind:string):string{return root.testSound(kind)}
  function simulateContext(inCall:bool, screenSharing:bool):string {
   contextMonitor.testInCall=inCall
   contextMonitor.testScreenSharing=screenSharing
   return JSON.stringify({presenting:root.presenting,autoPresenting:root.autoPresenting,inCall:root.inCall,callQuietActive:root.callQuietActive})
  }
  function agendaDiagnostics():string {
   return JSON.stringify(agenda.sources.map(source => ({
    slot:source.sourceId, status:source.status, issues:source.issues, stale:source.stale
   })))
  }
  function status():string{return JSON.stringify({playing:root.playing,cavaAvailable:cava.available,cavaError:cava.error,levels:cava.levels,notificationsError:notifications.error,agendaStatus:agenda.status,waterAlert:root.waterAlert,waterDue:root.waterDue,quiet:root.quiet,doNotDisturb:root.doNotDisturb,manualWater:root.manualWaterUntil>root.now.getTime(),focusing:root.focusing,focusRemainingSec:root.focusRemainingSec,inCall:root.inCall,micMuted:contextMonitor.micMuted,screenSharing:contextMonitor.screenSharing,autoPresenting:root.autoPresenting})}
 }
 function installCava(){installer.running=true}
 Timer { interval:1000; running:true; repeat:true; onTriggered:root.tick() }
 FileView {
  path:(Quickshell.env("XDG_STATE_HOME")||Quickshell.env("HOME")+"/.local/state")+"/omarchy/notifications/quiet.json"
  watchChanges:true; printErrors:false
  onLoaded:{try{root.quiet=JSON.parse(text()).dnd===true}catch(e){root.quiet=false}}
  onFileChanged:reload()
 }
 Process { id:soundPlayer;onExited:function(code,status){if(root.soundTestActive&&code!==0)root.soundTestFailed=true} }
 Process {
  id:desktopNotice
  stdout:StdioCollector { onStreamFinished:{if(text.trim()==="drink")water.change(Model.integer(store.value("water_cup_ml",250),250,50,1500));else if(text.trim()==="snooze")water.snooze(Model.integer(store.value("water_snooze_min",10),10,1,120))} }
 }
 Process { id:installer; command:["omarchy","launch","terminal","omarchy","pkg","add","cava"]; onExited:function(code,status){cava.refreshAvailability()} }
}
