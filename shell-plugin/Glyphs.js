.pragma library

// Ícones Nerd Font (a fonte do Omarchy) para cada peça da barra.
var byItem = {
  art: "\uf03e", title: "\uf001", artist: "\uf007",
  controls: "\uf04b",
  time: "\uf017", clock: "\uf43a", date: "\uf073",
  weather: "\ue30d", eq: "\uf1de", volume: "\uf028"
}

function forItem(id) {
  return byItem[String(id)] || ""
}
