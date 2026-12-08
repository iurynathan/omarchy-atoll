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
  var origin={id:event.sourceId,name:event.sourceName,account:event.account,openAccount:event.openAccount===true,copyAccount:event.copyAccount===true,color:event.sourceColor}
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

// O Google abre o link na conta indicada por authuser=<e-mail>, seja qual for
// a ordem de login no navegador. Só vale para hosts do Google, quando a conta
// da fonte é um e-mail e a fonte pediu para abrir nela (openAccount; o campo
// Conta também serve só de rótulo). Ao copiar, só se a fonte também pedir
// (copyAccount), porque o link pode ir para outra pessoa.
var GOOGLE_HOST=/^(?:meet|calendar|docs|drive)\.google\.com$/i
var EMAIL=(function(){
 var local="[a-z0-9!#$%&'*+/=?^_`{|}~-]+",label="[a-z0-9](?:[a-z0-9-]*[a-z0-9])?"
 return new RegExp("^"+local+"(?:\\."+local+")*@"+label+"(?:\\."+label+")+$","i")
})()
var GOOGLE_LINK=/^(https:\/\/([^/?#:]+)(?::\d+)?[^?#]*)(?:\?([^#]*))?(#.*)?$/i
function accountEmail(value){
 var text=String(value||"").trim()
 return text.length<=80&&EMAIL.test(text)?text:""
}
function queryKey(param){
 var key=param.split("=")[0]
 try{return decodeURIComponent(key).toLowerCase()}catch(error){return key.toLowerCase()}
}
// Troca o authuser de um link do Google pelo e-mail dado; sem e-mail, só o
// remove. Outros hosts voltam intactos.
function withGoogleAccount(url,email){
 var parts=GOOGLE_LINK.exec(String(url||""))
 if(!parts||!GOOGLE_HOST.test(parts[2]))return url
 var params=(parts[3]||"").split("&").filter(param => param&&queryKey(param)!=="authuser")
 if(email)params.push("authuser="+encodeURIComponent(email).replace(/'/g,"%27"))
 var result=parts[1]+(params.length?"?"+params.join("&"):"")+(parts[4]||"")
 return result.length<=2048?result:url
}
// Conta da primeira origem que pediu para abrir no e-mail dela. Um evento de
// uma só fonte (destaque, pílula, Início) busca as origens equivalentes em
// `events`, como nos detalhes.
// Abrir: com essa origem, abre na conta dela; sem ela, o link fica como veio.
// Copiar: só leva a conta se a origem também pedir; senão sai sem authuser.
function opensInAccount(source){return source.openAccount===true&&!!accountEmail(source.account)}
function accountLink(event,url,copying,events){
 if(!url||!event)return url
 var origin=(event.origins||[event]).find(opensInAccount)
 if(!origin&&!event.origins&&event.uid&&events){
  var key=presentationKey(event)
  origin=events.find(item => item.uid===event.uid&&opensInAccount(item)&&presentationKey(item)===key)
 }
 var email=origin&&(!copying||origin.copyAccount===true)?accountEmail(origin.account):""
 return email||copying?withGoogleAccount(url,email):url
}
function hasAccount(url){
 var parts=GOOGLE_LINK.exec(String(url||""))
 return !!parts&&GOOGLE_HOST.test(parts[2])&&(parts[3]||"").split("&").some(param => queryKey(param)==="authuser")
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
