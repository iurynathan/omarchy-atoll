import QtQuick
import Quickshell.Io
import "IcalModel.js" as Ical
import "ServiceModel.js" as Model

Item {
 id:root
 required property var store
 property string sourceId:"ical-url"
 // Agenda cadastrada (com nome): se o link não for achado, procura de novo.
 property bool expected:false
 onExpectedChanged:if(expected&&enabled&&initialized&&!connected&&!working)retryLater()
 property bool initialized:false
 signal saved()
 signal removed()
 property string secretUrl:""
 property string pendingSecret:""
 property string secretAction:""
 property string status:"loading"
 property bool connected:false
 property var events:[]
 property var calendarEvents:[]
 property var parsedCalendar:null
 property date lastUpdated:new Date(0)
 property date fetchedAt:new Date(0)
 property int viewYear:new Date().getFullYear()
 property int viewMonth:new Date().getMonth()
 property real calendarStart:0
 property real calendarEnd:0
 property real upcomingStart:0
 property real upcomingEnd:0
 property var candidates:[]
 property var resolutions:({})
 property var pendingDates:[]
 property int warnings:0
 property var issues:[]
 property string refreshError:""
 readonly property bool stale:lastUpdated.getTime()>0 && refreshError!==""

 property int generation:0
 property int resolveGeneration:0
 property int retryInterval:60000
 property int retries:0
 property real rangeStart:0
 property real rangeEnd:0
 readonly property bool working:lookup.running||secretWrite.running||fetch.running||dateProbe.running||zoneCheck.running||pendingDates.length>0
 // O download que começa em 250 ms (refreshLater) também ocupa a fonte.
 readonly property bool busy:working||refreshLater.running&&connected&&enabled
 readonly property bool enabled:store.value("agenda_enabled",true)===true
 onEnabledChanged:{generation++;retry.stop();retries=0;events=[];calendarEvents=[];pendingDates=[];if(!enabled){if(fetch.running)fetch.running=false}else refreshLater.restart()}
 readonly property int days:Model.integer(store.value("agenda_days",7),7,1,30)
 onDaysChanged:rebuildLater.restart()
 Component.onCompleted:lookup.running=true
 function connectCalendar(value){
  var url=Model.icalUrl(value)
  if(!url){status="invalid-url";return false}
  if(busy||!initialized)return false
  pendingSecret=url;secretAction="store"
  secretWrite.command=["secret-tool","store","--label=Atoll: Agenda iCal","xdg:schema","atoll","key",root.sourceId]
  secretWrite.stdinEnabled=true;secretWrite.running=true;return true
 }
 function disconnectCalendar(){
  if(busy)return false
  generation++;secretAction="clear";secretWrite.stdinEnabled=false
  secretWrite.command=["secret-tool","clear","xdg:schema","atoll","key",root.sourceId]
  secretWrite.running=true;return true
 }
 function refresh(){
  if(working)return
  if(!connected&&(status==="keyring-error"||expected&&initialized)){lookup.running=true;return}
  if(!enabled||!connected||!secretUrl)return
  refreshLater.stop();status="loading";fetch.requestGeneration=generation;fetch.stdinEnabled=true;fetch.running=true
 }
 function setMonth(year,month){
  if(!Number.isInteger(year)||year<1970||year>2200||!Number.isInteger(month)||month<0||month>11)return
  if(viewYear===year&&viewMonth===month)return
  viewYear=year;viewMonth=month;rebuildLater.restart()
 }
 Timer { id:rebuildLater;interval:100;onTriggered:{if(root.busy)restart();else root.rebuild()} }
 function received(raw){
  try {
   parsedCalendar=Ical.parse(raw)
   fetchedAt=new Date()
   refreshError=""
   rebuild()
  } catch(e) { failRefresh("invalid-calendar") }
 }
 function rebuild(){
  if(!parsedCalendar||!enabled)return
  try{
   // Seis dias para trás cobrem a semana do Início em qualquer primeiro dia;
   // a lista de próximos, o "A seguir" e os alertas já descartam o que terminou.
   var now=new Date();upcomingStart=new Date(now.getFullYear(),now.getMonth(),now.getDate()-6).getTime()
   upcomingEnd=new Date(now.getFullYear(),now.getMonth(),now.getDate()+days).getTime()
   calendarStart=new Date(viewYear,viewMonth,1).getTime();calendarEnd=new Date(viewYear,viewMonth+1,1).getTime()
   rangeStart=Math.min(upcomingStart,calendarStart);rangeEnd=Math.max(upcomingEnd,calendarEnd)
   // Expand only the displayed month and reminder window, never the gap between them.
   var parsed=Ical.candidates(parsedCalendar,calendarStart,calendarEnd)
   var upcoming=Ical.candidates(parsedCalendar,upcomingStart,upcomingEnd),seen={}
   parsed.events.forEach(function(e){seen[e.id]=true})
   upcoming.events.forEach(function(e){if(!seen[e.id]){parsed.events.push(e);seen[e.id]=true}})
   parsed.warnings=Math.max(parsed.warnings,upcoming.warnings)
   issues=[...new Set(parsed.issues.concat(upcoming.issues))]
   resolveGeneration=generation;candidates=parsed.events;warnings=parsed.warnings;resolutions={};pendingDates=Ical.unresolved(candidates,resolutions)
   resolveNext()
  }catch(e){failRefresh("invalid-calendar")}
 }
 function resolveNext(){
  if(!enabled||resolveGeneration!==generation)return
  if(!pendingDates.length){var all=Ical.materialize(candidates,resolutions,rangeStart,rangeEnd);calendarEvents=all.filter(function(e){return e.end>=root.calendarStart&&e.start<root.calendarEnd});events=all.filter(function(e){return e.end>=root.upcomingStart&&e.start<root.upcomingEnd});if(!refreshError)lastUpdated=fetchedAt;status=refreshError||(warnings?"partial":"ready");return}
  var next=pendingDates[0]
  if (knownZones[next.zone]) { probeDate(next); return }
  zoneCheck.command=["test","-f","/usr/share/zoneinfo/"+next.zone];zoneCheck.running=true
 }
 property var knownZones: ({})
 function probeDate(stamp) {
  dateProbe.command=["env","TZ="+stamp.zone,"date","--date="+Ical.civil(stamp),"+%s"]
  dateProbe.running=true
 }
 function failRefresh(reason){
  refreshError=reason
  status=reason
 }
 function unresolvedFailed(){pendingDates=[];parsedCalendar=null;failRefresh("timezone-error")}
 Timer { id:refreshLater; interval:250; onTriggered:root.refresh() }
 // Só falha de download tenta de novo cedo: Wi-Fi voltando se resolve em um minuto,
 // calendário inválido ou fuso ausente não, e esperam o ciclo de 15 min. Falhas seguidas
 // (link revogado, por exemplo) esperam 1, 2, 4 e 8 min e depois só o ciclo normal.
 function retryLater(){if(retries>=4)return;retry.interval=retryInterval*Math.pow(2,retries);retries++;retry.restart()}
 Timer { id:retry; onTriggered:{if(root.busy)restart();else root.refresh()} }
 // Com uma nova tentativa agendada, o ciclo normal espera por ela em vez de baixar junto.
 Timer { interval:900000; running:root.enabled; repeat:true; onTriggered:if(!retry.running)root.refresh() }
 Process {
  id:lookup
  command:["secret-tool","lookup","xdg:schema","atoll","key",root.sourceId]
  property string result:""
  property bool failed:false
  stdout:StdioCollector { onStreamFinished:lookup.result=text.trim() }
  // O secret-tool sai com 1 tanto sem o item quanto com o chaveiro travado ou fora
  // do ar; só no segundo caso ele escreve na saída de erro.
  stderr:StdioCollector { onStreamFinished:lookup.failed=text.trim()!=="" }
  onExited:function(code,exitStatus){
   var url=code===0?Model.icalUrl(result):null,failed=code>1||code!==0&&lookup.failed;result="";lookup.failed=false
   root.secretUrl=url||"";root.connected=!!url;root.initialized=true
   root.status=url?"loading":failed?"keyring-error":"disconnected"
   if(url){retry.stop();root.retries=0;refreshLater.restart()}
   // O chaveiro ainda travado no boot também pode sumir com o item: agenda já
   // cadastrada volta a ser procurada nos intervalos das novas tentativas.
   else if((failed||root.expected)&&root.enabled)root.retryLater()
  }
 }
 Process {
  id:secretWrite
  stdinEnabled:false
  onStarted:{if(root.secretAction==="store"){write(root.pendingSecret+"\n");stdinEnabled=false}}
  onExited:function(code,exitStatus){
   if(code===0){retry.stop();root.retries=0;root.secretUrl=root.secretAction==="store"?root.pendingSecret:"";root.connected=!!root.secretUrl;root.events=[];root.calendarEvents=[];root.parsedCalendar=null;root.lastUpdated=new Date(0);root.refreshError="";root.status=root.connected?"loading":"disconnected";if(root.connected){root.saved();refreshLater.restart()}else root.removed()}
   else root.status="keyring-error"
   root.pendingSecret=""
  }
 }
 Process {
  id:fetch
  property int requestGeneration:0
  property string result:""
  command:["curl","--silent","--fail","--location","--max-redirs","3","--proto","=https","--proto-redir","=https","--max-time","15","--max-filesize","5242880","--config","-"]
  stdinEnabled:false
  onStarted:{write('url = "'+root.secretUrl.replace(/\\/g,"\\\\").replace(/"/g,'\\"')+'"\n');stdinEnabled=false}
  stdout:StdioCollector { onStreamFinished:fetch.result=text }
  onExited:function(code,exitStatus){
   var raw=result;result=""
   if(requestGeneration!==root.generation)return
   if(code===0){retry.stop();root.retries=0;root.received(raw)}else{root.failRefresh("fetch-error");root.retryLater()}
  }
 }
 Process {
  id:zoneCheck
  onExited:function(code,exitStatus){
   if(!root.enabled||root.resolveGeneration!==root.generation){refreshLater.restart();return}
   if(code!==0){root.unresolvedFailed();return}
   if(!root.pendingDates.length)return
   var next=root.pendingDates[0]
   root.knownZones[next.zone]=true
   root.probeDate(next)
  }
 }
 Process {
  id:dateProbe
  property string result:""
  stdout:StdioCollector { onStreamFinished:dateProbe.result=text.trim() }
  onExited:function(code,exitStatus){
   var value=Number(result);result=""
   if(!root.enabled||root.resolveGeneration!==root.generation){refreshLater.restart();return}
   if(code!==0||!isFinite(value)||!root.pendingDates.length){root.unresolvedFailed();return}
   var next=root.pendingDates[0],resolved=root.resolutions
   resolved[Ical.dateKey(next)]=value*1000;root.resolutions=resolved
   root.pendingDates=root.pendingDates.slice(1);Qt.callLater(root.resolveNext)
  }
 }
}
