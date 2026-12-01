import QtQuick
import QtQuick.Controls as QQC
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ExpandedModel.js" as Calendar
import "AgendaModel.js" as Model
import "AgendaDescription.js" as Description

Column {
 id:root
 required property var store
 required property var strings
 property var theme:null
 property var services:null
 property date now:new Date()
 // Pede ao painel para abrir uma página das Configurações (ex.: conectar calendário).
 signal settingsRequested(string page)
 spacing:Style.spacing.xxl
 property real availableHeight:Style.space(680)
 readonly property real listHeightLimit:Math.max(0,Math.min(Style.space(390),availableHeight-calendarHeader.implicitHeight-spacing))
 readonly property real dayHeight:Math.min(Style.space(32),Math.max(Style.space(24),availableHeight/17))
 readonly property bool hasSyncWarning:sourceStatuses.some(source => !["ready","loading"].includes(source.status))
 property bool showSyncStatus:false
 property int year:now.getFullYear()
 property int month:now.getMonth()
 property real selected:0
 property string sourceFilter:""
 property string detailsId:""
 property int visibleCount:20
 readonly property var sourceStatuses: sources.filter(source => activeFilter ? source.sourceId===activeFilter : sources.length===1 || source.stale===true || !["ready","loading"].includes(source.status))
 property real returnPosition:0
 readonly property var sources:agenda ? (agenda.sources || []) : []
 readonly property string activeFilter:sources.some(source => source.sourceId === sourceFilter) ? sourceFilter : ""
 readonly property var details:detailsId ? resolveDetails() : null
 readonly property var upcoming:filtered(agenda ? agenda.events : [])
 readonly property var highlighted:services && services.agendaAlert
    && !services.doNotDisturb && !selected
    && (!activeFilter || activeFilter === services.agendaAlert.sourceId) ? services.agendaAlert : null
 onSelectedChanged:resetList()
 onActiveFilterChanged:{resetList();detailsId="";showSyncStatus=false}
 onVisibleChanged:if(!visible){detailsId="";showSyncStatus=false}
 function revealRow(item){
  var rowY=item.mapToItem(eventList,0,0).y
  if(rowY<eventScroll.contentY)eventScroll.contentY=rowY
  else if(rowY+item.height>eventScroll.contentY+eventScroll.height)
   eventScroll.contentY=rowY+item.height-eventScroll.height
 }
 function resetList(){
  visibleCount=20
  eventScroll.cancelFlick()
  eventScroll.contentY=0
 }
 function issueLabel(issue){
  var parts=issue.split(":")
  if(parts.length===1)return strings.t("ical.issue."+issue)
  var options=parts[1].split(",").map(key => key==="OTHER" ? strings.t("ical.issue.other") : key)
  return strings.t("ical.issue."+parts[0]).arg(options.join(", "))
 }
 function filtered(items){return activeFilter ? items.filter(event => event.sourceId === activeFilter) : items}
 function sourceName(event){return event.sourceName || strings.t("agenda.defaultSource")}
 function sourceLabels(event, withAccount) {
  var origins=event.origins || [{name:event.sourceName,account:event.account}]
  return origins.map(source => (source.name || strings.t("agenda.defaultSource"))+(withAccount&&source.account?" · "+source.account:"")).join(withAccount?"\n":" · ")
 }
 function resolveDetails() {
  var all=events.concat(upcoming)
  var original=all.find(event => event.id===detailsId)
  return original ? Model.combine(all.filter(event => Model.presentationKey(event)===Model.presentationKey(original)))[0] : null
 }
 function openDetails(event){
  eventScroll.cancelFlick()
  returnPosition=eventScroll.contentY
  detailsId=event.id
  Qt.callLater(function(){detailsScroll.contentY=0;backButton.forceActiveFocus()})
 }
 function openReminder(id){
  // Use the combined view if the reminder is outside the selected source.
  if(!upcoming.some(event => event.id===id))sourceFilter=""
  var event=upcoming.find(item => item.id===id)
  if(event){
   detailsTrigger=null
   openDetails(event)
  }
 }
 function closeDetails(){
  detailsId=""
  Qt.callLater(function(){if(detailsTrigger)detailsTrigger.forceActiveFocus();eventScroll.contentY=Math.min(returnPosition,Math.max(0,eventScroll.contentHeight-eventScroll.height))})
 }
 property var detailsTrigger:null
 property string copiedTarget:""
 property bool copiedWithAccount:false
 property string copiedLink:""
 Timer { id:copiedReset; interval:1800; onTriggered:root.copiedTarget="" }
 function copyMeetingLink(event, tag){
  var url=event?Description.httpsUrl(event.meeting||event.url):null
  if(!url)return
  var copied=Description.httpsUrl(Model.accountLink(event,url,true,agenda?agenda.events:null))||url
  Quickshell.clipboardText=copied
  copiedLink=copied
  copiedWithAccount=Model.hasAccount(copied)
  copiedTarget=tag
  copiedReset.restart()
 }
 function copiedLabel(tag){return strings.t(copiedTarget!==tag?"agenda.copyLink":copiedWithAccount?"agenda.copiedWithAccount":"agenda.copied")}
 function clock(time){return new Date(time).toLocaleTimeString(Qt.locale(strings.language),timeFormat)}
 function dateLabel(time){return new Date(time).toLocaleDateString(Qt.locale(strings.language),Locale.LongFormat)}
 function detailsTime(event){
  if(event.allDay){
   var last=new Date(event.end);last.setDate(last.getDate()-1)
   return dateLabel(event.start)+(Model.dayKey(event.start)===Model.dayKey(last)?"":" — "+dateLabel(last))+" · "+strings.t("ical.allDay")
  }
  return dateLabel(event.start)+" · "+clock(event.start)
       +(event.end>event.start?" — "+(Model.dayKey(event.start)===Model.dayKey(event.end)?"":dateLabel(event.end)+" · ")+clock(event.end):"")
       +" · "+strings.t("agenda.localTime")
 }
 readonly property var agenda:services?services.agenda:null
 readonly property var events:filtered(agenda?agenda.calendarEvents:[])
 readonly property var listed: Model.combine((selected ? events.filter(event => Model.onDay(event,selected)) : upcoming.filter(event => event.end >= now.getTime()))
   .filter(event => !highlighted || Model.presentationKey(event) !== Model.presentationKey(highlighted)))
 readonly property var grouped:Model.groups(listed.slice(0,visibleCount),selected,now)
 readonly property string weekStart:String(store.value("week_start","auto"))
 readonly property int firstDay:weekStart==="sunday"?0:weekStart==="saturday"?6:weekStart==="monday"?1:Qt.locale(strings.language).firstDayOfWeek%7
 readonly property string timeFormat:store.value("clock_24h",true)===true?"HH:mm":"h:mm AP"
 function changeMonth(offset){var d=new Date(year,month+offset,1);if(d.getFullYear()<1970||d.getFullYear()>2200)return;year=d.getFullYear();month=d.getMonth();selected=0;resetList();if(agenda)agenda.setMonth(year,month)}
 function today(){year=now.getFullYear();month=now.getMonth();selected=0;resetList();if(agenda)agenda.setMonth(year,month)}
 function when(event){return event.allDay?strings.t("ical.allDay"):clock(event.start)+(event.end>event.start&&Model.dayKey(event.start)===Model.dayKey(event.end)?"–"+clock(event.end):"")}
 function countdown(event){var value=Model.countdown(event,now);return value.ongoing?strings.t("agenda.ongoing"):strings.t("agenda.inMinutes").arg(value.minutes)}
 function openEvent(event){
  var url=Description.httpsUrl(event.meeting||event.url)
  var safeUrl=url?Description.httpsUrl(Model.accountLink(event,url,false,agenda?agenda.events:null)):""
  if(safeUrl)Qt.openUrlExternally(safeUrl)
 }
 Column {
  width:parent.width
  spacing:root.spacing
  visible:!root.details
 Column {
  id:calendarHeader
  objectName:"agendaCalendarHeader"
  width:parent.width;spacing:Style.spacing.lg
 Row {
  width:parent.width
  Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground; id:previousMonth;objectName:"agendaPreviousMonth";text:"‹";tooltipText:root.strings.t("agenda.previousMonth");Accessible.name:tooltipText;Accessible.role:Accessible.Button;Accessible.onPressAction:clicked();focusable:true;onClicked:root.changeMonth(-1) }
  PanelText { theme:root.theme;width:Math.max(0,parent.width-previousMonth.width-nextMonth.width-todayButton.width);anchors.verticalCenter:parent.verticalCenter;text:new Date(root.year,root.month,1).toLocaleDateString(Qt.locale(root.strings.language),"MMMM yyyy");horizontalAlignment:Text.AlignHCenter;font.bold:true }
  Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground; id:nextMonth;objectName:"agendaNextMonth";text:"›";tooltipText:root.strings.t("agenda.nextMonth");Accessible.name:tooltipText;Accessible.role:Accessible.Button;Accessible.onPressAction:clicked();focusable:true;onClicked:root.changeMonth(1) }
  Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;id:todayButton;text:root.strings.t("agenda.today");focusable:true;onClicked:root.today()}
 }
 Grid {
  width:parent.width;columns:7
  Repeater {model:7
   delegate:PanelText {required property int index;theme:root.theme;width:root.width/7;horizontalAlignment:Text.AlignHCenter;text:Qt.locale(root.strings.language).dayName((root.firstDay+index)%7||7,Locale.ShortFormat);opacity:0.9}
  }
  Repeater {model:Calendar.calendar(root.year,root.month,root.firstDay)
   delegate:CalendarDay {
    countLabel:function(n){return n===1?root.strings.t("agenda.oneEvent"):root.strings.t("agenda.manyEvents").arg(n)}
    objectName:"agendaDay"+modelData
    width:root.width/7;height:root.dayHeight
    stamp:new Date(root.year,root.month,modelData).getTime()
    isToday:modelData===root.now.getDate()&&root.month===root.now.getMonth()&&root.year===root.now.getFullYear()
    chosen:modelData!==0&&root.selected===stamp
    events:root.events
    theme:root.theme
    dateLabel:root.dateLabel(stamp)
    onActivated:root.selected=root.selected===stamp?0:stamp
   }
  }
 }
 Dropdown { fontFamily:root.theme?root.theme.family:Style.font.family;
  width:parent.width
  visible:root.sources.length>1
  value:root.activeFilter
  options:[{value:"",label:root.strings.t("agenda.allSources")}].concat(root.sources.map(source => ({
   value:source.sourceId,
   label:(source.metadata.name || root.strings.t("agenda.defaultSource"))+(source.metadata.account?" · "+source.metadata.account:"")
  })))
  onChanged:function(value){root.sourceFilter=value}
 }
 Row {
  width:parent.width;spacing:Style.spacing.sm
  PanelText {
   theme:root.theme
   width:parent.width-(refreshButton.visible?refreshButton.width+parent.spacing:0)-(syncButton.visible?syncButton.width+parent.spacing:0)
   anchors.verticalCenter:parent.verticalCenter
   text:root.selected ? root.dateLabel(root.selected) : root.strings.t("agenda.upcoming")
   font.bold:true
  }
  Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;
   id:refreshButton
   text:root.strings.t("ical.refresh")
   visible:!!root.agenda&&root.agenda.connected
   enabled:visible&&root.agenda.enabled&&!root.agenda.busy
   focusable:true
   onClicked:root.agenda.refresh()
  }
  Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground; accent:root.theme?root.theme.accent:Commons.Color.accent;
   id:syncButton
   objectName:"agendaSyncStatus"
   text:root.hasSyncWarning?"⚠":"ⓘ"
   tooltipText:root.strings.t("agenda.syncStatus")
   Accessible.name:root.strings.t(root.hasSyncWarning?"agenda.syncWarning":"agenda.syncStatus")
   visible:root.sourceStatuses.length>0
   selected:root.showSyncStatus
   Accessible.checkable:true
   Accessible.checked:root.showSyncStatus
   focusable:true
   onClicked:root.showSyncStatus=!root.showSyncStatus
  }
 }
 Rectangle {
  id:syncPanel
  visible:root.showSyncStatus&&syncButton.visible
  width:parent.width
  implicitHeight:statusScroll.height+2*Style.spacing.xl
  radius:Style.cornerRadius
  color:Util.alpha(root.theme?root.theme.foreground:Commons.Color.menu.text,0.06)
  Flickable {
   id:statusScroll
   x:Style.spacing.xl;y:Style.spacing.xl
   width:parent.width-2*x
   height:Math.min(statusColumn.implicitHeight,Math.min(Style.space(144),root.availableHeight*0.17))
   contentWidth:width;contentHeight:statusColumn.implicitHeight
   clip:true;boundsBehavior:Flickable.StopAtBounds;flickableDirection:Flickable.VerticalFlick
   QQC.ScrollBar.vertical:QQC.ScrollBar {}
   Column {
    id:statusColumn
    width:parent.width-Style.space(10);spacing:Style.spacing.xxl
    Repeater {
     model:root.sourceStatuses
     delegate:Column {
      id:sourceStatus
      required property var modelData
      width:parent.width;spacing:Style.spacing.sm
      PanelText {
       theme:root.theme;width:parent.width;font.bold:true
       text:sourceStatus.modelData.metadata.name || root.strings.t("agenda.defaultSource")
      }
      PanelText {
       theme:root.theme;width:parent.width
       text:root.strings.t("ical.status."+sourceStatus.modelData.status)
      }
      Repeater {
       model:sourceStatus.modelData.status==="partial" ? (sourceStatus.modelData.issues || []) : []
       delegate:PanelText {
        required property string modelData
        theme:root.theme;width:parent.width;text:root.issueLabel(modelData)
       }
      }
      PanelText {
       theme:root.theme;width:parent.width
       visible:sourceStatus.modelData.stale===true
       text:root.strings.t("ical.stale")
      }
      PanelText {
       theme:root.theme;width:parent.width;opacity:0.9
       visible:sourceStatus.modelData.lastUpdated.getTime()>0
       text:root.strings.t("agenda.updated").arg(sourceStatus.modelData.lastUpdated.toLocaleString(Qt.locale(root.strings.language),Locale.ShortFormat))
      }
     }
    }
   }
  }
 }
 }
 Flickable {
  id:eventScroll
  objectName:"agendaEventScroll"
  width:parent.width;height:Math.min(eventList.implicitHeight,root.listHeightLimit)
  contentWidth:width;contentHeight:eventList.implicitHeight
  clip:true;boundsBehavior:Flickable.StopAtBounds;flickableDirection:Flickable.VerticalFlick
  QQC.ScrollBar.vertical:QQC.ScrollBar {}
  Column {
   id:eventList
   width:eventScroll.width-Style.space(10)
   spacing:Style.spacing.xxl
 Rectangle {
  visible:!!root.highlighted;width:parent.width;height:notice.implicitHeight+2*Style.spacing.lg
  radius:Style.space(10);color:Util.alpha(root.theme?root.theme.foreground:Commons.Color.menu.text,0.08)
  Column {
   id:notice
   x:Style.spacing.lg;y:x;width:parent.width-2*x;spacing:Style.spacing.sm
   PanelText {
    theme:root.theme;width:parent.width;font.bold:true
    text:root.highlighted ? root.highlighted.title : ""
    maximumLineCount:2;elide:Text.ElideRight
   }
   PanelText {
    theme:root.theme;width:parent.width
    text:root.highlighted ? root.when(root.highlighted)+" · "+root.countdown(root.highlighted)+" · "+root.sourceName(root.highlighted) : ""
   }
   Row {
    spacing:Style.spacing.sm
    Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;text:root.strings.t("agenda.join");visible:!!root.highlighted&&!!root.highlighted.meeting;focusable:true;bordered:true;onClicked:root.openEvent(root.highlighted)}
    Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;objectName:"agendaCopyHighlight";text:root.copiedLabel("highlight");visible:!!root.highlighted&&!!root.highlighted.meeting;focusable:true;onClicked:root.copyMeetingLink(root.highlighted,"highlight")}
    Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;id:noticeDetails;text:root.strings.t("agenda.details");focusable:true;onClicked:{root.detailsTrigger=noticeDetails;root.openDetails(root.highlighted)}}
    Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;
     objectName:"agendaDismiss"
     text:root.strings.t("agenda.dismissAlert")
     focusable:true
     onClicked:if(root.highlighted)root.services.dismissAgenda(root.highlighted.reminderId||root.highlighted.id)
    }
   }
  }
 }
 PanelText {
  theme:root.theme;width:parent.width;visible:root.grouped.length===0&&!root.highlighted
  text:root.agenda&&!root.agenda.connected?root.strings.t(root.agenda.status==="disconnected"?"agenda.connectHint":"ical.status."+root.agenda.status)
     :root.agenda&&!root.agenda.enabled?root.strings.t("ical.status.disabled")
     :root.selected?root.strings.t("agenda.emptyDay"):root.strings.t("ical.noEvents")
  opacity:0.75
 }
 // Sem calendário, o próprio estado vazio leva até onde se conecta um.
 Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;
  objectName:"agendaConnect"
  visible:!!root.agenda&&!root.agenda.connected&&root.agenda.status==="disconnected"&&!root.highlighted
  text:root.strings.t("agenda.connect")
  bordered:true
  focusable:true
  onClicked:root.settingsRequested("alerts")
 }
 Repeater {
  model:root.grouped
  delegate:Column {
   required property var modelData
   width:eventList.width;spacing:Style.spacing.md
   PanelText {theme:root.theme;width:parent.width;visible:!root.selected;text:root.dateLabel(modelData.date);font.bold:true;bottomPadding:Style.spacing.xxs}
   Repeater {
    model:modelData.events
    delegate:QQC.AbstractButton {
     id:eventRow
     required property var modelData
     width:eventList.width
     implicitHeight:Math.max(Style.space(44),eventText.implicitHeight+2*Style.spacing.lg)
     hoverEnabled:true
     focusPolicy:Qt.StrongFocus
     Accessible.name:modelData.title+" · "+root.when(modelData)+" · "+root.sourceLabels(modelData,false)
     onClicked:{root.detailsTrigger=eventRow;root.openDetails(modelData)}
     background:Rectangle {
      radius:Style.space(8)
      color:Util.alpha(root.theme?root.theme.foreground:Commons.Color.menu.text,eventRow.hovered||eventRow.activeFocus?0.12:0.05)
      border.width:eventRow.activeFocus?2:0
      border.color:root.theme?root.theme.accent:Commons.Color.menu.text
     }
     Column {
      id:eventText
      x:Style.spacing.xl;y:Style.spacing.lg;width:parent.width-2*x;spacing:Style.spacing.sm
      PanelText {id:eventTitle;theme:root.theme;width:parent.width;text:eventRow.modelData.title;font.bold:true;maximumLineCount:2;elide:Text.ElideRight}
      Row {
       width:parent.width;spacing:Style.spacing.sm
       PanelText {id:eventTime;theme:root.theme;text:root.when(eventRow.modelData);opacity:0.92}
       Rectangle {id:sourceDot;anchors.verticalCenter:parent.verticalCenter;width:Style.space(7);height:width;radius:width/2;border.width:1;border.color:Util.alpha(root.theme?root.theme.foreground:Commons.Color.menu.text,0.45);color:eventRow.modelData.sourceColor || (root.theme?root.theme.accent:Commons.Color.menu.text)}
       PanelText {theme:root.theme;width:Math.max(0,parent.width-eventTime.width-sourceDot.width-2*parent.spacing);maximumLineCount:1;elide:Text.ElideRight;text:root.sourceLabels(eventRow.modelData,false);opacity:0.92}
      }
     }
     onActiveFocusChanged:if(activeFocus)root.revealRow(eventRow)
     QQC.ToolTip.visible:eventTitle.truncated&&(hovered||activeFocus)
     QQC.ToolTip.delay:600
     QQC.ToolTip.text:root.strings.t("agenda.details")
    }
   }
  }
 }
 Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;
  id:moreButton
  visible:root.listed.length>root.visibleCount
  text:root.strings.t("agenda.more").arg(root.listed.length-root.visibleCount)
  focusable:true
  onActiveFocusChanged:if(activeFocus)root.revealRow(moreButton)
  onClicked:root.visibleCount+=20
 }
  }
 }
 }
 Column {
  width:parent.width;spacing:Style.spacing.lg;visible:!!root.details
  Keys.onEscapePressed:function(event){root.closeDetails();event.accepted=true}
  Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;id:backButton;text:root.strings.t("agenda.back");focusable:true;onClicked:root.closeDetails()}
  Flickable {
   id:detailsScroll
   width:parent.width;height:Math.min(detailBody.implicitHeight,Math.max(0,root.availableHeight-backButton.height-parent.spacing))
   contentWidth:width;contentHeight:detailBody.implicitHeight
   clip:true;boundsBehavior:Flickable.StopAtBounds;flickableDirection:Flickable.VerticalFlick
   QQC.ScrollBar.vertical:QQC.ScrollBar {}
   Column {
    id:detailBody
    width:detailsScroll.width-Style.space(10)
    spacing:Style.spacing.lg
  PanelText {theme:root.theme;width:parent.width;text:root.details?root.details.title:"";font.pixelSize:Style.font.heading;wrapMode:Text.Wrap}
  PanelText {theme:root.theme;width:parent.width;text:root.details?root.sourceLabels(root.details,true):"";opacity:0.85;wrapMode:Text.Wrap}
  PanelText {theme:root.theme;width:parent.width;text:root.details?root.detailsTime(root.details):""}
  PanelText {
   theme:root.theme;width:parent.width;opacity:0.85
   visible:!!root.details&&!root.details.allDay&&root.details.end>root.details.start
   text: {
    if(!visible)return ""
    var minutes=Math.ceil((root.details.end-root.details.start)/60000)
    var duration=minutes>=60 ? root.strings.t("agenda.hoursMinutes").arg(Math.floor(minutes/60)).arg(minutes%60)
                            : root.strings.t("agenda.minutes").arg(minutes)
    return root.strings.t("agenda.duration").arg(duration)
   }
  }
  PanelText {theme:root.theme;width:parent.width;visible:!!root.details&&!!root.details.location&&!/^https:\/\//i.test(root.details.location);text:root.details?root.details.location:"";wrapMode:Text.Wrap}
  Row {
   spacing:Style.spacing.sm
   Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;text:root.strings.t("agenda.join");visible:!!root.details&&!!root.details.meeting;bordered:true;focusable:true;onClicked:root.openEvent(root.details)}
   Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;objectName:"agendaCopyDetails";text:root.copiedLabel("details");visible:!!root.details&&!!root.details.meeting;focusable:true;onClicked:root.copyMeetingLink(root.details,"details")}
   Button { fontFamily:root.theme?root.theme.family:Style.font.family; foreground:root.theme?root.theme.foreground:Commons.Color.foreground;
    text:root.strings.t("agenda.open")
    visible:!!root.details&&!!root.details.url&&root.details.url!==root.details.meeting
    focusable:true
    onClicked:root.openEvent(Object.assign({},root.details,{meeting:""}))
   }
  }
  PanelText {theme:root.theme;width:parent.width;font.bold:true;text:root.strings.t("agenda.description")}
  TextEdit {
   width:parent.width
   objectName:"agendaDescription"
   text:Description.toRichText(root.details&&root.details.description&&root.details.description.text ? root.details.description.text : root.strings.t("agenda.noDescription"), String(color))
   textFormat:TextEdit.RichText
   onLinkActivated:function(link){
    var target=Description.httpsUrl(link)
    var safeUrl=target?Description.httpsUrl(Model.accountLink(root.details,target,false)):""
    if(safeUrl)Qt.openUrlExternally(safeUrl)
   }
   readOnly:true;selectByMouse:true;wrapMode:TextEdit.Wrap
   color:root.theme?root.theme.foreground:Commons.Color.menu.text
   font.family:root.theme?root.theme.family:Style.font.family
   font.pixelSize:Style.font.body
   Accessible.name:root.strings.t("agenda.description")
  }
  PanelText {theme:root.theme;width:parent.width;visible:!!root.details&&!!root.details.description&&root.details.description.truncated;text:root.strings.t("agenda.truncated")}
 }
  }
 }
}
