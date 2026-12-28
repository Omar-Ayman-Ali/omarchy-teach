pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import "WhiteboardModel.js" as Model

Rectangle {
  id: miniMap

  property var service: null
  property bool open: false
  property real viewWidth: 1200
  property real viewHeight: 750
  property real boardZoom: 1.0
  property real boardPanX: 0
  property real boardPanY: 0
  property string boardTheme: "light"
  property int canvasRevision: 0

  readonly property color fg: Commons.Color.foreground
  readonly property bool onLight: miniMap.boardTheme === "light"

  function computeMapTransform() {
    var z = Math.max(0.2, miniMap.boardZoom)
    var vpMinX = (-miniMap.boardPanX) / z
    var vpMinY = (-miniMap.boardPanY) / z
    var vpMaxX = vpMinX + miniMap.viewWidth / z
    var vpMaxY = vpMinY + miniMap.viewHeight / z

    var minX = vpMinX
    var minY = vpMinY
    var maxX = vpMaxX
    var maxY = vpMaxY

    var items = miniMap.service ? miniMap.service.boardItems : []
    if (Array.isArray(items)) {
      for (var i = 0; i < items.length; i++) {
        if (!items[i]) continue
        var b = Model.itemBounds(items[i])
        if (b.minX < minX) minX = b.minX
        if (b.minY < minY) minY = b.minY
        if (b.maxX > maxX) maxX = b.maxX
        if (b.maxY > maxY) maxY = b.maxY
      }
    }

    var pad = 120
    minX -= pad
    minY -= pad
    maxX += pad
    maxY += pad

    var worldW = Math.max(200, maxX - minX)
    var worldH = Math.max(120, maxY - minY)
    var innerW = Math.max(20, mapCanvas.width - 12)
    var innerH = Math.max(20, mapCanvas.height - 12)
    var scale = Math.min(innerW / worldW, innerH / worldH)
    var ox = 6 + (innerW - worldW * scale) * 0.5 - minX * scale
    var oy = 6 + (innerH - worldH * scale) * 0.5 - minY * scale
    return {
      scale: scale,
      ox: ox,
      oy: oy,
      vpMinX: vpMinX,
      vpMinY: vpMinY,
      vpMaxX: vpMaxX,
      vpMaxY: vpMaxY
    }
  }

  function panToMapPoint(mx, my) {
    if (!miniMap.service) return
    var t = miniMap.computeMapTransform()
    if (!t || t.scale <= 0.00001) return
    var wx = (mx - t.ox) / t.scale
    var wy = (my - t.oy) / t.scale
    var z = Math.max(0.2, miniMap.boardZoom)
    var nextPanX = miniMap.viewWidth * 0.5 - wx * z
    var nextPanY = miniMap.viewHeight * 0.5 - wy * z
    miniMap.service.setBoardPan(nextPanX, nextPanY)
  }

  width: Commons.Style.space(168)
  height: Commons.Style.space(108)
  radius: Commons.Style.space(10)
  color: Commons.Util.alpha(Commons.Color.background, 0.74)
  border.width: 1
  border.color: Commons.Util.alpha(miniMap.fg, 0.22)
  clip: true

  opacity: miniMap.open ? 1.0 : 0.0
  visible: opacity > 0.01
  enabled: miniMap.open

  Behavior on opacity {
    NumberAnimation {
      duration: Commons.Style.duration(120)
      easing.type: Easing.OutCubic
    }
  }

  onCanvasRevisionChanged: if (miniMap.open) mapCanvas.requestPaint()
  onBoardZoomChanged: if (miniMap.open) mapCanvas.requestPaint()
  onBoardPanXChanged: if (miniMap.open) mapCanvas.requestPaint()
  onBoardPanYChanged: if (miniMap.open) mapCanvas.requestPaint()
  onBoardThemeChanged: if (miniMap.open) mapCanvas.requestPaint()
  onViewWidthChanged: if (miniMap.open) mapCanvas.requestPaint()
  onViewHeightChanged: if (miniMap.open) mapCanvas.requestPaint()
  onOpenChanged: if (miniMap.open) mapCanvas.requestPaint()

  Canvas {
    id: mapCanvas
    anchors.fill: parent
    antialiasing: true
    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (!miniMap.open || width <= 0 || height <= 0) return

      ctx.fillStyle = miniMap.onLight ? "rgba(248, 249, 250, 0.85)" : "rgba(17, 19, 24, 0.85)"
      ctx.fillRect(0, 0, width, height)

      var t = miniMap.computeMapTransform()
      var items = miniMap.service ? miniMap.service.boardItems : []

      if (Array.isArray(items)) {
        for (var i = 0; i < items.length; i++) {
          var it = items[i]
          if (!it) continue
          var b = Model.itemBounds(it)
          var rx = b.minX * t.scale + t.ox
          var ry = b.minY * t.scale + t.oy
          var rw = Math.max(2, (b.maxX - b.minX) * t.scale)
          var rh = Math.max(2, (b.maxY - b.minY) * t.scale)

          if (it.kind === "image") {
            ctx.fillStyle = miniMap.onLight ? "rgba(59, 130, 246, 0.28)" : "rgba(96, 165, 250, 0.34)"
            ctx.fillRect(rx, ry, rw, rh)
            ctx.strokeStyle = "rgba(59, 130, 246, 0.65)"
            ctx.lineWidth = 0.75
            ctx.strokeRect(rx, ry, rw, rh)
          } else if (it.kind === "sticky") {
            ctx.fillStyle = Model.pastelStickyHex(it.colorId)
            ctx.fillRect(rx, ry, rw, rh)
          } else if (it.kind === "shape" && it.shape === "frame") {
            ctx.strokeStyle = Model.resolveColorHex(it.colorId, miniMap.onLight, false)
            ctx.lineWidth = 1
            ctx.strokeRect(rx, ry, rw, rh)
          } else {
            ctx.fillStyle = Model.resolveColorHex(it.colorId, miniMap.onLight, it.tool === "highlighter")
            ctx.globalAlpha = it.tool === "highlighter" ? 0.5 : 0.85
            ctx.fillRect(rx, ry, rw, rh)
            ctx.globalAlpha = 1.0
          }
        }
      }

      // Current viewport rectangle
      var vx = t.vpMinX * t.scale + t.ox
      var vy = t.vpMinY * t.scale + t.oy
      var vw = Math.max(6, (t.vpMaxX - t.vpMinX) * t.scale)
      var vh = Math.max(4, (t.vpMaxY - t.vpMinY) * t.scale)
      ctx.fillStyle = "rgba(59, 130, 246, 0.14)"
      ctx.fillRect(vx, vy, vw, vh)
      ctx.strokeStyle = "#3B82F6"
      ctx.lineWidth = 1.5
      ctx.strokeRect(vx, vy, vw, vh)
    }
  }

  MouseArea {
    anchors.fill: parent
    enabled: miniMap.open
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
    preventStealing: true
    onPressed: function(mouse) { miniMap.panToMapPoint(mouse.x, mouse.y) }
    onPositionChanged: function(mouse) {
      if (pressed) miniMap.panToMapPoint(mouse.x, mouse.y)
    }
  }
}
