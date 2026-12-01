import QtQuick
import qs.Commons
import qs.Commons as Commons

// Miniatura de um estilo de equalizador, animada só quando é o escolhido.
Canvas {
  id: root

  property string style: "bars"
  property bool active: false
  property real t: 0
  property var levels: null
  onLevelsChanged:requestPaint()
  onTintChanged:requestPaint()
  property color tint: root.active ? Commons.Color.accent : Commons.Color.menu.text

  NumberAnimation on t {
    running: root.levels === null && root.active && root.style !== "off"
    from: 0; to: Math.PI * 2
    duration: Style.duration(1600) > 0 ? 1600 : 0
    loops: Animation.Infinite
  }
  onTChanged: requestPaint()
  onActiveChanged: requestPaint()
  Component.onCompleted: requestPaint()

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    var c = root.tint
    ctx.fillStyle = c
    ctx.strokeStyle = c
    var w = width, h = height, mid = h / 2
    function lvl(i) { return root.levels ? Math.max(0,Math.min(1,Number(root.levels[i])||0)) : 0.3 + 0.7 * Math.abs(Math.sin(root.t * 2 + i * 1.3)) }
    if (root.style === "off") {
      ctx.globalAlpha = 0.5
      ctx.lineWidth = 2
      ctx.beginPath(); ctx.moveTo(w * 0.3, mid); ctx.lineTo(w * 0.7, mid); ctx.stroke()
      return
    }
    ctx.globalAlpha = root.active ? 1 : 0.55
    var n = 5, gap = Math.min(4, w * 0.06), bw = Math.max(1, Math.min(10, (w * 0.8 - gap * (n - 1)) / n))
    var x0 = (w - (bw * n + gap * (n - 1))) / 2
    if (root.style === "bars") {
      for (var i = 0; i < n; i++) { var bh = Math.max(2, h * 0.85 * lvl(i)); ctx.fillRect(x0 + i * (bw + gap), h - bh, bw, bh) }
    } else if (root.style === "mirror") {
      for (var j = 0; j < n; j++) { var mh = Math.max(2, h * 0.85 * lvl(j)); ctx.fillRect(x0 + j * (bw + gap), mid - mh / 2, bw, mh) }
    } else if (root.style === "dots") {
      for (var k = 0; k < 3; k++) {
        var r = Math.min(w / 10, h / 2) * (0.45 + 0.55 * lvl(k))
        ctx.beginPath(); ctx.arc(w / 2 + (k - 1) * w / 3, mid, r, 0, Math.PI * 2); ctx.fill()
      }
    } else if (root.style === "wave") {
      ctx.lineWidth = 2.5
      ctx.beginPath()
      for (var x = 0; x <= w * 0.7; x += 2) {
        var u = x / (w * 0.7)
        var y = mid + Math.sin(u * Math.PI * 2.5 - (root.levels ? 0 : root.t * 3)) * h * 0.35 * Math.sin(u * Math.PI) * (root.levels ? lvl(Math.min(4,Math.floor(u*5))) : 1)
        if (x === 0) ctx.moveTo(w * 0.15 + x, y); else ctx.lineTo(w * 0.15 + x, y)
      }
      ctx.stroke()
    }
  }
}
