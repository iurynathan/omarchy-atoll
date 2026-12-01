import QtQuick
import QtQuick.Effects
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import "PieceOptions.js" as Options
import "IslandModel.js" as IslandModel

// Shared, presentation-only pill. Services and writes stay with the live owner.
Item {
  id:root
  required property var state
  required property var config
  // Catálogo de textos; só serve aos nomes lidos pelo leitor de tela.
  property var strings: null
  signal actionRequested(string name)
  signal timeRequested(var item)
  signal noticeRequested(string page)
  signal quickActionRequested()
  signal pieceSelected(int index)
  readonly property bool preview:state.preview===true
  readonly property var barHost:!preview&&state&&state.bar?state.bar:null
  readonly property var pieces:state.pieces
  readonly property bool vertical:state.vertical
  readonly property int barSize:state.barSize
  readonly property real fontSize:state.fontSize
  readonly property string family:state.family
  readonly property color foreground:config.value("text_color_override",false)===true
    ? cssColor(config.value("text_color",""),state.barForeground) : state.barForeground
  readonly property color background:state.background
  readonly property bool customBackground:config.value("bg_color_override",false)===true
  readonly property color accent:state.accent
  readonly property color coverAccent:state.coverAccent
  readonly property color mediaAccent:state.mediaAccent
  readonly property string art:state.art
  readonly property var player:state.player
  readonly property real playbackVolume:state.playbackVolume
  readonly property var equalizerLevels:state.equalizerLevels
  readonly property var noticeData:state.noticeData
  readonly property var retainedNotice:state.retainedNotice
  readonly property real pillOpacity:state.pillOpacity
  readonly property real maxPillWidth:state.maxPillWidth
  function cssColor(value,fallback){return Options.color(value,fallback)}
  function label(id,item){return state.label(id,item)}
  readonly property real pieceHeight:Math.max(8,barSize-Style.space(6))
  readonly property real pieceSpacing:Style.space(Options.spacing(config.value("bar_spacing",6)))
  readonly property bool actionHovered:quickActionButton.pointerHovered||noticeHit.pointerHovered||compactNoticeBtn.pointerHovered
  property int measureRevision:0
  readonly property var widthStats:{
    var revision=measureRevision,count=pieceRepeater.count,fixed=0,protectedText=0,elastic=0,elasticCount=0
    for(var i=0;i<count;i++){var item=pieceRepeater.itemAt(i);if(!item)continue;if(item.key==="title"||item.key==="artist"){elastic+=item.naturalWidth;elasticCount++}else if(item.flexible)protectedText+=item.naturalWidth;else fixed+=item.naturalWidth}
    return {fixed:fixed,protectedText:protectedText,elastic:elastic,elasticCount:elasticCount,count:count}
  }
  readonly property real textBudget:Math.max(0,maxPillWidth-Style.space(16)-widthStats.fixed-noticeSlot.width-pieceSpacing*Math.max(0,widthStats.count+(noticeSlot.width>0?1:0)-1))
  readonly property real textScale:Math.max(0.01,Math.min(1,(textBudget-Math.min(widthStats.elastic,Style.space(32)*widthStats.elasticCount))/Math.max(1,widthStats.protectedText)))
  readonly property real mediaTextScale:Math.max(0.01,Math.min(1,(textBudget-widthStats.protectedText*textScale)/Math.max(1,widthStats.elastic)))
  implicitWidth:vertical?barSize:Math.min(maxPillWidth,content.implicitWidth+Style.space(16))
  implicitHeight:vertical?Math.max(barSize,compact.implicitHeight+Style.space(6)):barSize

  // Três vozes para o aviso: calma (música, foco, notificação), atenção
  // (reunião a 5 min ou menos, lembrete de água) e agora (reunião em andamento).
  readonly property string noticeLevel: {
    const notice=root.retainedNotice
    if(!notice)return "calm"
    if(notice.level==="now"||notice.level==="attention")return notice.level
    return notice.kind==="water"?"attention":"calm"
  }
  // "Agora" é a cor de destaque opaca e "atenção" a mesma cor a 20%: reunião em
  // andamento é um estado normal, então o vermelho de erro fica de fora. Sobre o
  // destaque opaco, o texto escolhe entre a cor da barra e o fundo do tema o que
  // tiver mais contraste.
  readonly property color noticeTint:root.accent
  readonly property color noticeFill:noticeLevel==="now"?root.accent:Util.alpha(root.accent,0.2)
  readonly property color noticeText:noticeLevel==="now"?IslandModel.readableOn(root.accent,[root.foreground,Commons.Color.background]):root.foreground
  function openNotice(){
    if (!noticeData) return
    const kind=noticeData.kind
    noticeRequested(kind==="agenda"||kind==="meeting"?"agenda":kind==="water"?"water":"home")
  }

  Column {
    id:compact
    objectName:"islandCompactPill"
    anchors.centerIn:parent
    width:parent.width
    visible:root.vertical
    spacing:Style.spacing.xxs
    readonly property var clockPiece:root.pieces.find(item => item.id==="clock")
    readonly property bool mediaVisible:root.pieces.some(item => ["art","title","artist","controls","time","eq"].includes(item.id))

    Text {
      visible:!!compact.clockPiece
      width:parent.width
      text:compact.clockPiece?root.label("clock",compact.clockPiece).replace(/[:\s]+/g,"\n"):""
      textFormat:Text.PlainText
      horizontalAlignment:Text.AlignHCenter
      font.family:Options.get(compact.clockPiece,"font_family",root.family)
      font.pixelSize:Math.round(Math.min(root.barSize/2,Options.fontSize(compact.clockPiece,root.fontSize,root.barSize,Style.space(1))))
      font.bold:Options.get(compact.clockPiece,"bold",false)
      color:root.cssColor(Options.get(compact.clockPiece,"color",""),root.foreground)
    }
    Text {
      visible:!root.noticeData&&(compact.mediaVisible||!compact.clockPiece)
      width:parent.width
      text:compact.mediaVisible?"\uf001":"\uf133"
      textFormat:Text.PlainText
      horizontalAlignment:Text.AlignHCenter
      font.family:Style.font.family
      font.pixelSize:Style.font.icon
      color:root.foreground
    }
    PillActionTarget {
      id:compactNoticeBtn
      objectName:"islandCompactNotice"
      bar:root.barHost
      preview:root.preview
      visible:!!root.noticeData
      enabled:visible&&!root.preview
      width:parent.width
      height:Style.bar.iconSlot
      focusPolicy:Qt.TabFocus
      Accessible.name:root.noticeData?root.noticeData.title:""
      // Compacto (barra lateral): "agora" ganha o mesmo fundo sólido da pílula
      // horizontal, para não ficar igual a "atenção", que só tinge o ícone.
      background:Rectangle {color:root.noticeLevel==="now"?root.noticeFill:"transparent";border.width:parent.activeFocus?1:0;border.color:root.foreground;radius:Style.space(4)}
      contentItem:Text {
        text: {
          const kind=root.noticeData?root.noticeData.kind:""
          return kind==="meeting"||kind==="agenda"?"\uf133":kind==="water"?"\uf043"
            : kind==="presentation"?"\uf070":kind==="track"?"\uf001"
            : kind==="focus"||kind==="focusDone"?"\uf017":"\uf0f3"
        }
        textFormat:Text.PlainText
        horizontalAlignment:Text.AlignHCenter
        verticalAlignment:Text.AlignVCenter
        font.family:Style.font.family
        font.pixelSize:Style.font.icon
        color:root.noticeLevel==="now"?root.noticeText:root.noticeLevel==="attention"?root.noticeTint:root.foreground
      }
      onClicked:root.openNotice()
    }
  }

  Rectangle {
    objectName:"islandPillBackground"
    visible:root.customBackground
    z:-1
    anchors.fill:parent;anchors.margins:Style.space(1)
    opacity:root.pillOpacity;color:root.background;radius:height/2
    border.width:config.value("border",true)===true?1:0
    border.color:Util.alpha(root.foreground,0.15)
  }
  Row {
    id: content
    visible:!root.vertical
    opacity:root.pillOpacity
    anchors.centerIn: parent
    width:Math.max(0,root.width-Style.space(16))
    height:root.pieceHeight
    clip:true
    spacing: root.pieceSpacing
    Repeater {
      id:pieceRepeater
      onItemAdded:function(index,item){root.measureRevision++}
      onItemRemoved:function(index,item){root.measureRevision++}
      model: root.vertical ? [] : root.pieces
      delegate: Item {
        id: piece
        required property var modelData
        readonly property string key: modelData.id
        readonly property string family:Options.get(modelData,"font_family",root.family)
        readonly property real requestedSize:Options.fontSize(modelData,root.fontSize,root.barSize,Style.space(1))
        FontMetrics { id:fontMetrics;font.family:piece.family;font.pixelSize:piece.requestedSize;font.bold:Options.get(piece.modelData,"bold",false) }
        readonly property real textSize:Math.max(1,Math.floor(requestedSize*Math.min(1,root.pieceHeight/Math.max(1,fontMetrics.height))))
        readonly property color ink:root.cssColor(Options.get(modelData,"color",""),root.foreground)
        readonly property real imageSize:Style.space(Math.min(Options.get(modelData,"image_size",key==="eq"?20:18),Options.imageLimit(root.barSize,Style.space(1))))
        readonly property string shape:Options.get(modelData,"art_shape","circle")
        readonly property real artRadius:shape==="square"?0:shape==="rounded"?imageSize/4:imageSize/2
        readonly property bool flexible:["art","eq","controls","volume"].indexOf(key)<0
        readonly property real naturalWidth:key==="art"?imageSize:key==="eq"?Style.space(Options.get(modelData,"eq_width",22)):key==="controls"?controls.implicitWidth:key==="volume"?volumeReadout.implicitWidth+Style.space(6):Math.min(pieceMetrics.advanceWidth,Style.space(Options.get(modelData,"text_width",key==="title"?180:key==="artist"?120:250)))
        width:flexible?naturalWidth*((key==="title"||key==="artist")?root.mediaTextScale:root.textScale):naturalWidth
        height:root.pieceHeight
        anchors.verticalCenter: parent.verticalCenter
        Rectangle { anchors.fill:cover;visible:piece.key==="art";radius:piece.artRadius;color:root.accent
          Text { anchors.centerIn:parent;text:"♪";textFormat:Text.PlainText;color:root.background;font.pixelSize:Math.min(root.fontSize,piece.imageSize*0.7) }
        }
        Image {
          id: cover
          anchors.centerIn: parent
          width: piece.imageSize; height: width
          visible: piece.key === "art"
          source: visible ? root.art : ""
          sourceSize.width: 36; sourceSize.height: 36
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          retainWhileLoading: true
          layer.enabled: visible
          layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: coverMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
          }
        }
        Item {
          id: coverMask
          anchors.fill: cover
          visible: false
          layer.enabled: cover.visible
          Rectangle { anchors.fill: parent; radius: piece.artRadius; color: "black" }
        }
        Rectangle { anchors.fill:cover;visible:piece.key==="art"&&Options.validColor(piece.modelData.color);radius:piece.artRadius;color:"transparent";border.width:1;border.color:piece.ink }
        TextMetrics { id:pieceMetrics;font:label.font;text:label.text }
        Row {
          id:volumeReadout
          visible:piece.key==="volume";anchors.centerIn:parent;spacing:Style.spacing.sm
          Text { visible:Options.get(piece.modelData,"volume_mode","both")!=="percent";width:Math.max(Style.space(18),piece.requestedSize*1.6);height:piece.height;verticalAlignment:Text.AlignVCenter;text:root.playbackVolume>0?"\uf028":"\uf026";textFormat:Text.PlainText;font.family:Style.font.family;font.pixelSize:piece.textSize;color:piece.ink;horizontalAlignment:Text.AlignHCenter }
          Text { visible:Options.get(piece.modelData,"volume_mode","both")!=="icon";height:piece.height;verticalAlignment:Text.AlignVCenter;text:Math.round(root.playbackVolume*100)+"%";textFormat:Text.PlainText;font.family:piece.family;font.pixelSize:piece.textSize;font.bold:Options.get(piece.modelData,"bold",false);color:piece.ink }
        }
        Text {
          id: label; anchors.centerIn: parent; width: parent.width
          visible: piece.key !== "art" && piece.key !== "eq" && piece.key !== "controls" && piece.key !== "volume"
          textFormat: Text.PlainText; text: root.label(piece.key, piece.modelData); elide: Text.ElideRight
          font.family: piece.family; font.pixelSize: piece.textSize; font.bold:Options.get(piece.modelData,"bold",false); color: piece.ink
        }
        EqPreview { anchors.centerIn:parent;width:parent.width;height:piece.imageSize; visible: piece.key === "eq"; style: Options.get(piece.modelData,"eq_style",String(config.value("eq_style", "bars"))); levels:config.value("eq_reactive",true)===true?(root.equalizerLevels):null; tint: Options.validColor(piece.modelData.color)?root.cssColor(piece.modelData.color,root.accent):config.value("eq_color_mode", "theme") === "custom" ? root.cssColor(config.value("eq_color", ""), root.accent) : config.value("eq_color_mode", "theme") === "text" ? root.foreground : config.value("eq_color_mode","theme")==="art" ? root.coverAccent : root.mediaAccent; active: visible && !!root.player && root.player.isPlaying && !Style.reduceMotion }
        Row {
          id: controls; visible: piece.key === "controls"; anchors.centerIn: parent; spacing: Style.spacing.sm
          Repeater {
            model: Options.get(piece.modelData,"controls_mode","all")==="play"?[{action:"playPause",icon:root.player&&root.player.isPlaying?"󰏤":"󰐊"}]:[{action:"previous",icon:"󰒮"},{action:"playPause",icon:root.player && root.player.isPlaying ? "󰏤" : "󰐊"},{action:"next",icon:"󰒭"}]
            delegate: PillActionTarget {
              id: controlBtn
              required property var modelData
              objectName: "islandControl_" + modelData.action
              bar: root.barHost
              preview: root.preview
              enabled: piece.key === "controls" && !root.preview
              width: piece.requestedSize * 1.6
              height: piece.height
              focusPolicy: Qt.TabFocus
              Accessible.name: root.strings ? root.strings.t(modelData.action === "playPause" ? (root.player && root.player.isPlaying ? "media.pause" : "media.play") : "media." + modelData.action) : modelData.action
              background: Rectangle {
                radius: Style.space(4)
                color: controlBtn.visuallyDown || controlBtn.pointerHovered ? Util.alpha(root.foreground, 0.14) : "transparent"
                border.width: controlBtn.activeFocus ? 1 : 0
                border.color: root.foreground
              }
              contentItem: Text {
                textFormat: Text.PlainText; text: controlBtn.modelData.icon; color: piece.ink
                verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                scale: controlBtn.visuallyDown ? 0.9 : 1
                font.family: Style.font.family; font.pixelSize: piece.textSize
              }
              onClicked: root.actionRequested(modelData.action)
            }
          }
        }
        PillActionTarget {
          objectName: "islandTimeButton"
          bar: root.barHost
          preview: root.preview
          anchors.fill: parent
          visible: !root.preview && piece.key === "time"
          enabled: visible
          focusPolicy: Qt.TabFocus
          Accessible.name: label.text
          background: Item {}
          onClicked: root.timeRequested(piece.modelData)
        }
        MouseArea {
          anchors.fill:parent;z:20;enabled:root.preview
          onClicked:root.pieceSelected(piece.modelData.previewIndex)
        }
      }
    }
    Item {
      id:noticeSlot
      property real reveal:root.noticeData?1:0
      readonly property string actionText:!root.preview&&root.noticeData&&root.noticeData.actionLabel?String(root.noticeData.actionLabel):""
      readonly property real actionWidth:actionText!==""?Math.ceil(quickActionMetrics.advanceWidth)+Style.space(14):0
      readonly property real actionReserve:actionWidth>0?actionWidth+Style.space(6):0
      Behavior on reveal { NumberAnimation { duration:Style.duration(root.noticeData?140:80);easing.type:Easing.OutCubic } }
      width:root.noticeData||reveal>0?Math.min(Math.ceil(noticeMetrics.advanceWidth)+Style.space(20)+actionReserve,Style.space(380)):0
      height:root.pieceHeight;anchors.verticalCenter:parent.verticalCenter;clip:true;opacity:reveal
      Rectangle { width:1;height:Style.space(12);anchors.verticalCenter:parent.verticalCenter;color:Util.alpha(root.foreground,0.25) }
      Rectangle {
        objectName:"islandNoticeLevel"
        x:Style.space(3);width:Math.max(0,parent.width-x-(noticeSlot.actionText!==""?0:Style.space(5)));height:Math.min(parent.height,Style.space(22))
        anchors.verticalCenter:parent.verticalCenter;radius:height/2
        opacity:root.noticeLevel!=="calm"?1:0
        color:root.noticeFill
        Behavior on opacity { NumberAnimation { duration:Style.duration(160);easing.type:Easing.OutCubic } }
      }
      TextMetrics { id:noticeMetrics;font:noticeLabel.font;text:noticeLabel.text }
      TextMetrics { id:quickActionMetrics;font:quickActionLabel.font;text:noticeSlot.actionText }
      Text {
        id:noticeLabel
        x:Style.space(9);width:Math.max(0,parent.width-x-noticeSlot.actionReserve);anchors.verticalCenter:parent.verticalCenter
        textFormat:Text.PlainText;elide:Text.ElideRight;color:root.noticeText;font.family:root.family;font.pixelSize:root.fontSize
        font.bold:root.noticeLevel!=="calm"
        text:root.retainedNotice?root.retainedNotice.title+(root.retainedNotice.body?" · "+root.retainedNotice.body:""):""
      }
      PillActionTarget {
        id:noticeHit
        objectName:"islandNoticeButton"
        bar:root.barHost
        preview:root.preview
        x:0;y:0;width:Math.max(0,parent.width-noticeSlot.actionReserve);height:parent.height
        visible:!!root.noticeData&&!root.preview
        enabled:visible
        focusPolicy:Qt.TabFocus
        Accessible.name:noticeLabel.text
        background:Rectangle {color:"transparent";border.width:parent.activeFocus?1:0;border.color:root.foreground;radius:Style.space(4)}
        onClicked:root.openNotice()
      }
      PillActionTarget {
        id:quickActionButton
        objectName:"islandNoticeQuickAction"
        bar:root.barHost
        preview:root.preview
        visible:noticeSlot.actionText!==""
        enabled:visible&&!root.preview
        anchors.right:parent.right
        anchors.verticalCenter:parent.verticalCenter
        width:noticeSlot.actionWidth
        height:parent.height
        focusPolicy:Qt.TabFocus
        Accessible.name:noticeSlot.actionText
        background:Item {
          Rectangle {
            anchors.centerIn:parent
            width:parent.width
            height:Math.max(Style.space(18),Math.min(parent.height,Style.space(20)))
            radius:height/2
            scale:quickActionButton.visuallyDown?0.94:1
            // Sobre o fundo de "agora", o botão usa o texto da barra para não sumir no vermelho.
            color:Util.alpha(root.noticeLevel==="now"?root.noticeText:root.accent,quickActionButton.visuallyDown?0.4:quickActionButton.pointerHovered||quickActionButton.activeFocus?0.3:root.noticeLevel==="now"?0.22:0.18)
            border.width:quickActionButton.activeFocus?1:0
            border.color:root.foreground
          }
        }
        contentItem:Text {
          id:quickActionLabel
          textFormat:Text.PlainText
          horizontalAlignment:Text.AlignHCenter
          verticalAlignment:Text.AlignVCenter
          text:noticeSlot.actionText
          color:root.noticeText
          font.family:root.family
          font.pixelSize:Math.max(9,root.fontSize-1)
          font.bold:true
        }
        onClicked:root.quickActionRequested()
      }
    }
  }
}
