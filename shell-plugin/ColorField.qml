import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Button {
 id:root
 required property var store
 required property string configKey
 required property var strings
 property color fallback:"#ffffff"
 readonly property color savedColor:readColor(store.value(configKey,fallback))
 property real hue:0
 property real saturation:0
 property real brightness:1
 property real opacityValue:1
 readonly property color draft:Qt.hsva(hue,saturation,brightness,opacityValue)
 readonly property bool validHex:/^#[0-9a-fA-F]{6}$/.test(hexInput.text)
 text:hex(savedColor).toUpperCase()
 tooltipText:strings.t("color.choose")
 horizontalPadding:Style.space(28)
 focusable:true
 bordered:true
 Rectangle { x:Style.space(8);anchors.verticalCenter:parent.verticalCenter;width:Style.space(14);height:width;radius:Style.space(3);color:root.savedColor;border.color:Commons.Color.menu.text }
 function readColor(value){
  var m=/^rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([\d.]+))?\s*\)$/.exec(String(value))
  if(m)return Qt.rgba(Number(m[1])/255,Number(m[2])/255,Number(m[3])/255,m[4]===undefined?1:Number(m[4]))
  if(/^#[0-9a-fA-F]{6}$/.test(String(value))){var n=parseInt(String(value).slice(1),16);return Qt.rgba((n>>16&255)/255,(n>>8&255)/255,(n&255)/255,1)}
  return root.fallback
 }
 function hex(c){function part(n){return ("0"+Math.round(n*255).toString(16)).slice(-2)}return "#"+part(c.r)+part(c.g)+part(c.b)}
 function setDraft(c){hue=Math.max(0,c.hsvHue);saturation=c.hsvSaturation;brightness=c.hsvValue;opacityValue=c.a;syncHex()}
 function syncHex(){hexInput.text=hex(draft).toUpperCase()}
 onClicked:{setDraft(savedColor);picker.open()}
 QQC.Popup {
  id:picker
  width:Style.space(330)
  x:Math.min(0,root.width-width);y:root.height+Style.spacing.xs
  margins:Style.spacing.md;padding:Style.spacing.lg
  modal:true;focus:true
  closePolicy:QQC.Popup.CloseOnEscape|QQC.Popup.CloseOnPressOutside
  background:Rectangle { color:Commons.Color.menu.background;border.color:Commons.Color.menu.border;radius:Style.cornerRadius }
  contentItem:Column {
   spacing:Style.spacing.md
   Item {
    id:spectrum;width:parent.width;height:Style.space(150)
    Rectangle { anchors.fill:parent;gradient:Gradient { orientation:Gradient.Horizontal;GradientStop {position:0;color:"white"} GradientStop {position:1;color:Qt.hsva(root.hue,1,1,1)} } }
    Rectangle { anchors.fill:parent;gradient:Gradient { GradientStop {position:0;color:"transparent"} GradientStop {position:1;color:"black"} } }
    Rectangle { x:root.saturation*(parent.width-width);y:(1-root.brightness)*(parent.height-height);width:Style.space(12);height:width;radius:width/2;color:"transparent";border.color:"white";border.width:2
     Rectangle { anchors.fill:parent;anchors.margins:2;radius:width/2;color:"transparent";border.color:"#333333" }
    }
    MouseArea { anchors.fill:parent;onPressed:function(mouse){update(mouse)};onPositionChanged:function(mouse){if(pressed)update(mouse)}
     function update(mouse){root.saturation=Math.max(0,Math.min(1,mouse.x/width));root.brightness=1-Math.max(0,Math.min(1,mouse.y/height));root.syncHex()}
    }
    focus:true;activeFocusOnTab:true
    Keys.onPressed:function(event){var step=event.modifiers&Qt.ShiftModifier?0.1:0.01;if(event.key===Qt.Key_Left||event.key===Qt.Key_Right){root.saturation=Math.max(0,Math.min(1,root.saturation+(event.key===Qt.Key_Right?step:-step)));event.accepted=true}else if(event.key===Qt.Key_Up||event.key===Qt.Key_Down){root.brightness=Math.max(0,Math.min(1,root.brightness+(event.key===Qt.Key_Up?step:-step)));event.accepted=true}if(event.accepted)root.syncHex()}
    Accessible.role:Accessible.Slider;Accessible.name:root.strings.t("color.spectrum")
   }
   PanelText { text:root.strings.t("color.hue") }
   QQC.Slider {
    id:hueSlider;width:parent.width;height:Style.space(20);from:0;to:1;value:root.hue;stepSize:0.005;padding:0
    Accessible.name:root.strings.t("color.hue")
    onMoved:{root.hue=value;root.syncHex()}
    background:Rectangle { y:4;width:parent.width;height:12;radius:3;gradient:Gradient { orientation:Gradient.Horizontal
     GradientStop{position:0;color:"#ff0000"} GradientStop{position:0.167;color:"#ffff00"} GradientStop{position:0.333;color:"#00ff00"} GradientStop{position:0.5;color:"#00ffff"} GradientStop{position:0.667;color:"#0000ff"} GradientStop{position:0.833;color:"#ff00ff"} GradientStop{position:1;color:"#ff0000"}
    } }
    handle:Rectangle { x:hueSlider.visualPosition*(hueSlider.width-width);y:1;width:8;height:18;radius:3;color:Qt.hsva(root.hue,1,1,1);border.color:"white";border.width:2 }
   }
   Row { width:parent.width
    PanelText { width:parent.width-opacityLabel.implicitWidth;text:root.strings.t("color.opacity") }
    PanelText { id:opacityLabel;text:Math.round(root.opacityValue*100)+"%" }
   }
   QQC.Slider {
    id:alphaSlider;width:parent.width;height:Style.space(20);from:0;to:1;value:root.opacityValue;stepSize:0.01;padding:0
    Accessible.name:root.strings.t("color.opacity")
    onMoved:root.opacityValue=value
    background:Item { y:4;width:parent.width;height:12;clip:true
     Rectangle { anchors.fill:parent;color:"#d0d0d0" }
     Repeater { model:Math.ceil(alphaSlider.width/8)*2;Rectangle {required property int index;x:Math.floor(index/2)*8;y:(index%2)*6;width:8;height:6;color:(Math.floor(index/2)+index%2)%2?"#999999":"#dddddd"} }
     Rectangle { z:1;anchors.fill:parent;gradient:Gradient {orientation:Gradient.Horizontal;GradientStop{position:0;color:Qt.rgba(root.draft.r,root.draft.g,root.draft.b,0)} GradientStop{position:1;color:Qt.rgba(root.draft.r,root.draft.g,root.draft.b,1)} } }
    }
    handle:Rectangle { x:alphaSlider.visualPosition*(alphaSlider.width-width);y:1;width:8;height:18;radius:3;color:root.draft;border.color:Commons.Color.menu.text;border.width:2 }
   }
   Row { width:parent.width;spacing:Style.spacing.md
    Rectangle { width:Style.space(38);height:hexInput.height;radius:Style.space(4);color:root.draft;border.color:Commons.Color.menu.border }
    TextField { id:hexInput;objectName:"colorHex";width:parent.width-Style.space(38)-parent.spacing;maximumLength:7;placeholderText:"#RRGGBB";Accessible.name:root.strings.t("color.hex")
     onTextEdited:if(/^#[0-9a-fA-F]{6}$/.test(text)){var a=root.opacityValue;root.setDraft(root.readColor(text));root.opacityValue=a}
    }
   }
   PanelText { visible:!root.validHex;text:root.strings.t("color.invalid");color:Commons.Color.urgent }
   Row { spacing:Style.spacing.sm
    Button { objectName:"colorApply";text:root.strings.t("color.apply");bordered:true;focusable:true;enabled:root.validHex;onClicked:{root.store.set(root.configKey,"rgba("+Math.round(root.draft.r*255)+","+Math.round(root.draft.g*255)+","+Math.round(root.draft.b*255)+","+Number(root.opacityValue.toFixed(2))+")");picker.close()} }
    Button { objectName:"colorCancel";text:root.strings.t("color.cancel");focusable:true;onClicked:picker.close() }
   }
  }
 }
}
