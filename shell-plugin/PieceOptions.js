.pragma library
var ranges={font_size:[8,20],image_size:[12,22],eq_width:[16,48],text_width:[60,260]}
var choices={clock_mode:["24h","12h"],date_order:["dmy","mdy","ymd"],month_format:["MM","MMM","MMMM"],day_format:["d","dd"],year_format:["none","yy","yyyy"],weekday_format:["none","ddd","dddd"],date_separator:["/","-","."],weather_mode:["both","icon","temperature"],volume_mode:["both","icon","percent"],art_shape:["circle","rounded","square"],controls_mode:["all","play"],time_mode:["elapsed","elapsed_total","remaining","remaining_total"],eq_style:["bars","mirror","wave","dots"]}
var booleans=["bold","clock_seconds","volume_always"]
var keys=Object.keys(ranges).concat(Object.keys(choices),booleans,["font_family","color"])
function validColor(v){
 if(typeof v!=="string")return false
 if(/^#[0-9a-fA-F]{6}$/.test(v))return true
 var m=/^rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([\d.]+))?\s*\)$/.exec(v)
 return !!m&&[m[1],m[2],m[3]].every(function(n){return Number(n)<=255})&&(m[4]===undefined||isFinite(Number(m[4]))&&Number(m[4])>=0&&Number(m[4])<=1)
}
function valid(key,v){
 if(ranges[key])return typeof v==="number"&&Number.isInteger(v)&&v>=ranges[key][0]&&v<=ranges[key][1]
 if(choices[key])return choices[key].indexOf(v)>=0
 if(booleans.indexOf(key)>=0)return typeof v==="boolean"
 if(key==="color")return validColor(v)
 if(key==="font_family")return typeof v==="string"&&v.length>0&&v.length<=160&&!/[\x00-\x1f\x7f]/.test(v)
 return false
}
function get(item,key,fallback){return item&&valid(key,item[key])?item[key]:fallback}
function fontLimit(height,scale){return Math.max(8,Math.min(20,Math.floor(height-6*scale)))}
function imageLimit(height,scale){return Math.max(12,Math.min(22,Math.floor(height/scale-6)))}
function fontSize(item,fallback,height,scale){return Math.min(get(item,"font_size",Math.max(8,Math.min(20,fallback))),fontLimit(height,scale))}
function spacing(value){return typeof value==="number"&&Number.isInteger(value)&&value>=2&&value<=16?value:6}
function datePattern(item){
 var month=get(item,"month_format","MMM"),day=get(item,"day_format","d"),year=get(item,"year_format","none"),order=get(item,"date_order","mdy"),weekday=get(item,"weekday_format","ddd")
 var parts=order==="dmy"?[day,month,year]:order==="ymd"?[year,month,day]:[month,day,year]
 return (weekday==="none"?"":weekday+" ")+parts.filter(function(p){return p!=="none"}).join(month==="MM"?get(item,"date_separator","/"):" ")
}
function clockPattern(item,clock24){return (get(item,"clock_mode",clock24?"24h":"12h")==="24h"?"HH:mm":"h:mm")+(get(item,"clock_seconds",false)?":ss":"")+(get(item,"clock_mode",clock24?"24h":"12h")==="12h"?" AP":"")}

function color(value,fallback){
 if(!validColor(value))return fallback
 if(value.charAt(0)==="#")return value
 var m=/^rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([\d.]+))?\s*\)$/.exec(value)
 return Qt.rgba(Number(m[1])/255,Number(m[2])/255,Number(m[3])/255,m[4]===undefined?1:Number(m[4]))
}
