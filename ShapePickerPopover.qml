pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.Commons as Commons
import qs.Ui as Ui

Item {
  id: popover

  property var service: null
  property var catalog: null
  property bool open: false

  signal closeRequested()

  readonly property color fg: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color surfaceBg: Commons.Util.alpha(Commons.Color.background, 0.74)
  readonly property string activeShape: popover.service ? popover.service.activeShape : "arrow"
  readonly property string activeShapeFill: popover.service ? popover.service.activeShapeFill : "tint"

  readonly property var basicShapesModel: [
    { id: "rect", glyph: "\u{F0763}", fallback: "Rectangle" },
    { id: "roundRect", glyph: "\u{F0B5A}", fallback: "Rounded rectangle" },
    { id: "pill", glyph: "\u{F0402}", fallback: "Pill / Stadium" },
    { id: "ellipse", glyph: "\u{F0766}", fallback: "Ellipse" },
    { id: "diamond", glyph: "\u{F070C}", fallback: "Diamond" },
    { id: "triangle", glyph: "\u{F0537}", fallback: "Triangle" },
    { id: "parallelogram", glyph: "\u{F08B6}", fallback: "Parallelogram" },
    { id: "trapezoid", glyph: "\u{F0234}", fallback: "Trapezoid" },
    { id: "hexagon", glyph: "\u{F02D9}", fallback: "Hexagon" },
    { id: "star", glyph: "\u{F04D2}", fallback: "Star" },
    { id: "blockArrow", glyph: "\u{F0055}", fallback: "Block arrow" },
    { id: "chevron", glyph: "\u{F0734}", fallback: "Chevron" }
  ]

  readonly property var diagramShapesModel: [
    { id: "frame", glyph: "\u{F01A0}", fallback: "Frame" },
    { id: "callout", glyph: "\u{F0365}", fallback: "Callout" },
    { id: "cloud", glyph: "\u{F0163}", fallback: "Cloud" },
    { id: "cylinder", glyph: "\u{F085A}", fallback: "Database" },
    { id: "document", glyph: "\u{F0224}", fallback: "Document" },
    { id: "actor", glyph: "\u{F0013}", fallback: "Person / Actor" },
    { id: "server", glyph: "\u{F048B}", fallback: "Server" },
    { id: "window", glyph: "\u{F08C6}", fallback: "App window" },
    { id: "cube", glyph: "\u{F01A7}", fallback: "3D Cube" },
    { id: "table", glyph: "\u{F04F1}", fallback: "Table grid" },
    { id: "axes", glyph: "\u{F0D25}", fallback: "XY Axes" },
    { id: "brace", glyph: "\u{F0169}", fallback: "Curly brace" }
  ]

  readonly property var connectorsModel: [
    { id: "arrow", glyph: "\u{F005C}", fallback: "Arrow" },
    { id: "doubleArrow", glyph: "\u{F0E73}", fallback: "Double arrow" },
    { id: "elbowArrow", glyph: "\u{F0E54}", fallback: "Elbow arrow" },
    { id: "curvedArrow", glyph: "\u{F0558}", fallback: "Curved arrow" },
    { id: "dashedArrow", glyph: "\u{F055A}", fallback: "Dashed arrow" },
    { id: "line", glyph: "\u{F055B}", fallback: "Line" }
  ]

  readonly property var fillModesModel: [
    { id: "outline", glyph: "\u{F0763}", fallback: "Outline" },
    { id: "tint", glyph: "\u{F0835}", fallback: "Tinted fill" },
    { id: "solid", glyph: "\u{F0764}", fallback: "Solid fill" }
  ]

  function tr(key, fallback) {
    return popover.catalog ? popover.catalog.t(key) : fallback
  }

  width: Commons.Style.space(236)
  implicitHeight: card.implicitHeight
  height: implicitHeight

  opacity: popover.open ? 1.0 : 0.0
  scale: popover.open ? 1.0 : 0.96
  transformOrigin: Item.Bottom

  Behavior on opacity {
    NumberAnimation {
      duration: Commons.Style.duration(popover.open ? 140 : 100)
      easing.type: Easing.OutCubic
    }
  }
  Behavior on scale {
    NumberAnimation {
      duration: Commons.Style.duration(popover.open ? 140 : 100)
      easing.type: Easing.Bezier
      easing.bezierCurve: Commons.Style.easeOut
    }
  }

  component MiniShapeBtn: Rectangle {
    id: sbtn
    property string glyph: ""
    property string tip: ""
    property bool selected: false
    property int sizePx: Commons.Style.space(32)
    signal triggered()

    width: sizePx
    height: sizePx
    radius: Commons.Style.space(8)
    color: selected
      ? Commons.Util.alpha(popover.accent, 0.20)
      : (smouse.containsMouse ? Commons.Util.alpha(popover.fg, 0.10) : "transparent")
    border.width: selected ? 1 : 0
    border.color: selected ? Commons.Util.alpha(popover.accent, 0.45) : "transparent"

    Behavior on color { ColorAnimation { duration: Commons.Style.duration(110) } }

    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: sbtn.glyph
      color: sbtn.selected ? popover.accent : popover.fg
      font.family: Commons.Style.font.family
      font.pixelSize: Commons.Style.font.iconLarge
    }

    ToolTip {
      visible: sbtn.tip !== "" && smouse.containsMouse && !smouse.pressed
      text: sbtn.tip
      delay: 420
      padding: 0
      background: Ui.BorderSurface {
        color: Commons.Color.tooltip.background
        borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
        radius: Commons.Style.space(6)
      }
      contentItem: Text {
        textFormat: Text.PlainText
        text: sbtn.tip
        color: Commons.Color.tooltip.text
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.caption
        leftPadding: Commons.Style.space(8)
        rightPadding: Commons.Style.space(8)
        topPadding: Commons.Style.space(5)
        bottomPadding: Commons.Style.space(5)
      }
    }

    MouseArea {
      id: smouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: sbtn.triggered()
    }
  }

  Rectangle {
    id: card
    width: popover.width
    implicitHeight: col.implicitHeight + Commons.Style.space(20)
    height: implicitHeight
    radius: Commons.Style.space(14)
    color: popover.surfaceBg
    border.width: 1
    border.color: Commons.Util.alpha(popover.fg, 0.22)

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) { mouse.accepted = true }
    }

    Column {
      id: col
      width: parent.width - Commons.Style.space(20)
      x: Commons.Style.space(10)
      y: Commons.Style.space(10)
      spacing: Commons.Style.space(8)

      // Basic & Flowchart shapes (6x2 grid)
      Grid {
        width: parent.width
        columns: 6
        rowSpacing: Commons.Style.space(4)
        columnSpacing: Math.max(2, Math.floor((width - Commons.Style.space(32) * 6) / 5))

        Repeater {
          model: popover.basicShapesModel

          MiniShapeBtn {
            required property var modelData
            sizePx: Commons.Style.space(32)
            glyph: modelData.glyph
            tip: popover.tr("shape." + modelData.id, modelData.fallback)
            selected: popover.activeShape === modelData.id
            onTriggered: {
              if (popover.service) popover.service.setShape(modelData.id)
              popover.closeRequested()
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.12)
      }

      // Diagrams, Architecture & Math shapes (6x2 grid)
      Grid {
        width: parent.width
        columns: 6
        rowSpacing: Commons.Style.space(4)
        columnSpacing: Math.max(2, Math.floor((width - Commons.Style.space(32) * 6) / 5))

        Repeater {
          model: popover.diagramShapesModel

          MiniShapeBtn {
            required property var modelData
            sizePx: Commons.Style.space(32)
            glyph: modelData.glyph
            tip: popover.tr("shape." + modelData.id, modelData.fallback)
            selected: popover.activeShape === modelData.id
            onTriggered: {
              if (popover.service) popover.service.setShape(modelData.id)
              popover.closeRequested()
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.12)
      }

      // 6 Connectors in a crisp row
      Row {
        width: parent.width
        spacing: Math.max(1, Math.floor((width - Commons.Style.space(30) * 6) / 5))

        Repeater {
          model: popover.connectorsModel

          MiniShapeBtn {
            required property var modelData
            sizePx: Commons.Style.space(30)
            glyph: modelData.glyph
            tip: popover.tr("shape." + modelData.id, modelData.fallback)
            selected: popover.activeShape === modelData.id
            onTriggered: {
              if (popover.service) popover.service.setShape(modelData.id)
              popover.closeRequested()
            }
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.12)
      }

      // 3-way Fill mode toggle (Outline | Tint | Solid)
      Row {
        width: parent.width
        spacing: Commons.Style.space(4)
        readonly property real segW: Math.floor((width - spacing * 2) / 3)

        Repeater {
          model: popover.fillModesModel

          Rectangle {
            id: fillBtn
            required property var modelData
            width: parent.segW
            height: Commons.Style.space(28)
            radius: Commons.Style.space(7)
            readonly property bool selected: popover.activeShapeFill === modelData.id
            color: selected
              ? Commons.Util.alpha(popover.accent, 0.18)
              : (fmouse.containsMouse ? Commons.Util.alpha(popover.fg, 0.10) : Commons.Util.alpha(popover.fg, 0.05))
            border.width: selected ? 1 : 0
            border.color: selected ? Commons.Util.alpha(popover.accent, 0.45) : "transparent"

            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: fillBtn.modelData.glyph
              color: fillBtn.selected ? popover.accent : popover.fg
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.icon
            }

            ToolTip {
              visible: fmouse.containsMouse && !fmouse.pressed
              text: popover.tr("fill." + fillBtn.modelData.id, fillBtn.modelData.fallback)
              delay: 420
              padding: 0
              background: Ui.BorderSurface {
                color: Commons.Color.tooltip.background
                borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
                radius: Commons.Style.space(6)
              }
              contentItem: Text {
                textFormat: Text.PlainText
                text: popover.tr("fill." + fillBtn.modelData.id, fillBtn.modelData.fallback)
                color: Commons.Color.tooltip.text
                font.family: Commons.Style.font.family
                font.pixelSize: Commons.Style.font.caption
                leftPadding: Commons.Style.space(8)
                rightPadding: Commons.Style.space(8)
                topPadding: Commons.Style.space(5)
                bottomPadding: Commons.Style.space(5)
              }
            }

            MouseArea {
              id: fmouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (popover.service) popover.service.setShapeFill(fillBtn.modelData.id)
              }
            }
          }
        }
      }
    }
  }
}
