import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ExpandedModel.js" as Model

Column {
 id:root
 required property var theme
 required property var store
 required property var strings
 required property var water
 // Adiar só faz sentido com um lembrete de água ativo.
 property bool canSnooze:false
 spacing:Style.spacing.lg
 readonly property bool classic:store.value("water_style","ring")==="classic"
 readonly property int goal:Math.max(250,Number(store.value("water_goal_ml",2000)))
 readonly property int cup:Math.max(50,Math.min(1500,Number(store.value("water_cup_ml",250))))
 readonly property real fraction:Math.min(1,(water?water.consumed:0)/goal)
 readonly property color waterColor:theme.accent
 Item {
  width:parent.width;height:root.classic?Math.max(Style.space(116),classicColumn.implicitHeight):Style.space(150)
  Item {
   id:ringBox
   x:root.classic?0:(parent.width-width)/2
   width:Style.space(root.classic?112:140);height:width
   anchors.verticalCenter:parent.verticalCenter
   Canvas {
    anchors.fill:parent
    property real fraction:root.fraction
    property color tint:root.waterColor
    property color foreground:root.theme.foreground
    onFractionChanged:requestPaint()
    onTintChanged:requestPaint()
    onForegroundChanged:requestPaint()
    onWidthChanged:requestPaint()
    onVisibleChanged:requestPaint()
    onPaint:{var c=getContext("2d");c.reset();c.lineWidth=8;c.strokeStyle=Util.alpha(foreground,0.12);c.beginPath();c.arc(width/2,height/2,width/2-6,0,Math.PI*2);c.stroke();if(fraction>0){c.strokeStyle=tint;c.lineCap="round";c.beginPath();c.arc(width/2,height/2,width/2-6,-Math.PI/2,-Math.PI/2+Math.PI*2*fraction);c.stroke()}}
   }
   Column {
    anchors.centerIn:parent;spacing:Style.spacing.xs
    PanelText { theme:root.theme;anchors.horizontalCenter:parent.horizontalCenter;text:root.water?root.water.consumed:0;font.pixelSize:Style.space(root.classic?24:30) }
    PanelText { theme:root.theme;anchors.horizontalCenter:parent.horizontalCenter;text:root.strings.t("expanded.goal").arg(root.goal);opacity:0.75;font.pixelSize:Style.font.bodySmall }
   }
  }
  Column {
   id:classicColumn
   visible:root.classic
   x:ringBox.width+Style.spacing.xxl;width:Math.max(0,parent.width-x)
   anchors.verticalCenter:parent.verticalCenter;spacing:Style.spacing.md
   Canvas {
    property int total:Math.max(1,Math.min(16,Math.round(root.goal/root.cup)))
    property int filled:Math.min(total,Math.round(root.fraction*total))
    width:Style.space(Math.min(total,8)*17-6);height:Style.space(Math.ceil(total/8)*21-6)
    property color foreground:root.theme.foreground
    property color tint:root.waterColor
    onTintChanged:requestPaint()
    onTotalChanged:requestPaint()
    onFilledChanged:requestPaint()
    onForegroundChanged:requestPaint()
    onVisibleChanged:requestPaint()
    onPaint:{
     var c=getContext("2d");c.reset();var scale=Style.space(1)
     c.scale(scale,scale)
     for(var i=0;i<total;i++){
      var x=i%8*17+0.5,y=Math.floor(i/8)*21+0.5,w=10,h=14,r=w/2,cx=x+r,cy=y+h-r
      c.beginPath();c.moveTo(cx,y);c.bezierCurveTo(cx+r*0.2,y+h*0.25,cx+r,cy-r*0.55,cx+r,cy);c.arc(cx,cy,r,0,Math.PI);c.bezierCurveTo(cx-r,cy-r*0.55,cx-r*0.2,y+h*0.25,cx,y);c.closePath()
      if(i<filled){c.fillStyle=tint;c.fill()}else{c.strokeStyle=Util.alpha(foreground,0.25);c.lineWidth=1.2;c.stroke()}
     }
    }
   }
   Loader { width:parent.width;active:root.classic;sourceComponent:actions }
  }
 }
 Loader { width:parent.width;visible:!root.classic;active:!root.classic;sourceComponent:actions }
 Component {
  id:actions
  Flow {
   width:parent?parent.width:implicitWidth
   spacing:Style.spacing.sm
   Button { fontFamily:root.theme.family; foreground:root.theme.foreground; objectName:"waterAddPrimary";text:"+"+root.cup+" ml";bordered:true;focusable:true;enabled:root.water&&root.water.loaded&&!root.water.unreadable;onClicked:root.water.change(root.cup) }
   Repeater {
    model:Model.waterQuickAmounts(root.cup)
    delegate:Button { fontFamily:root.theme.family; foreground:root.theme.foreground;
     required property int modelData
     objectName:"waterAdd"+modelData
     text:"+"+modelData+" ml"
     bordered:true
     focusable:true
     enabled:root.water&&root.water.loaded&&!root.water.unreadable
     onClicked:root.water.change(modelData)
    }
   }
   Button { fontFamily:root.theme.family; foreground:root.theme.foreground;
    objectName:"waterUndo"
    // Mostra quanto vai sair: a última dose, ou um copo em arquivos sem histórico.
    readonly property int amount:root.water&&root.water.loaded?Model.lastDose(root.water.state,root.cup,new Date()):0
    text:amount>0?root.strings.t("water.undoLast").arg(amount):root.strings.t("water.undo")
    focusable:true
    enabled:root.water&&root.water.loaded&&!root.water.unreadable&&amount>0
    onClicked:root.water.undo(root.cup)
   }
   // Adiar e zerar ficam no mesmo grupo das doses, em vez de soltos abaixo.
   Button { fontFamily:root.theme.family; foreground:root.theme.foreground;
    objectName:"waterSnooze"
    visible:root.canSnooze&&!!root.water
    text:root.strings.t("service.snooze")
    focusable:true
    onClicked:root.water.snooze(Math.max(1,Math.min(120,Number(root.store.value("water_snooze_min",10)))))
   }
   Button { fontFamily:root.theme.family; foreground:root.theme.foreground;
    id:resetToday
    objectName:"waterReset"
    property bool armed:false
    text:root.strings.t(armed?"water.resetConfirm":"water.reset")
    selected:armed
    accent:armed?Commons.Color.urgent:root.theme.accent
    Accessible.role:Accessible.Button
    Accessible.name:text
    Accessible.onPressAction:clicked()
    focusable:true
    enabled:!!root.water&&root.water.loaded&&!root.water.unreadable
    onClicked:{if(!armed){armed=true;resetDisarm.restart()}else{root.water.resetToday();armed=false}}
    Timer { id:resetDisarm;interval:4000;onTriggered:resetToday.armed=false }
   }
  }
 }
}
