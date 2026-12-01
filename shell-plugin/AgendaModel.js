.pragma library
function dayKey(time){var d=new Date(time);return d.getFullYear()+"-"+(d.getMonth()+1)+"-"+d.getDate()}
function onDay(event,day){var d=new Date(day),start=new Date(d.getFullYear(),d.getMonth(),d.getDate()).getTime(),end=new Date(d.getFullYear(),d.getMonth(),d.getDate()+1).getTime();return event.start<end&&(event.end>start||event.start===event.end&&event.start>=start)}
function groups(events,selected,now){
 var out=[]
 events.filter(function(e){return selected?onDay(e,selected):e.end>=now.getTime()}).forEach(function(e){
  var date=selected||Math.max(e.start,new Date(now.getFullYear(),now.getMonth(),now.getDate()).getTime())
  var key=dayKey(date),last=out[out.length-1]
  if(!last||last.key!==key){last={key:key,date:date,events:[]};out.push(last)}
  last.events.push(e)
 })
 return out
}
function next(events,now,dismissed){return events.find(function(e){return !e.allDay&&e.end>now.getTime()&&!dismissed[e.id]})||null}
function countdown(event,now){var diff=event.start-now.getTime();return {ongoing:diff<=0,minutes:Math.max(1,Math.ceil(diff/60000))}}
function yearProgress(now){var year=now.getFullYear(),start=new Date(year,0,1).getTime(),end=new Date(year+1,0,1).getTime();return Math.max(0,Math.min(1,(now.getTime()-start)/(end-start)))}


// Only merge copies with the same provider UID, occurrence and event content.
function presentationKey(event){
 if(!event.uid)return event.id
 return JSON.stringify([event.reminderId,event.title,event.allDay,event.location,event.url,event.meeting,event.description])
}
function combine(events){
 var byKey=new Map(),result=[]
 for(var event of events){
  var key=presentationKey(event),existing=byKey.get(key)
  var origin={id:event.sourceId,name:event.sourceName,account:event.account,color:event.sourceColor}
  if(existing){
   if(!existing.origins.some(source => source.id===origin.id))existing.origins.push(origin)
  }else{
   var copy=Object.assign({},event,{origins:[origin]})
   byKey.set(key,copy)
   result.push(copy)
  }
 }
 return result
}

function dueEvent(events, now, leadMinutes, dismissed) {
 var time=now.getTime(), lead=leadMinutes*60000, ongoing=null
 for(var event of events){
  if(event.stale || event.reminders===false || dismissed[event.reminderId||event.id] || event.allDay)continue
  if(event.start-lead>time || Math.max(event.end,event.start+60000)<=time)continue
  if(event.start>time)return event
  if(!ongoing || event.start>ongoing.start)ongoing=event
 }
 return ongoing
}
