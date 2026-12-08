.pragma library
function integer(value, fallback, min, max) {
  return typeof value === "number" && Number.isInteger(value) && value>=min && value<=max ? value : fallback
}
function text(value, limit) {
  return String(value || "").slice(0,limit).replace(/<[^>]*>/g,"").replace(/&lt;/g,"<").replace(/&gt;/g,">").replace(/&amp;/g,"&").replace(/\s+/g," ").trim()
}
function notification(app, summary, body, ignore, showBody) {
  app=text(app,160)
  if(app.toLowerCase()==="atoll" || String(ignore||"").slice(0,500).split(",").some(function(v){return v.trim() && v.trim().toLowerCase()===app.toLowerCase()}))return null
  summary=text(summary,500);body=showBody?text(body,1500):""
  if(!summary&&!body)return null
  return {kind:"notification",title:summary||body,body:summary?body:"",app:app}
}
function levels(line) {
  if(typeof line!=="string"||line.length>200)return null
  var parts=line.trim().split(";").filter(function(v){return v!==""})
  if(parts.length!==5)return null
  var values=parts.map(Number)
  if(values.some(function(v){return !Number.isInteger(v)||v<0||v>100}))return null
  return values.map(function(v){return v/100})
}
// Um stream de captura visível conta como chamada mesmo com o microfone mudo;
// o mudo da fonte padrão vem à parte, sem desligar a chamada.
function capture(source, nodes, hidden) {
  var active=false
  for(var i=0;i<nodes.length&&!active;i++){
    var node=nodes[i]
    active=!!(node&&node.isStream&&node.isSink===false&&node.audio&&!hidden(String(node.name||"")))
  }
  return {active:active,muted:!!(source&&source.audio&&source.audio.muted)}
}
function nextWater(now, state, cfg, sessionStart) {
  if(cfg.water_enabled===false)return null
  var goal=integer(cfg.water_goal_ml,2000,250,8000)
  if(state.consumed>=goal)return null
  var start=integer(cfg.water_start_h,8,0,23),end=integer(cfg.water_end_h,22,1,24)
  var day=new Date(now.getFullYear(),now.getMonth(),now.getDate()).getTime()/1000
  var first=day+(start<end?start:0)*3600,last=day+(start<end?end:24)*3600
  if(now.getTime()/1000<first||now.getTime()/1000>=last)return null
  var base=Math.max(first,Number(state.anchor)||0,Number(state.last_drink)||0,sessionStart||0)
  var due=base+integer(cfg.water_interval_min,60,5,360)*60
  due=Math.max(due,Number(state.snooze_until)||0)
  return due<last?due:null
}
function icalUrl(value) {
  if(typeof value!=="string")return null
  var url=value.trim().replace(/^webcal:\/\//i,"https://")
  return url.length<=2048 && /^https:\/\/[^\s\x00-\x1f"\\]+$/i.test(url) ? url : null
}
