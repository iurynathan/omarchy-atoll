import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ExpandedModel.js" as Model
import "IslandModel.js" as IslandModel
import "AgendaDescription.js" as Description
import "AgendaModel.js" as AgendaModel

PanelWindow {
 id: root
 objectName:"islandExpanded"
 required property var island
 required property var store
 required property var strings
 required property var water
 property bool opened: false
 property bool openedByHover: false
 property string page: "home"
 property string displayedPage:"home"
 property real pageOpacity:1
 property real pageOffset:0
 property int pageDirection:1
 property int worldOffsetMin:0
 property bool homeCopied:false
 property bool homeCopiedWithAccount:false
 Timer { id:homeCopiedReset; interval:1800; onTriggered:root.homeCopied=false }
 onPageChanged:changePage()
 onOpenedChanged: if (!opened) {
  keyboardClaimed=false
  reminderId=""
  worldOffsetMin=0
  homeCopied=false
  homeCopiedReset.stop()
  pageTransition.stop()
  displayedPage=page
  pageOpacity=1
  pageOffset=0
 }
 function changePage(){
  pageTransition.stop()
  pageDirection=pages.indexOf(page)>=pages.indexOf(displayedPage)?1:-1
  if(!opened||Style.duration(220)===0){displayedPage=page;pageOpacity=1;pageOffset=0;return}
  pageTransition.start()
 }
 SequentialAnimation {
  id:pageTransition
  ParallelAnimation {
   NumberAnimation { target:root;property:"pageOpacity";to:0;duration:Style.duration(70);easing.type:Easing.OutCubic }
   NumberAnimation { target:root;property:"pageOffset";to:-Style.space(8)*root.pageDirection;duration:Style.duration(70);easing.type:Easing.OutCubic }
  }
  ScriptAction { script:{root.displayedPage=root.page;root.pageOffset=Style.space(12)*root.pageDirection;if(scroll.contentItem)scroll.contentItem.contentY=0} }
  ParallelAnimation {
   NumberAnimation { target:root;property:"pageOpacity";to:1;duration:Style.duration(150);easing.type:Easing.OutCubic }
   NumberAnimation { target:root;property:"pageOffset";to:0;duration:Style.duration(150);easing.type:Easing.OutCubic }
  }
 }
 property string reminderId:""
 readonly property bool presenting:island.presenting
 onPresentingChanged:if(presenting)reminderId=""
 function showReminder(id){
  if(presenting)return
  reminderId=id
  openedByHover=false
  show("agenda")
  revealReminder()
 }
 // Um botão da página que saiu continua com o foco mesmo invisível e
 // responderia a Espaço/Enter; o foco volta para o painel a cada troca.
 onDisplayedPageChanged:{ if(opened)keys.forceActiveFocus(); revealReminder() }
 function revealReminder(){
  if(displayedPage==="agenda"&&opened&&reminderId){
   var id=reminderId
   reminderId=""
   Qt.callLater(function(){if(root.opened&&!root.presenting&&root.displayedPage==="agenda")agendaView.openReminder(id)})
  }
 }
 property bool primed: false
 // Aberto por hover, o painel fica sem teclado até o primeiro clique dentro dele.
 property bool keyboardClaimed: false
 function claimKeyboard(){ keyboardClaimed=true; primed=true; prime.restart(); keys.forceActiveFocus() }
 property real progress: opened ? 1 : 0
 readonly property string edge:island.barPosition
 readonly property bool lateral:edge==="left"||edge==="right"
 readonly property real gap:Style.space(6)
 readonly property rect desktopArea:Qt.rect(edge==="left"?island.barSize:0,edge==="top"?island.barSize:0,
   Math.max(0,width-(lateral?island.barSize:0)),Math.max(0,height-(lateral?0:island.barSize)))
 readonly property string style: String(store.value("open_style","below"))
 readonly property bool morph: !lateral&&style!=="below"
 readonly property bool coversBar: morph&&style==="morph"
 readonly property bool containsMouse: panelHover.hovered||bridgeHover.hovered
 readonly property string citiesRawJson: JSON.stringify(store.value("world_cities",Model.defaultCities))
 readonly property var cities: Model.cities(JSON.parse(citiesRawJson))
 readonly property bool hasWorldPage: {
  const mode = store.value("world_clock_mode",Model.defaultWorldClockMode)
  return mode === "page" || mode === "both"
 }
 readonly property var pages: hasWorldPage ? ["home","world","agenda","water"] : ["home","agenda","water"]
 readonly property real targetWidth:Math.min(Style.space(460),Math.max(0,desktopArea.width-Style.spacing.xxl*2))
 readonly property real panelPadding:Style.spacing.lg*2+Style.spacing.xxl
 readonly property real contentLimit:Math.max(0,desktopArea.height-Style.spacing.xxl*2-header.height-panelPadding)
 readonly property real targetHeight: presenting ? header.height+panelPadding+privateHint.implicitHeight : displayedPage==="agenda"
   ? Math.min(agendaView.implicitHeight,contentLimit)+header.height+panelPadding
   : Math.min(body.implicitHeight+header.height+Style.spacing.xxl*3,desktopArea.height-Style.spacing.xxl*2)
 readonly property date now: island.now
 QtObject { id:mediaTheme;readonly property color foreground:root.island.foreground;readonly property color accent:root.island.mediaAccent }
 Behavior on progress { NumberAnimation { duration:Style.duration(root.opened ? 220 : 140); easing.type:Easing.Bezier; easing.bezierCurve:Style.easeOut } }
 function show(name) {
  if (agendaView.agenda) agendaView.agenda.setMonth(agendaView.year, agendaView.month)
  if (pages.indexOf(name)>=0) page=name
  // Aberto por hover, o painel não toma o teclado: quem está digitando
  // continua na janela de antes. Um clique dentro do painel dá o foco.
  // Uma abertura explícita (clique, atalho, lembrete) sempre pede o teclado,
  // inclusive quando o painel já estava aberto por hover.
  if (!opened) opened=true
  if (!openedByHover) claimKeyboard()
  Qt.callLater(function() { keys.forceActiveFocus() })
 }
 function close() { opened=false }
 function settings(targetPage) {
  var resolved=targetPage||(page==="agenda"||page==="water"?"alerts":page==="world"?"information":"bar")
  close()
  island.openSettings(resolved)
 }
 onPagesChanged: if (pages.indexOf(page)<0) page="home"
 screen:island.barScreen
 anchors { top:true; bottom:true; left:true; right:true }
 color:"transparent"
 exclusionMode:ExclusionMode.Ignore
 visible:opened || progress>0
 WlrLayershell.namespace:"omarchy-keyboard-panel"
 WlrLayershell.layer:WlrLayer.Overlay
 // Sem teclado enquanto só o hover abriu: no Hyprland uma camada OnDemand
 // também pega o foco ao aparecer.
 WlrLayershell.keyboardFocus: !opened ? WlrKeyboardFocus.None : primed ? WlrKeyboardFocus.Exclusive
   : openedByHover && !keyboardClaimed ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand
 Timer { id:prime; interval:80; onTriggered:root.primed=false }
 mask:Region { item:root.opened && root.store.value("click_outside_close",true) === true ? dismiss : card; Region { item:hoverZone } }
 MouseArea {
  id:dismiss
  x:root.desktopArea.x;y:root.desktopArea.y
  width:root.desktopArea.width;height:root.desktopArea.height
  enabled:root.opened
  onClicked:if(root.store.value("click_outside_close",true)===true)root.close()
 }
 // Bridge hover across the gap without taking over the native bar's input region.
 Item {
  id:hoverZone
  visible:!root.coversBar
  x:root.edge==="left"?root.desktopArea.x:root.edge==="right"?card.x+card.width:card.x
  y:root.edge==="top"?root.desktopArea.y:root.edge==="bottom"?card.y+card.height:card.y
  width:root.lateral?root.gap:card.width
  height:root.lateral?card.height:root.gap
  HoverHandler { id:bridgeHover }
 }
 Rectangle {
  id:card
  objectName:"islandExpandedCard"
  HoverHandler { id:panelHover }
  readonly property real startWidth:Math.max(Style.space(40),root.island.width)
  width:root.morph ? startWidth+(root.targetWidth-startWidth)*root.progress : root.targetWidth
  height:root.morph ? root.island.height+(root.targetHeight-root.island.height)*root.progress : root.targetHeight
  x:root.edge==="left"?root.desktopArea.x+root.gap
    : root.edge==="right"?root.desktopArea.width-width-root.gap
    : Util.clamp(root.island.barOrigin.x+(root.island.width-width)/2,Style.spacing.xxl,root.width-width-Style.spacing.xxl)
  y:root.edge==="top"?(root.coversBar?0:root.desktopArea.y+root.gap)
    : root.edge==="bottom"?(root.coversBar?root.height:root.desktopArea.height-root.gap)-height
    : Util.clamp(root.island.barOrigin.y+(root.island.height-height)/2,Style.spacing.xxl,root.height-height-Style.spacing.xxl)
  radius:root.morph ? Math.min(height/2,Style.space(10)+(Number(root.store.value("radius_expanded",30))-Style.space(10))*root.progress) : Style.space(Number(root.store.value("radius_expanded",30)))
  opacity:root.morph ? 1 : root.progress
  scale:root.morph ? 1 : 0.97+0.03*root.progress
  transformOrigin:root.edge==="bottom"?Item.Bottom:root.edge==="left"?Item.Left:root.edge==="right"?Item.Right:Item.Top
  color:root.island.background
  border.width:root.store.value("border",true)===true ? 1 : 0
  border.color:Util.alpha(root.island.foreground,0.18)
  clip:true
  Behavior on height { enabled:root.progress===1; NumberAnimation { duration:Style.duration(200); easing.type:Easing.OutCubic } }
  MouseArea { anchors.fill:parent; onClicked:{} }
  // Por cima de tudo: o primeiro clique num painel aberto por hover pede o
  // teclado e segue para o controle clicado.
  MouseArea {
   anchors.fill:parent; z:1000
   enabled:root.opened&&root.openedByHover&&!root.keyboardClaimed
   acceptedButtons:Qt.AllButtons
   onPressed:function(mouse){ root.claimKeyboard(); mouse.accepted=false }
  }
  Item {
   id:keys
   anchors.fill:parent
   opacity:Math.max(0,Math.min(1,(root.progress-0.3)/0.7))
   focus:true
   Keys.onPressed:function(event) {
    if(event.key===Qt.Key_Escape) { root.close(); event.accepted=true }
    else if(event.key===Qt.Key_Comma && (event.modifiers & Qt.ControlModifier)) { root.settings(); event.accepted=true }
    else if(event.key>=Qt.Key_1 && event.key<Qt.Key_1+root.pages.length) { root.page=root.pages[event.key-Qt.Key_1]; event.accepted=true }
    else if(event.key===Qt.Key_Left || event.key===Qt.Key_Right) { var i=root.pages.indexOf(root.page)+(event.key===Qt.Key_Right?1:-1); if(i>=0&&i<root.pages.length)root.page=root.pages[i]; event.accepted=true }
   }
   Item {
    id:header
    x:Style.spacing.xxl;y:Style.spacing.lg
    width:parent.width-Style.spacing.xxl*2
    height:Math.max(tabs.height,presentationButton.implicitHeight)
    ExpandedTabs {
     id:tabs
     width:parent.width-presentationButton.width-settingsButton.width-Style.spacing.sm*2
     anchors.verticalCenter:parent.verticalCenter
     visible:!root.presenting
     theme:root.island;store:root.store;strings:root.strings
     pages:root.pages;page:root.page
     onSelected:function(name){root.page=name}
    }
    PanelText {
     visible:root.presenting
     anchors.verticalCenter:parent.verticalCenter
     width:tabs.width;theme:root.island
     text:root.strings.t("presentation.active");font.bold:true
    }
    // Entrada visível para as Configurações; antes só havia clique direito e Ctrl+,.
    Button { foreground:root.island.foreground;
     id:settingsButton
     objectName:"islandSettingsButton"
     anchors.right:presentationButton.left;anchors.rightMargin:Style.spacing.sm;anchors.verticalCenter:parent.verticalCenter
     text:"\uf013"
     tooltipText:root.strings.t("expanded.settings")+" (Ctrl+,)"
     Accessible.role:Accessible.Button
     Accessible.name:root.strings.t("expanded.settings")
     Accessible.onPressAction:clicked()
     focusable:true
     // Em apresentação, abre a Barra: Avisos mostra nomes e contas dos calendários.
     onClicked:root.settings(root.presenting?"bar":"")
    }
    Button { foreground:root.island.foreground; accent:root.island.accent;
     id:presentationButton
     objectName:"islandPresentationButton"
     anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter
     // Olho cortado: o modo apresentação esconde conteúdo; o cadeado parecia "bloquear tela".
     text:"\uf070"
     tooltipText:root.strings.t(root.presenting?"presentation.disable":"presentation.enable")
     Accessible.name:tooltipText
     Accessible.checkable:true
     Accessible.checked:root.presenting
     selected:root.presenting
     enabled:!!root.island.sharedService
     focusable:true
     onClicked:root.island.togglePresentation()
    }
   }
   PanelText {
    id:privateHint
    visible:root.presenting
    x:Style.spacing.xxl;y:header.y+header.height+Style.spacing.lg
    width:parent.width-Style.spacing.xxl*2
    theme:root.island
    text:root.strings.t("presentation.hint")
   }
   AgendaView {
    id:agendaView
    objectName:"islandAgenda"
    x:Style.spacing.xxl;y:header.y+header.height+Style.spacing.lg
    width:parent.width-Style.spacing.xxl*2
    availableHeight:Math.min(root.contentLimit,Style.space(680))
    visible:!root.presenting&&root.displayedPage==="agenda"
    opacity:root.pageOpacity
    transform:Translate { x:root.pageOffset }
    theme:root.island;store:root.store;strings:root.strings;now:root.now
    services:root.island.sharedService
    onSettingsRequested:function(page){root.settings(page)}
   }
   QQC.ScrollView {
    id:scroll
    visible:!root.presenting&&root.displayedPage!=="agenda"
    x:Style.spacing.xxl; y:header.y+header.height+Style.spacing.lg
    width:parent.width-Style.spacing.xxl*2; height:parent.height-y-Style.spacing.xxl
    clip:true
    QQC.ScrollBar.horizontal.policy:QQC.ScrollBar.AlwaysOff
    Column {
     id:body
     opacity:root.pageOpacity
     transform:Translate { x:root.pageOffset }
     width:scroll.availableWidth
     spacing:Style.spacing.xxl
     Column {
      width:parent.width; visible:root.displayedPage==="home"; spacing:Style.spacing.lg
      // A hora já está na pílula: aqui ela vira uma linha curta, e o espaço
      // de destaque fica para o que importa agora (reunião, foco, mídia).
      Row {
       objectName: "islandHomeDateLine"
       width: parent.width
       spacing: Style.spacing.sm
       PanelText { id: homeTime; theme: root.island; text: root.island.clockLabel; font.bold: true; font.pixelSize: Style.font.title }
       PanelText { theme: root.island; width: Math.max(0, parent.width - homeTime.width - parent.spacing); anchors.baseline: homeTime.baseline; text: root.now.toLocaleDateString(Qt.locale(root.strings.language), root.strings.t("home.dateFormat")); wrapMode: Text.NoWrap; elide: Text.ElideRight; opacity: 0.75 }
      }
      Rectangle {
       id: onboardingCard
       objectName: "islandHomeOnboarding"
       readonly property var integration: root.island.sharedService ? root.island.sharedService.integration : null
       visible: !!integration && (integration.showShortcutOnboarding || integration.showBarOnboarding)
       width: parent.width
       implicitHeight: onboardingCol.implicitHeight + 2 * Style.spacing.md
       radius: Style.cornerRadius
       color: Util.alpha(root.island.accent, 0.11)
       border.width: 1
       border.color: Util.alpha(root.island.accent, 0.35)

       Column {
        id: onboardingCol
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 2 * Style.spacing.lg)
        spacing: Style.spacing.md

        Column {
         width: parent.width
         visible: !!onboardingCard.integration && onboardingCard.integration.showShortcutOnboarding
         spacing: Style.spacing.xs
         PanelText {
          theme: root.island
          width: parent.width
          font.bold: true
          text: root.strings.t("onboarding.shortcuts.title")
         }
         PanelText {
          theme: root.island
          width: parent.width
          font.pixelSize: Style.font.bodySmall
          opacity: 0.85
          text: root.strings.t("onboarding.shortcuts.body")
         }
         Row {
          spacing: Style.spacing.sm
          Button { fontFamily:root.island.family; foreground:root.island.foreground;
           objectName: "islandOnboardingAcceptShortcuts"
           text: root.strings.t("onboarding.shortcuts.replace")
           bordered: true
           focusable: true
           enabled: !!onboardingCard.integration && !onboardingCard.integration.busy
           onClicked: onboardingCard.integration.setShortcutsEnabled(true)
          }
          Button { fontFamily:root.island.family; foreground:root.island.foreground;
           objectName: "islandOnboardingKeepShortcuts"
           text: root.strings.t("onboarding.shortcuts.keep")
           focusable: true
           enabled: !!onboardingCard.integration && !onboardingCard.integration.busy
           onClicked: onboardingCard.integration.dismissShortcutPrompt()
          }
         }
        }

        Column {
         width: parent.width
         visible: !!onboardingCard.integration && onboardingCard.integration.showBarOnboarding
         spacing: Style.spacing.xs
         PanelText {
          theme: root.island
          width: parent.width
          font.bold: true
          text: root.strings.t("onboarding.bar.title")
         }
         PanelText {
          theme: root.island
          width: parent.width
          font.pixelSize: Style.font.bodySmall
          opacity: 0.85
          text: root.strings.t("onboarding.bar.body")
         }
         Row {
          spacing: Style.spacing.sm
          Button { fontFamily:root.island.family; foreground:root.island.foreground;
           objectName: "islandOnboardingCenterBar"
           text: root.strings.t("integration.barCenter.action")
           bordered: true
           focusable: true
           enabled: !!onboardingCard.integration && !onboardingCard.integration.busy
           onClicked: onboardingCard.integration.centerAndHideStockWidgets()
          }
          Button { fontFamily:root.island.family; foreground:root.island.foreground;
           objectName: "islandOnboardingKeepBar"
           text: root.strings.t("onboarding.bar.keep")
           focusable: true
           enabled: !!onboardingCard.integration && !onboardingCard.integration.busy
           onClicked: onboardingCard.integration.dismissBarPrompt()
          }
         }
        }
       }
      }
      GridLayout {
       id: homeGrid
       width: parent.width
       columns: 1
       rowSpacing: Style.spacing.lg
       readonly property string homeOrderJson: JSON.stringify(root.store.value("home_order",[]))
       readonly property var order: Model.contextualHomeOrder(Model.homeOrder(JSON.parse(homeOrderJson)), {
        meetingSoon: Model.showsOnHome(root.store, "upnext") && Model.meetingSoon(upNextCard.nextEvent, root.now.getTime()),
        focusing: Model.showsOnHome(root.store, "focus") && !!root.island.sharedService && root.island.sharedService.focusing === true
       })
       Column {
        Layout.row: homeGrid.order.indexOf("weather")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store,"weather") && !!root.island.weather
        spacing: Style.spacing.lg
        WeatherSummary {
         width: parent.width
         theme: root.island
         weather: root.island.weather
         store: root.store
         strings: root.strings
         now: root.now
        }
        Row {
         width:parent.width; spacing:Style.spacing.xs; visible:root.island.forecastDays.length>0
         Repeater {
          model:root.island.forecastDays
          delegate:Rectangle {
           required property var modelData
           width:(body.width-Style.spacing.xs*4)/5; height:Style.space(86); radius:Style.space(10)
           color:Util.alpha(root.island.foreground,0.05)
           Column {
            anchors.centerIn:parent; spacing:Style.spacing.xs
            PanelText { theme:root.island; anchors.horizontalCenter:parent.horizontalCenter; text:new Date(modelData.date+"T12:00:00").toLocaleDateString(Qt.locale(root.strings.language),"ddd") }
            PanelText { theme:root.island; anchors.horizontalCenter:parent.horizontalCenter; text:root.island.weatherIcon(modelData.code); font.pixelSize:Style.font.heading }
            PanelText { theme:root.island; anchors.horizontalCenter:parent.horizontalCenter; text:modelData.max+"° "+modelData.min+"°"; font.pixelSize:Style.font.caption }
            PanelText { theme:root.island; anchors.horizontalCenter:parent.horizontalCenter; visible:modelData.rain!==null; text:visible?root.strings.t("weather.rainChance").arg(modelData.rain):""; font.pixelSize:Style.font.caption; opacity:0.75 }
           }
          }
         }
        }
       }
       Column {
        Layout.row: homeGrid.order.indexOf("media")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store,"media") && (root.island.hasMedia || root.island.players.length > 1 || !!root.island.sharedService?.selectedPlayerName)
        spacing: Style.spacing.lg
        Dropdown { fontFamily:root.island.family;
         objectName:"islandPlayerPicker"
         width:parent.width
         readonly property string selectedName:root.island.sharedService?root.island.sharedService.selectedPlayerName:""
         visible:root.island.players.length>1||selectedName!==""
         label:root.strings.t("media.source")
         onSelectedNameChanged:value=selectedName
         options: {
          const players=root.island.players
          const names=players.map(player => player.identity||player.desktopEntry||root.strings.t("media.source"))
          return [{ value:"", label:root.strings.t("media.sourceAuto") }].concat(players.map((player,index) => {
           const name=names[index]
           const suffix=names.indexOf(name)!==names.lastIndexOf(name)?" · "+(player.trackTitle||String(index+1)):""
           return { value:player.dbusName, label:(name+suffix).slice(0,200) }
          }))
         }
         onChanged:function(name){if(root.island.sharedService)root.island.sharedService.selectPlayer(name)}
        }
        Item {
         width:parent.width; height:Style.space(70); visible:root.island.hasMedia
         Image {
          id:art; width:Style.space(60); height:width; source:visible?root.island.art:""; sourceSize.width:120; sourceSize.height:120; asynchronous:true; retainWhileLoading:true; fillMode:Image.PreserveAspectCrop
          layer.enabled:visible; layer.effect:MultiEffect { maskEnabled:true; maskSource:artMask; maskThresholdMin:0.5; maskSpreadAtMin:1 }
         }
         Item { id:artMask; anchors.fill:art; visible:false; layer.enabled:art.visible; Rectangle { anchors.fill:parent; radius:Style.space(13); color:"black" } }
         Column {
          x:art.width+Style.spacing.lg; width:parent.width-x; spacing:Style.spacing.xs
          PanelText { theme:root.island; width:parent.width; text:root.island.title; elide:Text.ElideRight; maximumLineCount:1; font.bold:true }
          PanelText { theme:root.island; width:parent.width; text:root.island.artist; elide:Text.ElideRight; maximumLineCount:1; opacity:0.7 }
          Row {
           spacing:Style.spacing.sm
           Button { foreground:root.island.foreground; text:"󰒮"; tooltipText:root.strings.t("media.previous"); Accessible.name:tooltipText; Accessible.role:Accessible.Button; Accessible.onPressAction:clicked(); onClicked:root.island.action("previous"); focusable:true }
           Button { foreground:root.island.foreground; text:root.island.player&&root.island.player.isPlaying?"󰏤":"󰐊"; tooltipText:root.strings.t(root.island.player&&root.island.player.isPlaying?"media.pause":"media.play"); Accessible.name:tooltipText; Accessible.role:Accessible.Button; Accessible.onPressAction:clicked(); onClicked:root.island.action("playPause"); focusable:true }
           Button { foreground:root.island.foreground; text:"󰒭"; tooltipText:root.strings.t("media.next"); Accessible.name:tooltipText; Accessible.role:Accessible.Button; Accessible.onPressAction:clicked(); onClicked:root.island.action("next"); focusable:true }
          }
         }
        }
        Row {
         width:parent.width; visible:root.island.hasMedia; spacing:Style.spacing.sm
         PanelText { theme:root.island; width:Style.space(40); anchors.verticalCenter:parent.verticalCenter; text:root.island.elapsedText }
         IslandSlider { theme:mediaTheme; accessibleName:root.strings.t("media.position");
          width:parent.width-Style.space(100); from:0; to:root.island.player?Math.max(1,root.island.player.length):1
          value:root.island.position; enabled:root.island.player&&root.island.player.canSeek
          onMoved:if(root.island.player)root.island.player.position=value
         }
         PanelText { theme:root.island; width:Style.space(44); anchors.verticalCenter:parent.verticalCenter; text:root.island.lengthText }
        }
        Row {
         width:parent.width; visible:root.island.hasMedia&&root.island.volumeAvailable; spacing:Style.spacing.md
         PanelText { theme:root.island; text:""; anchors.verticalCenter:parent.verticalCenter }
         IslandSlider { theme:root.island; accessibleName:root.strings.t("media.volume"); width:parent.width-Style.space(70); from:0; to:1; value:root.island.playbackVolume; onMoved:root.island.setVolume(value) }
         PanelText { theme:root.island; anchors.verticalCenter:parent.verticalCenter; text:Math.round(root.island.playbackVolume*100)+"%" }
        }
       }
       Rectangle {
        id: upNextCard
        objectName: "islandHomeUpNext"
        readonly property var agendaObj: root.island.sharedService ? root.island.sharedService.agenda : null
        readonly property var summary: Model.nextHomeEvent(agendaObj ? agendaObj.events : [], root.now.getTime())
        readonly property var nextEvent: summary.event
        readonly property string meetingUrl: nextEvent ? (Description.httpsUrl(nextEvent.meeting || "") || "") : ""
        readonly property string countdownLabel: {
         if (!nextEvent || nextEvent.allDay) return ""
         const cd = AgendaModel.countdown(nextEvent, root.now)
         if (cd.ongoing) return root.strings.t("agenda.ongoing")
         return cd.minutes <= 120 ? root.strings.t("agenda.inMinutes").arg(cd.minutes) : ""
        }
        Layout.row: homeGrid.order.indexOf("upnext")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store, "upnext") && !!agendaObj && agendaObj.enabled && agendaObj.connected
        implicitHeight: upNextRow.implicitHeight + 2 * Style.spacing.md
        radius: Style.cornerRadius
        // Promovido ao topo (reunião a até 30 min ou em andamento), vira o destaque do Início.
        readonly property bool promoted: Model.meetingSoon(upNextCard.nextEvent, root.now.getTime())
        color: promoted ? Util.alpha(root.island.accent, 0.14) : Util.alpha(root.island.foreground, 0.06)
        border.width: promoted ? 1 : 0
        border.color: Util.alpha(root.island.accent, 0.4)

        RowLayout {
         id: upNextRow
         anchors.centerIn: parent
         width: Math.max(0, parent.width - 2 * Style.spacing.lg)
         spacing: Style.spacing.sm

         QQC.AbstractButton {
          id: upNextOpen
          objectName: "islandHomeUpNextOpen"
          Layout.fillWidth: true
          implicitHeight: upNextMeta.implicitHeight
          hoverEnabled: true
          focusPolicy: Qt.StrongFocus
          Accessible.name: upNextCard.nextEvent ? upNextCard.nextEvent.title : root.strings.t("home.noMoreEvents")
          onClicked: {
           if (upNextCard.nextEvent) root.showReminder(upNextCard.nextEvent.id)
           else root.show("agenda")
          }
          background: Rectangle {
           radius: Style.space(6)
           color: upNextOpen.hovered ? Util.alpha(root.island.foreground, 0.05) : "transparent"
           border.width: upNextOpen.activeFocus ? 2 : 0
           border.color: root.island.accent
          }
          Column {
           id: upNextMeta
           width: parent.width
           spacing: Style.spacing.xxs
           Row {
            width: parent.width
            spacing: Style.spacing.xs
            Rectangle {
             visible: !!upNextCard.nextEvent
             anchors.verticalCenter: parent.verticalCenter
             width: Style.space(7); height: width; radius: width / 2
             color: upNextCard.nextEvent && upNextCard.nextEvent.sourceColor ? upNextCard.nextEvent.sourceColor : root.island.accent
            }
            PanelText {
             theme: root.island
             font.pixelSize: Style.font.caption
             opacity: 0.82
             text: {
              if (!upNextCard.nextEvent) return root.strings.t("home.upNext")
              const ev = upNextCard.nextEvent
              const differentDay = ev.start > root.now.getTime() && AgendaModel.dayKey(ev.start) !== AgendaModel.dayKey(root.now)
              const dayPrefix = differentDay ? new Date(ev.start).toLocaleDateString(Qt.locale(root.strings.language), "ddd d") + " · " : ""
              return dayPrefix + agendaView.when(ev) + (upNextCard.countdownLabel ? " · " + upNextCard.countdownLabel : "")
             }
            }
           }
           PanelText {
            theme: root.island
            width: parent.width
            font.bold: !!upNextCard.nextEvent
            font.pixelSize: upNextCard.promoted ? Style.font.title : Style.font.body
            maximumLineCount: 1
            elide: Text.ElideRight
            opacity: upNextCard.nextEvent ? 1 : 0.75
            text: upNextCard.nextEvent ? upNextCard.nextEvent.title : root.strings.t("home.noMoreEvents")
           }
          }
         }
         Button { fontFamily:root.island.family; foreground:root.island.foreground;
          objectName: "islandHomeUpNextJoin"
          visible: upNextCard.meetingUrl !== ""
          text: root.strings.t("agenda.join")
          bordered: true
          focusable: true
          onClicked: {
           const safeUrl = Description.httpsUrl(AgendaModel.accountLink(upNextCard.nextEvent, upNextCard.meetingUrl, false, upNextCard.agendaObj ? upNextCard.agendaObj.events : null))
           if (safeUrl) Qt.openUrlExternally(safeUrl)
          }
         }
         Button { foreground:root.island.foreground;
          objectName: "islandHomeUpNextCopy"
          visible: upNextCard.meetingUrl !== ""
          text: root.homeCopied ? "✓" : "󰆏"
          tooltipText: root.strings.t(!root.homeCopied ? "agenda.copyLink" : root.homeCopiedWithAccount ? "agenda.copiedWithAccount" : "agenda.copied")
          Accessible.name: tooltipText
          focusable: true
          onClicked: {
           const copied = Description.httpsUrl(AgendaModel.accountLink(upNextCard.nextEvent, upNextCard.meetingUrl, true, upNextCard.agendaObj ? upNextCard.agendaObj.events : null)) || upNextCard.meetingUrl
           Quickshell.clipboardText = copied
           root.homeCopiedWithAccount = AgendaModel.hasAccount(copied)
           root.homeCopied = true
           homeCopiedReset.restart()
          }
         }
        }
       }
       Rectangle {
        id: focusCard
        objectName: "islandHomeFocus"
        readonly property var services: root.island.sharedService
        Layout.row: homeGrid.order.indexOf("focus")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store, "focus") && !!services
        implicitHeight: focusColumn.implicitHeight + 2 * Style.spacing.md
        radius: Style.cornerRadius
        readonly property bool promoted: !!focusCard.services && focusCard.services.focusing === true
        color: promoted ? Util.alpha(root.island.accent, 0.14) : Util.alpha(root.island.foreground, 0.06)
        border.width: promoted ? 1 : 0
        border.color: Util.alpha(root.island.accent, 0.4)

        Column {
         id: focusColumn
         anchors.centerIn: parent
         width: Math.max(0, parent.width - 2 * Style.spacing.lg)
         spacing: Style.spacing.xs
         RowLayout {
          width: parent.width
          spacing: Style.spacing.sm
          PanelText {
           theme: root.island
           Layout.fillWidth: true
           font.bold: true
           elide: Text.ElideRight
           text: focusCard.services && focusCard.services.focusing
             ? root.strings.t("focus.active").arg(IslandModel.duration(focusCard.services.focusRemainingSec))
             : root.strings.t("focus.title")
          }
          Row {
           visible: !!focusCard.services && !focusCard.services.focusing
           spacing: Style.spacing.xs
           Repeater {
            model: [15, 25, 45]
            delegate: Button { fontFamily:root.island.family; foreground:root.island.foreground;
             required property int modelData
             objectName: "islandFocus" + modelData
             text: root.strings.t("dnd.minutes").arg(modelData)
             // Mesmo formato de escolha do Não perturbe e das doses de água.
             bordered: true
             focusable: true
             onClicked: focusCard.services.startFocus(modelData)
            }
           }
          }
          Row {
           visible: !!focusCard.services && focusCard.services.focusing
           spacing: Style.spacing.xs
           Button { fontFamily:root.island.family; foreground:root.island.foreground;
            objectName: "islandFocusExtend"
            text: root.strings.t("focus.extend")
            focusable: true
            onClicked: focusCard.services.addFocus(5)
           }
           Button { fontFamily:root.island.family; foreground:root.island.foreground;
            objectName: "islandFocusStop"
            text: root.strings.t("focus.stop")
            bordered: true
            focusable: true
            onClicked: focusCard.services.stopFocus()
           }
          }
         }
         PanelText {
          theme: root.island
          width: parent.width
          visible: !!focusCard.services && focusCard.services.focusMuteActive
          font.pixelSize: Style.font.bodySmall
          opacity: 0.78
          text: root.strings.t("focus.mutingHint")
         }
        }
       }
       Rectangle {
        id: quietStatus
        objectName: "islandHomeQuietStatus"
        readonly property var services: root.island.sharedService
        Layout.row: homeGrid.order.indexOf("quiet")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store,"quiet") && !!services
        implicitHeight: quietText.implicitHeight + 2 * Style.spacing.md
        radius: Style.cornerRadius
        color: Util.alpha(root.island.foreground, 0.06)

        Column {
         id: quietText
         anchors.centerIn: parent
         width: Math.max(0, parent.width - 2 * Style.spacing.lg)
         spacing: Style.spacing.sm
         RowLayout {
          width: parent.width
          spacing: Style.spacing.sm
          PanelText {
           theme: root.island
           Layout.fillWidth: true
           text: root.strings.t("notif_dnd")
           font.bold: true
          }
          PanelText {
           objectName: "islandHomeQuietDeadline"
           theme: root.island
           visible: text !== ""
           font.pixelSize: Style.font.bodySmall
           opacity: 0.82
           text: quietStatus.services?.dndEndTime
             ? root.strings.t("dnd.homeUntil").arg(quietStatus.services.dndEndTime)
             : ""
          }
         }
         RowLayout {
          id: quietButtons
          objectName: "islandHomeQuietButtons"
          width: parent.width
          spacing: Style.spacing.xs
          readonly property string selectedMode: quietStatus.services?.quietMode ?? "off"
          Repeater {
           model: quietStatus.services?.quietModeOptions ?? []
           delegate: Button {
            required property var modelData
            objectName: "islandHomeQuiet_" + modelData.value
            Layout.fillWidth: true
            text: modelData.label
            selected: quietButtons.selectedMode === modelData.value
            bordered: true
            focusable: true
            enabled: !!quietStatus.services && !root.store.unreadable
            foreground: root.island.foreground
            background: root.island.background
            accent: root.island.accent
            fontFamily: root.island.family
            fontSize: Style.font.bodySmall
            horizontalPadding: Style.spacing.sm
            Accessible.checkable: true
            Accessible.checked: selected
            onClicked: quietStatus.services.setQuietMode(modelData.value)
           }
          }
         }
         PanelText {
          objectName: "islandHomeQuietSystem"
          theme: root.island
          width: parent.width
          visible: !!quietStatus.services && quietStatus.services.quiet === true
          font.pixelSize: Style.font.bodySmall
          opacity: 0.82
          text: root.strings.t("dnd.system")
         }
        }
       }
       Column {
        id:calendar
        Layout.row: homeGrid.order.indexOf("calendar")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store,"calendar")
        spacing:Style.spacing.sm
        readonly property int firstDay:agendaView.firstDay
        // Só a semana corrente: o mês inteiro, com navegação, fica na Agenda.
        // Número estável durante o dia: o relógio de cada segundo não recria a semana.
        readonly property real dayStart:new Date(root.now.getFullYear(),root.now.getMonth(),root.now.getDate()).getTime()
        readonly property var days:Model.week(new Date(dayStart),firstDay)
        // Mês carregado na Agenda mais a janela de próximos, que cobre os 6 dias anteriores.
        readonly property var marks:agendaView.events.concat(agendaView.upcoming)
        Row {
         width:parent.width
         Repeater {
          model:calendar.days
          delegate:Column {
           id:weekDay
           required property var modelData
           width:calendar.width/7
           spacing:Style.spacing.xs
           PanelText { theme:root.island; width:parent.width; horizontalAlignment:Text.AlignHCenter; text:weekDay.modelData.toLocaleDateString(Qt.locale(root.strings.language),"ddd"); font.pixelSize:Style.font.caption; opacity:0.75 }
           CalendarDay {
            countLabel:function(n){return n===1?root.strings.t("agenda.oneEvent"):root.strings.t("agenda.manyEvents").arg(n)}
            objectName: "homeDay"+modelData
            width:parent.width; height:Style.space(30)
            modelData:weekDay.modelData.getDate()
            stamp:weekDay.modelData.getTime()
            isToday:weekDay.modelData.toDateString()===root.now.toDateString()
            chosen:false
            events:calendar.marks
            theme:root.island
            dateLabel:agendaView.dateLabel(stamp)
            onActivated: {
             agendaView.detailsId=""
             if(weekDay.modelData.getMonth()!==agendaView.month||weekDay.modelData.getFullYear()!==agendaView.year){
              agendaView.year=weekDay.modelData.getFullYear();agendaView.month=weekDay.modelData.getMonth()
              if(agendaView.agenda)agendaView.agenda.setMonth(agendaView.year,agendaView.month)
             }
             agendaView.selected=stamp
             agendaView.resetList()
             root.show("agenda")
            }
           }
          }
         }
        }
       }
       Column {
        Layout.row: homeGrid.order.indexOf("world")
        Layout.column: 0
        Layout.fillWidth: true
        visible: Model.showsOnHome(root.store,"world") && root.cities.length > 0
        spacing:Style.spacing.sm
        Repeater { model:root.cities; delegate:WorldClock { theme:root.island; required property var modelData; width:parent.width; city:modelData.name; zone:modelData.zone; language:root.strings.language; localLabel:root.strings.t("world.local"); active:visible&&root.opened&&root.displayedPage==="home"; clock24h:root.store.value("clock_24h",true)===true } }
       }
      }
     }
     Column {
      width:parent.width; visible:root.displayedPage==="world"; spacing:Style.spacing.md
      Rectangle {
       objectName: "islandWorldTimeTravel"
       visible: root.cities.length > 0
       width: parent.width
       implicitHeight: travelCol.implicitHeight + 2 * Style.spacing.md
       radius: Style.cornerRadius
       color: Util.alpha(root.island.foreground, 0.05)
       Column {
        id: travelCol
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 2 * Style.spacing.lg)
        spacing: Style.spacing.xs
        RowLayout {
         width: parent.width
         spacing: Style.spacing.sm
         PanelText {
          theme: root.island
          Layout.fillWidth: true
          font.bold: true
          text: root.strings.t("world.timeTravel") + " · " + Model.formatTimeShift(root.worldOffsetMin, root.strings.t("world.now"))
         }
         Button { fontFamily:root.island.family; foreground:root.island.foreground;
          objectName: "islandWorldResetNow"
          visible: root.worldOffsetMin !== 0
          text: root.strings.t("world.now")
          focusable: true
          onClicked: root.worldOffsetMin = 0
         }
        }
        Row {
         width: parent.width
         spacing: Style.spacing.sm
         PanelText { theme: root.island; width: Style.space(34); anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Style.font.caption; opacity: 0.7; text: "-12h" }
         IslandSlider {
          objectName: "islandWorldSlider"
          accessibleName: root.strings.t("world.timeTravel")
          theme: root.island
          width: Math.max(Style.space(80), parent.width - Style.space(84))
          from: 0; to: 48; stepSize: 1
          value: 24 + Math.round(root.worldOffsetMin / 30)
          onMoved: root.worldOffsetMin = Math.round(value - 24) * 30
         }
         PanelText { theme: root.island; width: Style.space(34); anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; font.pixelSize: Style.font.caption; opacity: 0.7; text: "+12h" }
        }
       }
      }
      Repeater { model:root.cities; delegate:WorldClock { theme:root.island; required property var modelData; required property int index; objectName:"worldTabClock"+index; width:parent.width; city:modelData.name; zone:modelData.zone; offsetMinutesShift:root.worldOffsetMin; language:root.strings.language; localLabel:root.strings.t("world.local"); active:root.opened&&root.displayedPage==="world"; clock24h:root.store.value("clock_24h",true)===true } }
      PanelText { theme:root.island; width:parent.width; visible:root.cities.length===0; text:root.strings.t("expanded.noCities"); opacity:0.75 }
      Button { fontFamily:root.island.family; foreground:root.island.foreground;
       objectName:"islandWorldAddCities"
       visible:root.cities.length===0
       text:root.strings.t("world.addCities")
       bordered:true
       focusable:true
       onClicked:root.settings("information")
      }
     }
     Column {
      width:parent.width; visible:root.displayedPage==="water"; spacing:Style.spacing.lg
      HydrationView { width:parent.width;theme:root.island;store:root.store;strings:root.strings;water:root.water;canSnooze:!!root.island.sharedService&&root.island.sharedService.waterAlert }
      PanelText { theme:root.island; width:parent.width; visible:!!root.water&&root.water.unreadable; text:root.strings.t("expanded.waterError").arg(root.water?root.water.displayPath:""); color:Commons.Color.urgent }
     }
    }
   }
  }
 }
}
