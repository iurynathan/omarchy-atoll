.pragma library
var DAY=86400000
function unescapeText(value){return String(value||"").replace(/\\[nN]/g,"\n").replace(/\\([,;\\])/g,"$1").slice(0,2000)}
function description(raw) {
 var text=String(raw||"").replace(/\\[nN]/g,"\n").replace(/\\([,;\\])/g,"$1")
 return {text:text.slice(0,20000),truncated:text.length>20000}
}
function eventLink(event){
 var link=unescapeText(value(event,"URL")).trim()
 return /^https:\/\/[^\s<>"\x00-\x1f]+$/i.test(link)?link:""
}
function meetingLink(event){
 var text=[value(event,"LOCATION"),value(event,"DESCRIPTION"),value(event,"URL"),value(event,"X-GOOGLE-CONFERENCE")].map(unescapeText).join(" ")
 var found=/https:\/\/(?:meet\.google\.com\/|(?:[a-z0-9-]+\.)?zoom\.us\/(?:j|my)\/|teams\.microsoft\.com\/l\/meetup-join\/)[^\s<>"\\]+/i.exec(text)
 return found?found[0].replace(/[.,;)]+$/,""):""
}
function stamp(value,params){
 var m=/^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})(Z)?)?$/.exec(value)
 if(!m)return null
 var year=Number(m[1]),month=Number(m[2])-1,day=Number(m[3]),h=Number(m[4]||0),minute=Number(m[5]||0),second=Number(m[6]||0)
 var wall=Date.UTC(year,month,day,h,minute,second),date=new Date(wall)
 if(year<1970||year>2200||date.getUTCMonth()!==month||date.getUTCDate()!==day||h>23||minute>59||second>59)return null
 var zone=m[7]?"UTC":params.TZID||""
 if(zone && zone!=="UTC" && (!/^[A-Za-z_+-]+(?:\/[A-Za-z0-9_+.-]+)+$/.test(zone)||zone.indexOf("..")>=0))return null
 return {wall:wall,zone:zone,allDay:!m[4]}
}
function civil(st){
 var d=new Date(st.wall)
 function pad(n){return("0"+n).slice(-2)}
 return d.getUTCFullYear()+"-"+pad(d.getUTCMonth()+1)+"-"+pad(d.getUTCDate())+" "+pad(d.getUTCHours())+":"+pad(d.getUTCMinutes())+":"+pad(d.getUTCSeconds())
}
function dateKey(st){return st.zone+"|"+civil(st)}
function epoch(st,resolved){
 if(st.zone==="UTC")return st.wall
 if(st.zone)return resolved[dateKey(st)]
 var d=new Date(st.wall)
 return new Date(d.getUTCFullYear(),d.getUTCMonth(),d.getUTCDate(),d.getUTCHours(),d.getUTCMinutes(),d.getUTCSeconds()).getTime()
}
function parse(raw){
 if(typeof raw!=="string"||raw.length>5242880||raw.indexOf("BEGIN:VCALENDAR")<0||raw.indexOf("END:VCALENDAR")<0)throw new Error("Invalid calendar")
 var lines=raw.replace(/\r?\n[ \t]/g,"").split(/\r?\n/),events=[],event=null,alarm=false
 if(lines.length>100000)throw new Error("Calendar too large")
 for(var i=0;i<lines.length;i++){
  var line=lines[i]
  if(line==="BEGIN:VEVENT"){event={};alarm=false;continue}
  if(line==="END:VEVENT"){if(event)events.push(event);event=null;if(events.length>2000)throw new Error("Too many events");continue}
  if(!event)continue
  if(line==="BEGIN:VALARM"){alarm=true;continue}if(line==="END:VALARM"){alarm=false;continue}if(alarm)continue
  var colon=line.indexOf(":");if(colon<0)continue
  var header=line.slice(0,colon).split(";"),key=header.shift().toUpperCase(),params={}
  for(var j=0;j<header.length;j++){var pair=header[j].split("=");if(pair.length===2)params[pair[0].toUpperCase()]=pair[1].replace(/^"|"$/g,"")}
  if(!event[key])event[key]=[]
  event[key].push({value:line.slice(colon+1),params:params})
 }
 return events
}
function first(event,key){return event[key]&&event[key][0]}
function value(event,key){var v=first(event,key);return v?v.value:""}
function eventStamp(event,key){var v=first(event,key);return v?stamp(v.value,v.params):null}
function ruleMatches(rule,base,wall){
 var d=new Date(wall),b=new Date(base),diff=Math.floor((wall-base)/DAY),interval=Number(rule.INTERVAL||1)
 if(!Number.isInteger(interval)||interval<1||interval>366)return false
 if(rule.BYMONTH&&rule.BYMONTH.split(",").map(Number).indexOf(d.getUTCMonth()+1)<0)return false
 if(rule.BYMONTHDAY){var max=new Date(Date.UTC(d.getUTCFullYear(),d.getUTCMonth()+1,0)).getUTCDate();if(!rule.BYMONTHDAY.split(",").map(Number).some(function(v){return v>0?d.getUTCDate()===v:d.getUTCDate()===max+v+1}))return false}
 var weekdays=["SU","MO","TU","WE","TH","FR","SA"]
 if(rule.BYDAY){
  var maxDay=new Date(Date.UTC(d.getUTCFullYear(),d.getUTCMonth()+1,0)).getUTCDate()
  if(!rule.BYDAY.split(",").some(function(value){
   var ordinal=/^([+-]?\d{1,2})?(SU|MO|TU|WE|TH|FR|SA)$/.exec(value)
   if(!ordinal||weekdays[d.getUTCDay()]!==ordinal[2])return false
   if(!ordinal[1])return true
   var n=Number(ordinal[1])
   var byYear=rule.FREQ==="YEARLY"&&!rule.BYMONTH
   var dayStart=Date.UTC(d.getUTCFullYear(),d.getUTCMonth(),d.getUTCDate())
   var fromStart=byYear?(dayStart-Date.UTC(d.getUTCFullYear(),0,1))/DAY:d.getUTCDate()-1
   var fromEnd=byYear?(Date.UTC(d.getUTCFullYear()+1,0,1)-dayStart)/DAY-1:maxDay-d.getUTCDate()
   return n>0?Math.floor(fromStart/7)+1===n:-Math.floor(fromEnd/7)-1===n
  }))return false
 }
 if(rule.FREQ==="DAILY")return diff%interval===0
 if(rule.FREQ==="WEEKLY"){
  var wk=weekdays.indexOf(rule.WKST||"MO"),offset=(b.getUTCDay()-wk+7)%7
  return Math.floor((diff+offset)/7)%interval===0 && (!!rule.BYDAY || d.getUTCDay()===b.getUTCDay())
 }
 if(rule.FREQ==="MONTHLY")return ((d.getUTCFullYear()-b.getUTCFullYear())*12+d.getUTCMonth()-b.getUTCMonth())%interval===0 && (!!rule.BYDAY||!!rule.BYMONTHDAY||d.getUTCDate()===b.getUTCDate())
 if(rule.FREQ==="YEARLY")return (d.getUTCFullYear()-b.getUTCFullYear())%interval===0 && (!!rule.BYMONTH||!!rule.BYDAY||!!rule.BYMONTHDAY||d.getUTCMonth()===b.getUTCMonth()) && (!!rule.BYDAY||!!rule.BYMONTHDAY||d.getUTCDate()===b.getUTCDate())
 return false
}
function candidates(events,start,end){
 var out=[],warnings=0,series=0,overrides={},issues=new Set()
 function warn(reason){warnings++;issues.add(reason)}
 var supportedRuleParts=["FREQ","INTERVAL","COUNT","UNTIL","BYDAY","BYMONTHDAY","BYMONTH","WKST"]
 var uncommonRuleParts=["BYSETPOS","BYWEEKNO","BYYEARDAY","BYHOUR","BYMINUTE","BYSECOND","RSCALE","SKIP"]
 for(var o=0;o<events.length;o++){var r=eventStamp(events[o],"RECURRENCE-ID");if(r)overrides[value(events[o],"UID")+"|"+r.wall]=true}
 for(var i=0;i<events.length;i++){
  var event=events[i],base=eventStamp(event,"DTSTART"),title=unescapeText(value(event,"SUMMARY")).trim()
  if(value(event,"STATUS")==="CANCELLED")continue
  if(!base){warn("start");continue}
  if(!title)continue
  var finish=eventStamp(event,"DTEND"),duration=finish?finish.wall-base.wall:base.allDay?DAY:0
  var durationText=value(event,"DURATION")
  var dur=/^P(?:(\d+)W|(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?)$/.exec(durationText)
  if(durationText){
   if(!dur||!dur.slice(1).some(Boolean)){warn("invalidDuration");continue}
   duration=(Number(dur[1]||0)*604800+Number(dur[2]||0)*86400+Number(dur[3]||0)*3600+Number(dur[4]||0)*60+Number(dur[5]||0))*1000
  }
  if(duration<0&&(!finish||finish.zone===base.zone)){warn("endBeforeStart");continue}
  if(!Number.isFinite(duration)||base.wall+duration>=Date.UTC(2201,0,1)){warn("durationLimit");continue}
  var endZone=finish&&!durationText?finish.zone:base.zone
  var starts=[base.wall],ruleText=value(event,"RRULE"),rule=Object.create(null),until=null,extraStarts={}
  if(ruleText){
   var bits=ruleText.toUpperCase().split(";")
   for(var t=0;t<bits.length;t++){var pair=bits[t].split("=");rule[pair[0]]=pair[1]}
   until=rule.UNTIL?stamp(rule.UNTIL,{TZID:base.zone}):null
   if(base.wall>end+2*DAY&&!event.RDATE)continue
   if(until&&until.wall+duration<start-2*DAY&&!event.RDATE)continue
   series++;if(series>64){warn("seriesLimit");continue}
   var unsupported=Object.keys(rule).filter(key => !supportedRuleParts.includes(key))
   if(unsupported.length){
    warn("rule:"+[...new Set(unsupported.map(key => uncommonRuleParts.includes(key)?key:"OTHER"))].sort().join(","))
    continue
   }
   if(!["DAILY","WEEKLY","MONTHLY","YEARLY"].includes(rule.FREQ)){
    var frequency=["HOURLY","MINUTELY","SECONDLY"].includes(rule.FREQ)?rule.FREQ:"FREQ"
    warn("frequency:"+frequency)
    continue
   }
   starts=[];var count=0,limit=rule.COUNT?Number(rule.COUNT):Infinity
   if(rule.UNTIL&&!until){warn("invalidRule");continue}
   if(rule.COUNT&&(!Number.isInteger(limit)||limit<1)){warn("invalidRule");continue}
   // Without COUNT, older occurrences only matter if they can overlap the window.
   var firstDay=rule.COUNT?0:Math.max(0,Math.ceil((start-duration-2*DAY-base.wall)/DAY))
   var lastDay=Math.floor((Math.min(end+2*DAY,Date.UTC(2201,0,1)-1)-base.wall)/DAY)
   for(var day=firstDay;day<=lastDay;day++){
    var wall=base.wall+day*DAY
    if(wall>end+2*DAY||until&&wall>until.wall+2*DAY)break
    if(!ruleMatches(rule,base.wall,wall))continue
    count++;if(count>limit)break
    if(wall+duration>=start-2*DAY)starts.push(wall)
   }
  }
  var extra=event.RDATE||[],excluded={}
  for(var x=0;x<(event.EXDATE||[]).length;x++){var ex=event.EXDATE[x];ex.value.split(",").forEach(function(v){var st=stamp(v,ex.params);if(st)excluded[st.wall]=true})}
  for(var e=0;e<extra.length;e++)extra[e].value.split(",").forEach(function(v){var st=stamp(v,extra[e].params);if(st){starts.push(st.wall);extraStarts[st.wall]=true}})
  var ownOverride=!!eventStamp(event,"RECURRENCE-ID"),uid=value(event,"UID")||"event-"+i,seen={}
  var detail=description(value(event,"DESCRIPTION"))
  for(var j=0;j<starts.length;j++){
   var when=starts[j]
   if(out.length>=4000){warn("occurrenceLimit");break}
   if(seen[when]||excluded[when]||!ownOverride&&overrides[uid+"|"+when]||when>end+2*DAY||when+duration<start-2*DAY)continue
   if(when+duration>=Date.UTC(2201,0,1)){warn("durationLimit");continue}
   seen[when]=true
   var firstStamp={wall:when,zone:base.zone,allDay:base.allDay},endStamp={wall:when+duration,zone:endZone,allDay:base.allDay}
   out.push({id:uid.slice(0,300)+"|"+when,uid:value(event,"UID").slice(0,300),title:title.slice(0,500),description:detail,location:unescapeText(value(event,"LOCATION")).slice(0,300),url:eventLink(event),meeting:meetingLink(event),start:firstStamp,end:endStamp,until:extraStarts[when]?null:until,allDay:base.allDay})
   
  }
 }
 out.sort(function(a,b){return a.start.wall-b.start.wall})
 if(out.length>600)warn("occurrenceLimit")
 return {events:out.slice(0,600),warnings:warnings,issues:[...issues]}
}
function unresolved(events,resolved){
 var out=[],seen={}
 events.forEach(function(event){[event.start,event.end,event.until].filter(function(st){return !!st}).forEach(function(st){var key=dateKey(st);if(st.zone&&st.zone!=="UTC"&&resolved[key]===undefined&&!seen[key]){seen[key]=true;out.push(st)}})})
 return out
}
function materialize(events,resolved,start,end){
 return events.map(function(event){var a=epoch(event.start,resolved),b=epoch(event.end,resolved);return {id:event.id,uid:event.uid,title:event.title,description:event.description,location:event.location,url:event.url||"",meeting:event.meeting||"",start:a,end:b,allDay:event.allDay,withinUntil:!event.until||a<=epoch(event.until,resolved)}}).filter(function(event){return event.withinUntil&&isFinite(event.start)&&isFinite(event.end)&&event.end>=event.start&&(event.end>start||event.start===event.end&&event.start>=start)&&event.start<end}).sort(function(a,b){return a.start-b.start})
}
