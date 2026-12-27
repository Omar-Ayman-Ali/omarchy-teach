pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons

Item {
  id: popover

  property var service: null
  property var catalog: null
  property bool open: false

  signal closeRequested()

  readonly property color fg: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color fillInk: Commons.Util.luminance(accent) > 0.179 ? "#000000" : "#ffffff"

  // Named at the top of the card: what the pointer or focus is on, else the current shape.
  property string pointedShape: ""
  readonly property string activeShape: popover.service ? popover.service.activeShape : "arrow"
  readonly property string activeShapeFill: popover.service ? popover.service.activeShapeFill : "tint"

  readonly property var basicShapesModel: [
    { id: "rect", fallback: "Rectangle" },
    { id: "roundRect", fallback: "Rounded rectangle" },
    { id: "pill", fallback: "Pill / Stadium" },
    { id: "ellipse", fallback: "Ellipse" },
    { id: "diamond", fallback: "Diamond" },
    { id: "triangle", fallback: "Triangle" },
    { id: "parallelogram", fallback: "Parallelogram" },
    { id: "trapezoid", fallback: "Trapezoid" },
    { id: "hexagon", fallback: "Hexagon" },
    { id: "star", fallback: "Star" },
    { id: "blockArrow", fallback: "Block arrow" },
    { id: "chevron", fallback: "Chevron" }
  ]

  readonly property var diagramShapesModel: [
    { id: "frame", fallback: "Frame" },
    { id: "callout", fallback: "Callout" },
    { id: "cloud", fallback: "Cloud" },
    { id: "cylinder", fallback: "Database" },
    { id: "document", fallback: "Document" },
    { id: "actor", fallback: "Person / Actor" },
    { id: "server", fallback: "Server" },
    { id: "window", fallback: "App window" },
    { id: "cube", fallback: "3D Cube" },
    { id: "table", fallback: "Table grid" },
    { id: "axes", fallback: "XY Axes" },
    { id: "brace", fallback: "Curly brace" }
  ]

  readonly property var connectorsModel: [
    { id: "arrow", fallback: "Arrow" },
    { id: "doubleArrow", fallback: "Double arrow" },
    { id: "elbowArrow", fallback: "Elbow arrow" },
    { id: "curvedArrow", fallback: "Curved arrow" },
    { id: "dashedArrow", fallback: "Dashed arrow" },
    { id: "line", fallback: "Line" }
  ]

  readonly property var fillModesModel: [
    { id: "outline", short: "Outline", fallback: "Outline" },
    { id: "tint", short: "Tint", fallback: "Tinted fill" },
    { id: "solid", short: "Solid", fallback: "Solid fill" }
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

  function shapeLabel(id) {
    var lists = [popover.basicShapesModel, popover.diagramShapesModel, popover.connectorsModel]
    for (var l = 0; l < lists.length; l++) {
      for (var i = 0; i < lists[l].length; i++) {
        if (lists[l][i].id === id) return popover.tr("shape." + id, lists[l][i].fallback)
      }
    }
    return popover.tr("shape." + id, id)
  }

  function choose(id) {
    if (popover.service) popover.service.setShape(id)
    popover.closeRequested()
  }

  function focusSelected() {
    var grids = [basicRepeater, diagramRepeater, connectorRepeater]
    for (var g = 0; g < grids.length; g++) {
      for (var i = 0; i < grids[g].count; i++) {
        var item = grids[g].itemAt(i)
        if (item && item.selected) {
          item.forceActiveFocus(Qt.TabFocusReason)
          return
        }
      }
    }
    var first = basicRepeater.itemAt(0)
    if (first) first.forceActiveFocus(Qt.TabFocusReason)
  }

  onOpenChanged: if (!popover.open) popover.pointedShape = ""

  // Each grid is one Tab stop; arrows move inside it.
  component ShapeButton: Rectangle {
    id: sbtn
    required property var modelData
    required property int index
    property var group: null
    property int columns: 6

    readonly property bool selected: popover.activeShape === modelData.id
    readonly property bool holdsSelection: {
      if (!group) return false
      for (var i = 0; i < group.model.length; i++) {
        if (group.model[i].id === popover.activeShape) return true
      }
      return false
    }

    function move(step) {
      var item = group.itemAt(Math.max(0, Math.min(group.count - 1, index + step)))
      if (item) item.forceActiveFocus(Qt.TabFocusReason)
    }

    width: Commons.Style.space(32)
    height: width
    radius: Commons.Style.cornerRadius
    color: selected ? popover.accent
      : (smouse.containsMouse ? Commons.Util.alpha(popover.fg, 0.14) : "transparent")
    Behavior on color { ColorAnimation { duration: Commons.Style.duration(110) } }

    activeFocusOnTab: selected || (!holdsSelection && index === 0)
    onActiveFocusChanged: if (activeFocus) popover.pointedShape = modelData.id

    Accessible.role: Accessible.RadioButton
    Accessible.name: popover.shapeLabel(modelData.id)
    Accessible.checked: selected
    Accessible.onPressAction: popover.choose(modelData.id)

    Keys.onReturnPressed: popover.choose(modelData.id)
    Keys.onEnterPressed: popover.choose(modelData.id)
    Keys.onSpacePressed: popover.choose(modelData.id)
    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)
    Keys.onUpPressed: move(-columns)
    Keys.onDownPressed: move(columns)

    ShapeIcon {
      anchors.centerIn: parent
      shape: sbtn.modelData.id
      ink: sbtn.selected ? popover.fillInk : popover.fg
    }

    Rectangle {
      anchors.fill: parent
      anchors.margins: -Commons.Style.space(2)
      visible: sbtn.activeFocus
      color: "transparent"
      radius: sbtn.radius > 0 ? sbtn.radius + Commons.Style.space(2) : 0
      border.width: Math.max(2, Commons.Style.space(2))
      border.color: sbtn.selected ? popover.fg : popover.accent
    }

    MouseArea {
      id: smouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onContainsMouseChanged: popover.pointedShape = containsMouse ? sbtn.modelData.id : ""
      onClicked: popover.choose(sbtn.modelData.id)
    }
  }

  DockSurface {
    id: card
    width: popover.width
    implicitHeight: col.implicitHeight + Commons.Style.space(24)
    height: implicitHeight

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) { mouse.accepted = true }
    }

    Column {
      id: col
      width: parent.width - Commons.Style.space(24)
      x: Commons.Style.space(12)
      y: Commons.Style.space(12)
      spacing: Commons.Style.space(8)

      PopoverHeading {
        width: parent.width
        title: popover.tr("shapes.title", "Shape")
        value: popover.shapeLabel(popover.pointedShape !== "" ? popover.pointedShape : popover.activeShape)
      }

      PopoverHeading {
        width: parent.width
        section: true
        title: popover.tr("shapes.basic", "Basic")
      }

      Grid {
        width: parent.width
        columns: 6
        rowSpacing: Commons.Style.space(4)
        columnSpacing: Math.max(2, Math.floor((width - Commons.Style.space(32) * 6) / 5))

        Repeater {
          id: basicRepeater
          model: popover.basicShapesModel
          ShapeButton { group: basicRepeater }
        }
      }

      PopoverHeading {
        width: parent.width
        section: true
        title: popover.tr("shapes.diagrams", "Diagrams")
      }

      Grid {
        width: parent.width
        columns: 6
        rowSpacing: Commons.Style.space(4)
        columnSpacing: Math.max(2, Math.floor((width - Commons.Style.space(32) * 6) / 5))

        Repeater {
          id: diagramRepeater
          model: popover.diagramShapesModel
          ShapeButton { group: diagramRepeater }
        }
      }

      PopoverHeading {
        width: parent.width
        section: true
        title: popover.tr("shapes.connectors", "Connectors")
      }

      Row {
        width: parent.width
        spacing: Math.max(1, Math.floor((width - Commons.Style.space(32) * 6) / 5))

        Repeater {
          id: connectorRepeater
          model: popover.connectorsModel
          ShapeButton { group: connectorRepeater }
        }
      }

      PopoverHeading {
        width: parent.width
        section: true
        title: popover.tr("shapes.fill", "Fill")
      }

      Row {
        width: parent.width
        spacing: Commons.Style.space(4)
        readonly property real segW: Math.floor((width - spacing * 2) / 3)

        Repeater {
          model: popover.fillModesModel

          ActionButton {
            required property var modelData
            width: parent.segW
            horizontalPadding: Commons.Style.space(4)
            text: popover.tr("fill.short." + modelData.id, modelData.short)
            selected: popover.activeShapeFill === modelData.id
            tooltipText: popover.tr("fill." + modelData.id, modelData.fallback)
            onClicked: if (popover.service) popover.service.setShapeFill(modelData.id)
          }
        }
      }
    }
  }
}
