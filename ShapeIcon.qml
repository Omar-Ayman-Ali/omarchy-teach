import QtQuick
import qs.Commons
import "WhiteboardModel.js" as Model

// A shape button's icon, drawn by the same code that draws the shape on the
// board, so the picker shows exactly what will be placed.
Canvas {
  id: icon

  property string shape: "arrow"
  property color ink: "#ffffff"

  width: Style.space(24)
  height: width

  onShapeChanged: requestPaint()
  onInkChanged: requestPaint()
  onWidthChanged: requestPaint()

  function box(name) {
    if (Model.isConnectorShape(name)) return [8, 38, 40, 10]
    if (name === "pill") return [4, 14, 44, 34]
    if (name === "brace") return [16, 4, 32, 44]
    if (name === "actor") return [10, 2, 38, 46]
    if (name === "cylinder" || name === "document") return [10, 6, 38, 42]
    if (name === "diamond" || name === "star" || name === "hexagon" || name === "ellipse" || name === "cube") return [6, 6, 42, 42]
    return [5, 9, 43, 39]
  }

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    ctx.scale(width / 48, height / 48)
    // The board draws a frame with its title above it, which does not survive
    // at icon size: show the box with a title tab instead.
    if (shape === "frame") {
      ctx.strokeStyle = ink.toString()
      ctx.lineWidth = 3.2
      ctx.lineJoin = "round"
      ctx.strokeRect(6, 14, 36, 28)
      ctx.strokeRect(6, 6, 16, 8)
      return
    }
    var b = box(shape)
    Model.drawShape(ctx, {
      kind: "shape", shape: shape, colorId: ink.toString(), fillMode: "outline",
      width: 3.2, x1: b[0], y1: b[1], x2: b[2], y2: b[3], text: ""
    }, false)
  }
}
