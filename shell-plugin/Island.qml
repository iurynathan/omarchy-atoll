import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "BarLayout.js" as Layout
import "IslandModel.js" as Model
import "AgendaModel.js" as Agenda
import "AgendaDescription.js" as Description
import "PieceOptions.js" as Options

BarWidget {
  id: root
  moduleName: "iurynathan.atoll"
  readonly property bool preview:false
  readonly property var sharedService:bar&&bar.shell?bar.shell.serviceFor(moduleName):null
  property var registeredService:null
  onSharedServiceChanged: {
    if(registeredService)registeredService.unregisterWidget(root)
    registeredService=sharedService
    if(registeredService)registeredService.registerWidget(root)
  }
  Component.onDestruction:if(registeredService)registeredService.unregisterWidget(root)

  // The host injects the service after constructing the widget.
  QtObject {
    id:defaults
    readonly property var data:({})
    function value(key,fallback){return fallback}
  }
  readonly property var config:sharedService?sharedService.settingsStore:defaults
  readonly property var weather:sharedService?sharedService.weather:null
  Strings { id: strings; directory: Qt.resolvedUrl("i18n"); choice: String(config.value("language", "auto")) }
  Expanded { id: expanded; island: root; store: config; strings: strings; water: root.sharedService?root.sharedService.water:null }
  readonly property bool expandedOpen: expanded.opened
  readonly property string expandedPage: expanded.page
  readonly property date now: clock.date
  readonly property string weatherLabel: weather?weather.label:""
  readonly property var forecastDays:weather&&weather.report?weather.report.days||[]:[]
  function weatherIcon(code){return Model.weatherIcon(code,true)}
  readonly property string barPosition:bar&&bar.position?bar.position:"top"
  readonly property var barWindow:root.QsWindow.window
  readonly property var barScreen:barWindow?barWindow.screen:null
  TransformWatcher { id:barTransform;a:root.barWindow?root.barWindow.contentItem:null;b:root }
  readonly property point barOrigin: {
    barTransform.transform // Track moves and resizing anywhere in the item's parent chain.
    return barWindow?root.mapToItem(barWindow.contentItem,0,0):Qt.point(0,0)
  }
  readonly property bool presenting:!!(sharedService&&sharedService.presenting)
  function togglePresentation(){if(sharedService)sharedService.setPresentation(!presenting)}
  readonly property var meetingNotice: {
    if(doNotDisturb||presenting||!sharedService||!sharedService.agendaAlert)return null
    var event=sharedService.agendaAlert, countdown=Agenda.countdown(event,now)
    var meetingUrl=Description.httpsUrl(event.meeting||"")
    // Nível visual na pílula: calma, atenção (≤5 min) e agora (em andamento).
    return {kind:"meeting",eventId:event.id,
      level:countdown.ongoing?"now":countdown.minutes<=5?"attention":"calm",
      title:countdown.ongoing?strings.t("agenda.meetingNow"):strings.t("agenda.meetingSoon").arg(countdown.minutes),
      actionKind:meetingUrl?"join":"",
      actionLabel:meetingUrl?strings.t("agenda.join"):"",
      actionUrl:meetingUrl||""}
  }
  readonly property var focusNotice: {
    if(presenting||!sharedService||!sharedService.focusing)return null
    return {
      kind:"focus",
      title:strings.t("focus.pill").arg(Model.duration(sharedService.focusRemainingSec)),
      actionKind:"stopFocus",
      actionLabel:strings.t("focus.stopShort")
    }
  }
  property var trackNotice:null
  property var retainedNotice:null
  property string committedTrack:""
  readonly property string trackSignature:title+"\n"+artist
  readonly property bool doNotDisturb:config.value("notif_dnd",false)===true||!!(sharedService&&sharedService.doNotDisturb)
  readonly property bool trackPreviewAllowed:!presenting&&Model.trackPreviewAllowed(config.data,doNotDisturb)
  onTrackPreviewAllowedChanged:if(!trackPreviewAllowed){trackNotice=null;peekTimer.stop()}
  readonly property var serviceNotice: !doNotDisturb&&sharedService ? sharedService.alert : null
  readonly property var noticeData: presenting ? {kind:"presentation",title:strings.t("presentation.active")}
    : serviceNotice&&serviceNotice.kind!=="water" ? serviceNotice
    : meetingNotice || serviceNotice || (trackPreviewAllowed ? trackNotice : null) || focusNotice
  onNoticeDataChanged:if(noticeData)retainedNotice=noticeData
  onPresentingChanged:{
    trackNotice=null
    peekTimer.stop()
    if(presenting)retainedNotice={kind:"presentation",title:strings.t("presentation.active")}
  }
  onTrackSignatureChanged:trackSettle.restart()
  Timer {
    id:trackSettle;interval:180
    onTriggered:{
      if(!root.hasMedia||!root.title)return
      var changed=root.committedTrack!==""&&root.committedTrack!==root.trackSignature
      root.committedTrack=root.trackSignature
      if(changed&&root.trackPreviewAllowed){root.trackNotice={kind:"track",title:root.title,body:root.artist};peekTimer.restart()}
    }
  }
  Timer { id:peekTimer;interval:4000;onTriggered:root.trackNotice=null }
  function openExpanded(page, byHover) { expanded.openedByHover=byHover===true; expanded.show(page || "home") }
  function closeExpanded() { expanded.close() }
  function close() { closeExpanded() }
  function closeForPopoutSwitch() { closeExpanded() }
  Connections {
    target: expanded
    function onOpenedChanged() {
      if (!root.bar) return
      if (expanded.opened) {
        if (typeof root.bar.requestPopout === "function") root.bar.requestPopout(root)
        if (typeof root.bar.setCenterHoverRevealSuppressed === "function") root.bar.setCenterHoverRevealSuppressed(true)
      } else {
        if (root.bar.activePopout === root && typeof root.bar.releasePopout === "function") root.bar.releasePopout(root)
        if (typeof root.bar.setCenterHoverRevealSuppressed === "function") root.bar.setCenterHoverRevealSuppressed(false)
      }
    }
  }
  Timer { id:hoverOpen; interval:Math.max(0,Math.min(2000,Number(config.value("hover_delay_ms",120)))); onTriggered:if(pillMouse.containsMouse&&!pill.actionHovered&&!expanded.opened)root.openExpanded("home",true) }
  Timer { id:hoverClose; interval:220; onTriggered:if(expanded.openedByHover&&!pillMouse.containsMouse&&!expanded.containsMouse)expanded.close() }
  Connections { target:expanded; function onContainsMouseChanged() { if(expanded.containsMouse)hoverClose.stop(); else if(expanded.openedByHover)hoverClose.restart() } }

  QtObject { id: clock; property date date: new Date() }
  Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.date = new Date() }
  readonly property var player:sharedService?sharedService.player:null
  readonly property var players:sharedService?sharedService.players:[]
  MediaState {
    id:mediaState
    sourceId:root.player?root.player.dbusName:""
    present:!!root.player
    playing:!!root.player&&root.player.isPlaying
    title:root.player?String(root.player.trackTitle||"").slice(0,1000):""
    artist:root.player?String(root.player.trackArtist||"").slice(0,1000):""
    art:root.player?String(root.player.trackArtUrl||""):""
  }
  readonly property bool hasMedia:!presenting&&mediaState.hasMedia
  readonly property string title:mediaState.snapshot?mediaState.snapshot.title:""
  readonly property string artist:mediaState.snapshot?mediaState.snapshot.artist:""
  readonly property string art:mediaState.snapshot?mediaState.snapshot.art:""
  readonly property string elapsedText: Model.duration(position)
  readonly property string lengthText: Model.duration(player?player.length:0)
  property real position: 0
  onPlayerChanged: {
    position = player && player.positionSupported ? player.position : 0
    trackNotice = null
    committedTrack = ""
    peekTimer.stop()
  }
  IslandAudio { id:systemAudio }
  readonly property bool volumeAvailable:systemAudio.available
  readonly property real playbackVolume:systemAudio.volume
  function setVolume(value){systemAudio.setVolume(value)}
  Connections { target:systemAudio; function onVolumeChanged(){root.volumeShown=true;volumeTimer.restart()} }
  property bool volumeShown: false
  readonly property string timeMode:Options.get(optionItem("time"),"time_mode",String(config.value("time_mode","elapsed_total")))
  readonly property string clockLabel: clock.date.toLocaleTimeString(Qt.locale(strings.language), config.value("clock_24h", true) === true ? "HH:mm" : "h:mm AP")
  function optionItem(id){var layout=Layout.current(config.data);for(var i=0;i<layout.length;i++)if(layout[i].id===id)return layout[i];return {}}
  readonly property var available: ({ art: hasMedia, title: hasMedia && title !== "", artist: hasMedia && artist !== "", controls: hasMedia, time: hasMedia && timeMode !== "off", clock: true, date: true, weather: weatherLabel !== "", eq: hasMedia && Options.get(optionItem("eq"),"eq_style",config.value("eq_style","bars")) !== "off", volume: volumeAvailable && (volumeShown||Options.get(optionItem("volume"),"volume_always",false)) })
  readonly property string piecesJson: JSON.stringify(Model.visibleLayout(Layout.current(config.data), available))
  readonly property var pieces: JSON.parse(piecesJson)
  readonly property real fontSize: Options.fontSize({},Number(config.value("font_size",12))||12,root.barSize,Style.space(1))
  // Sem escolha salva, a ilha usa a fonte do Omarchy; "current" é a escolha explícita de Sans.
  readonly property string family: config.value("font_mode", "omarchy") === "current" ? "Sans" : config.value("font_mode", "omarchy") === "custom" ? String(config.value("font_family", "Sans")).slice(0,160) : Style.font.family
  function cssColor(value,fallback){return Options.color(value,fallback)}
  readonly property color barForeground: bar && bar.barForeground !== undefined ? bar.barForeground : Commons.Color.bar.text
  readonly property color foreground: config.value("text_color_override", false) === true ? cssColor(config.value("text_color", ""), Commons.Color.foreground) : Commons.Color.foreground
  readonly property color background: config.value("bg_color_override", false) === true ? cssColor(config.value("bg_color", ""), Commons.Color.background) : Commons.Color.background
  property color coverAccent: Commons.Color.accent
  readonly property color mediaAccent:config.value("accent_auto",true)===true&&hasMedia?coverAccent:accent
  readonly property color accent: config.value("accent_color_override", false) === true ? cssColor(config.value("accent_color", ""), Commons.Color.accent) : Commons.Color.accent
  Canvas {
    id:accentSampler
    width:16; height:16; opacity:0
    property string cached:""
    Connections {
      target:root
      function onArtChanged() {
        if(accentSampler.cached)accentSampler.unloadImage(accentSampler.cached)
        accentSampler.cached=root.art
        root.coverAccent=Commons.Color.accent
        if(root.art)accentSampler.loadImage(root.art)
      }
    }
    Component.onCompleted:if(root.art){cached=root.art;loadImage(root.art)}
    onImageLoaded:requestPaint()
    onPaint: {
      if(!cached||!isImageLoaded(cached))return
      var ctx=getContext("2d");ctx.reset();ctx.drawImage(cached,0,0,16,16)
      var pixels=ctx.getImageData(0,0,16,16).data,r=0,g=0,b=0,count=0
      for(var i=0;i<pixels.length;i+=4) {
        var max=Math.max(pixels[i],pixels[i+1],pixels[i+2]),min=Math.min(pixels[i],pixels[i+1],pixels[i+2])
        if(pixels[i+3]<128||max<55||min>220||max-min<25)continue
        r+=pixels[i];g+=pixels[i+1];b+=pixels[i+2];count++
      }
      if(count)root.coverAccent=Qt.rgba(r/count/255,g/count/255,b/count/255,1)
    }
  }
  function openSettings(page) {
    expanded.close()
    if(bar&&bar.shell)bar.shell.summon(root.moduleName,JSON.stringify({page:page||"bar",screen:barScreen?barScreen.name:""}))
  }
  function handleQuickAction() {
    if (!noticeData) return
    if (noticeData.actionKind === "join" && noticeData.actionUrl) {
      // A conta do Google é resolvida só no clique: o aviso se recalcula a cada segundo.
      var alertEvent = noticeData.kind === "meeting" && sharedService ? sharedService.agendaAlert : null
      var safeUrl = Description.httpsUrl(Agenda.accountLink(alertEvent, noticeData.actionUrl, false, sharedService && sharedService.agenda ? sharedService.agenda.events : null))
      if (safeUrl) Qt.openUrlExternally(safeUrl)
    } else if (noticeData.actionKind === "drink" && noticeData.canDrink === true && sharedService && sharedService.water) {
      var cup = Math.max(50, Math.min(1500, Math.round(Number(config.value("water_cup_ml", 250)) || 250)))
      sharedService.water.change(cup)
    } else if (noticeData.actionKind === "stopFocus" && sharedService) {
      sharedService.stopFocus()
    }
  }
  function action(name) {
    if (!player) return
    if (name === "previous" && player.canGoPrevious) player.previous()
    else if (name === "next" && player.canGoNext) player.next()
    else if (name === "playPause" && player.canTogglePlaying) player.togglePlaying()
  }
  function label(id, item) {
    if (id === "clock") return clock.date.toLocaleTimeString(Qt.locale(strings.language),Options.clockPattern(item,config.value("clock_24h",true)===true))
    if (id === "date") return clock.date.toLocaleDateString(Qt.locale(strings.language),Options.datePattern(item))
    if (id === "weather") {
      var mode=Options.get(item,"weather_mode","both")
      if(!weather||!weather.report)return mode==="icon"?"":weatherLabel
      return mode==="icon"?root.weatherIcon(weather.report.code):mode==="temperature"?weather.report.temperature+"°":weather.label
    }
    if (id === "title") return title
    if (id === "artist") return artist
    if (id === "separator") return item.text
    if (id === "time") return Model.trackTime(position, player ? player.length : 0, Options.get(item,"time_mode",timeMode))
    if (id === "volume") return " " + Math.round(playbackVolume * 100) + "%"
    return ""
  }
  readonly property real maxPillWidth:Math.min(Style.space(900),(root.QsWindow.window&&root.QsWindow.window.screen?root.QsWindow.window.screen.width:1920)*0.55)
  readonly property var equalizerLevels:sharedService?sharedService.cava.levels:[0,0,0,0,0]
  function cycleTrackTime(item){
    if(!sharedService)return
    var mode=Options.get(item,"time_mode",root.timeMode),next=mode==="elapsed_total"?"remaining_total":mode==="elapsed"?"remaining":mode==="remaining"?"elapsed":"elapsed_total",layout=Layout.current(config.data).slice()
    for(var i=0;i<layout.length;i++)if(layout[i].id==="time"){var copy=Object.assign({},layout[i]);copy.time_mode=next;layout[i]=copy;break}
    config.set("bar_layout",layout)
  }
  implicitWidth:pill.implicitWidth
  implicitHeight: pill.implicitHeight
  readonly property real pillOpacity:!vertical&&expanded.opened && config.value("open_style","below")==="morph" ? 0 : 1
  Behavior on implicitWidth { NumberAnimation { duration:Style.duration(200); easing.type:Easing.OutCubic } }
  Timer {
    interval: 1000; repeat: true; running: root.hasMedia
    onTriggered: { if (root.player && root.player.positionSupported) { root.player.positionChanged(); root.position = root.player.position } }
  }
  Timer { id: volumeTimer; interval: 1600; onTriggered: root.volumeShown = false }
  MouseArea {
    id:pillMouse
    hoverEnabled:true
    onEntered: { hoverClose.stop(); if(config.value("hover_expand",true)===true)hoverOpen.restart() }
    onExited: { hoverOpen.stop(); if(config.value("hover_expand",true)===true)hoverClose.restart() }
    anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: function(mouse) { if (mouse.button === Qt.MiddleButton) root.action("playPause"); else if(mouse.button === Qt.RightButton)root.openSettings(); else if(expanded.opened)expanded.close(); else root.openExpanded("home") }
    onWheel: function(wheel) {
      if (config.value("scroll_volume", true) !== true || !root.volumeAvailable || !wheel.angleDelta.y) return
      root.setVolume(root.playbackVolume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))
      root.volumeShown = true; volumeTimer.restart()
    }
  }
  PillView {
    id:pill
    anchors.fill:parent
    state:root;config:root.config;strings:strings
    onActionRequested:function(name){root.action(name)}
    onQuickActionRequested:root.handleQuickAction()
    onNoticeRequested:function(page){
      if(root.noticeData&&root.noticeData.kind==="meeting")expanded.showReminder(root.noticeData.eventId)
      else root.openExpanded(page)
    }
    onTimeRequested:function(item){root.cycleTrackTime(item)}
  }
}
