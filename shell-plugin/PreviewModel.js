.pragma library
// Temporary presentation objects; never write them back to bar_layout.
function layout(items,selectedIndex){
 if(!Array.isArray(items)||items.length>64)return []
 return items.map(function(item,index){
  var copy={};Object.keys(item).forEach(function(key){if(key!=="__proto__")copy[key]=item[key]})
  copy.previewIndex=index
  if(index===selectedIndex&&copy.enabled!==true){copy.previewHidden=true;copy.enabled=true}
  return copy
 })
}
