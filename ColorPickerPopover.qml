pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "WhiteboardModel.js" as Model

Item {
  id: popover

  property var service: null
  property var catalog: null
  property bool open: false

  readonly property bool hexEditing: hexInput.activeFocus
  readonly property color fg: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property bool onLightSurface: !!popover.service && popover.service.onLightSurface
  readonly property string activeTool: popover.service ? popover.service.activeTool : "pen"
  readonly property bool isHighlighter: popover.activeTool === "highlighter"
  readonly property bool showSizeControl: popover.activeTool === "pen" || popover.activeTool === "highlighter" || popover.activeTool === "shape"
  readonly property int minStrokeWidth: Model.minWidthFor(popover.activeTool)
  readonly property int maxStrokeWidth: Model.maxWidthFor(popover.activeTool)
  readonly property int activeToolWidth: popover.service ? popover.service.activeToolWidth : Model.PEN_DEFAULT_WIDTH
  readonly property real widthRatio: Math.max(0, Math.min(1, (popover.activeToolWidth - popover.minStrokeWidth) / Math.max(1, popover.maxStrokeWidth - popover.minStrokeWidth)))
  readonly property string activeColorId: popover.service ? popover.service.activeColorId : "red"
  readonly property string resolvedHex: Model.resolveColorHex(popover.activeColorId, popover.onLightSurface, popover.isHighlighter)

  property bool customExpanded: false
  property real hue: 0
  property real sat: 0.85
  property real val: 0.94
  property bool internalUpdate: false

  signal closeRequested()
  signal refocusRequested()

  function tr(key, fallback) {
    return popover.catalog ? popover.catalog.t(key) : fallback
  }

  function colorLabel(colorId) {
    if (colorId === "ink") return tr("color.ink", "Ink")
    if (colorId === "slate") return tr("color.slate", "Slate")
    if (colorId === "red") return tr("color.red", "Red")
    if (colorId === "orange") return tr("color.orange", "Orange")
    if (colorId === "yellow") return tr("color.yellow", "Yellow")
    if (colorId === "lime") return tr("color.lime", "Lime")
    if (colorId === "green") return tr("color.green", "Green")
    if (colorId === "teal") return tr("color.teal", "Teal")
    if (colorId === "cyan") return tr("color.cyan", "Cyan")
    if (colorId === "blue") return tr("color.blue", "Blue")
    if (colorId === "purple") return tr("color.purple", "Purple")
    if (colorId === "pink") return tr("color.pink", "Pink")
    return String(colorId || "")
  }

  function focusSelected() {
    for (var i = 0; i < presets.count; i++) {
      var item = presets.itemAt(i)
      if (item && item.tabStop) {
        item.forceActiveFocus(Qt.TabFocusReason)
        return
      }
    }
  }

  function focusPreset(index) {
    var item = presets.itemAt(Math.max(0, Math.min(presets.count - 1, index)))
    if (item) item.forceActiveFocus(Qt.TabFocusReason)
  }

  function nudgeSize(delta) {
    if (popover.service) popover.service.setActiveWidth(popover.activeToolWidth + delta)
  }

  function isPreset(colorId) {
    for (var i = 0; i < Model.COLORS.length; i++) {
      if (Model.COLORS[i].id === colorId) return true
    }
    return false
  }

  function syncFromActiveColor() {
    if (popover.internalUpdate) return
    var hex = Model.resolveColorHex(popover.activeColorId, popover.onLightSurface, popover.isHighlighter)
    var hsv = Model.hexToHsv(hex)
    if (hsv.s > 0.01 && hsv.v > 0.01) {
      popover.hue = hsv.h
    }
    popover.sat = hsv.s
    popover.val = hsv.v
    if (!hexInput.activeFocus) {
      hexInput.text = hex.toUpperCase()
    }
    if (popover.open && popover.customExpanded) {
      svCanvas.requestPaint()
      hueCanvas.requestPaint()
    }
  }

  function applyHsv(nextHue, nextSat, nextVal) {
    popover.hue = Math.max(0, Math.min(360, nextHue))
    popover.sat = Math.max(0, Math.min(1, nextSat))
    popover.val = Math.max(0, Math.min(1, nextVal))
    var hex = Model.hsvToHex(popover.hue, popover.sat, popover.val)
    if (!hexInput.activeFocus) {
      hexInput.text = hex
    }
    if (popover.service) {
      popover.internalUpdate = true
      popover.service.setColor(hex)
      popover.internalUpdate = false
    }
    if (popover.open && popover.customExpanded) {
      svCanvas.requestPaint()
    }
  }

  function applyHexText(closeAfter) {
    var raw = String(hexInput.text || "").trim()
    if (raw.length === 6 && raw.charAt(0) !== "#") {
      raw = "#" + raw
    }
    if (Model.isHexColor(raw)) {
      var normalized = raw.toUpperCase()
      hexInput.text = normalized
      if (popover.service) {
        popover.service.setColor(normalized)
      }
      popover.syncFromActiveColor()
      hexInput.focus = false
      if (closeAfter) popover.closeRequested()
      return true
    }
    hexInput.text = popover.resolvedHex.toUpperCase()
    hexInput.focus = false
    if (closeAfter) popover.closeRequested()
    return false
  }

  onOpenChanged: {
    if (popover.open) {
      popover.syncFromActiveColor()
    } else {
      if (hexInput.activeFocus) hexInput.focus = false
      popover.customExpanded = false
    }
  }
  onActiveColorIdChanged: popover.syncFromActiveColor()
  onOnLightSurfaceChanged: popover.syncFromActiveColor()
  onIsHighlighterChanged: popover.syncFromActiveColor()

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

  DockSurface {
    id: card
    width: popover.width
    implicitHeight: col.implicitHeight + Commons.Style.space(24)
    height: implicitHeight

    // Block clicks from falling through to the drawing canvas
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) {
        if (hexInput.activeFocus) {
          hexInput.focus = false
          popover.refocusRequested()
        }
        mouse.accepted = true
      }
    }

    Column {
      id: col
      width: parent.width - Commons.Style.space(24)
      x: Commons.Style.space(12)
      y: Commons.Style.space(12)
      spacing: Commons.Style.space(10)

      PopoverHeading {
        width: parent.width
        title: popover.tr("colors.title", "Color")
        value: popover.isPreset(popover.activeColorId) ? popover.colorLabel(popover.activeColorId) : popover.resolvedHex.toUpperCase()
      }

      // 12 vibrant color circles (6x2 grid)
      Grid {
        id: presetGrid
        width: parent.width
        columns: 6
        rowSpacing: Commons.Style.space(6)
        columnSpacing: Math.max(2, Math.floor((width - Commons.Style.space(30) * 6) / 5))

        Repeater {
          id: presets
          model: Model.COLORS

          Item {
            id: presetItem
            required property var modelData
            required property int index
            width: Commons.Style.space(30)
            height: width

            readonly property bool selected: popover.activeColorId === modelData.id
            readonly property string swatchHex: Model.resolveColorHex(modelData.id, popover.onLightSurface, popover.isHighlighter)
            // One Tab stop for the grid; arrows move within it.
            readonly property bool tabStop: selected || (index === 0 && !popover.isPreset(popover.activeColorId))

            function choose() {
              if (popover.service) popover.service.setColor(presetItem.modelData.id)
            }

            activeFocusOnTab: tabStop
            Accessible.role: Accessible.RadioButton
            Accessible.name: popover.colorLabel(modelData.id)
            Accessible.checked: selected
            Accessible.onPressAction: choose()

            Keys.onReturnPressed: choose()
            Keys.onEnterPressed: choose()
            Keys.onSpacePressed: choose()
            Keys.onLeftPressed: popover.focusPreset(index - 1)
            Keys.onRightPressed: popover.focusPreset(index + 1)
            Keys.onUpPressed: popover.focusPreset(index - 6)
            Keys.onDownPressed: popover.focusPreset(index + 6)

            Rectangle {
              anchors.fill: parent
              radius: width / 2
              color: "transparent"
              border.width: presetItem.selected ? 2 : 0
              border.color: popover.fg
            }

            Rectangle {
              anchors.centerIn: parent
              width: Commons.Style.space(22)
              height: width
              radius: width / 2
              color: presetItem.swatchHex
              border.width: 1
              border.color: Commons.Util.alpha(popover.fg, presetMouse.containsMouse ? 0.8 : 0.35)
              scale: presetMouse.pressed ? 0.9 : (presetMouse.containsMouse ? 1.08 : 1.0)
              Behavior on scale {
                NumberAnimation {
                  duration: Commons.Style.duration(120)
                  easing.type: Easing.Bezier
                  easing.bezierCurve: Commons.Style.easeOut
                }
              }
            }

            // Focus ring sits outside the selection ring.
            Rectangle {
              anchors.fill: parent
              anchors.margins: -Commons.Style.space(3)
              visible: presetItem.activeFocus
              radius: width / 2
              color: "transparent"
              border.width: Math.max(2, Commons.Style.space(2))
              border.color: popover.accent
            }

            Ui.PanelToolTip {
              visible: (presetMouse.containsMouse && !presetMouse.pressed) || presetItem.activeFocus
              text: popover.colorLabel(presetItem.modelData.id)
              fontSize: Commons.Style.font.caption
            }

            MouseArea {
              id: presetMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: presetItem.choose()
            }
          }
        }
      }

      ActionButton {
        width: parent.width
        iconText: "\u{F03D8}"
        text: popover.tr("colors.custom", "Custom color")
        selected: popover.customExpanded
        onClicked: {
          popover.customExpanded = !popover.customExpanded
          if (popover.customExpanded) popover.syncFromActiveColor()
        }
      }

      // Expandable custom SV square + rounded hue pill + hex input
      Column {
        visible: popover.customExpanded
        width: parent.width
        spacing: Commons.Style.space(8)

        Item {
          id: svBox
          width: parent.width
          height: Commons.Style.space(84)

          Canvas {
            id: svCanvas
            anchors.fill: parent
            visible: popover.open && popover.customExpanded
            onPaint: {
              if (!popover.open || !popover.customExpanded) return
              var ctx = getContext("2d")
              if (width <= 0 || height <= 0) return
              ctx.clearRect(0, 0, width, height)

              var gradH = ctx.createLinearGradient(0, 0, width, 0)
              gradH.addColorStop(0, "#FFFFFF")
              gradH.addColorStop(1, Model.hsvToHex(popover.hue, 1, 1))
              ctx.fillStyle = gradH
              ctx.fillRect(0, 0, width, height)

              var gradV = ctx.createLinearGradient(0, 0, 0, height)
              gradV.addColorStop(0, "rgba(0, 0, 0, 0)")
              gradV.addColorStop(1, "rgba(0, 0, 0, 1)")
              ctx.fillStyle = gradV
              ctx.fillRect(0, 0, width, height)
            }
          }

          Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: Commons.Util.alpha(popover.fg, 0.22)
          }

          Rectangle {
            width: Commons.Style.space(12)
            height: width
            radius: width / 2
            x: Math.round(popover.sat * svBox.width - width / 2)
            y: Math.round((1 - popover.val) * svBox.height - height / 2)
            color: popover.resolvedHex
            border.width: 2
            border.color: Model.isColorLight(popover.resolvedHex) ? "#111318" : "#FFFFFF"
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            preventStealing: true
            function updateFromMouse(mx, my) {
              var s = Math.max(0, Math.min(1, mx / Math.max(1, svBox.width)))
              var v = Math.max(0, Math.min(1, 1 - my / Math.max(1, svBox.height)))
              popover.applyHsv(popover.hue, s, v)
            }
            onPressed: function(mouse) {
              if (hexInput.activeFocus) {
                hexInput.focus = false
                popover.refocusRequested()
              }
              updateFromMouse(mouse.x, mouse.y)
            }
            onPositionChanged: function(mouse) {
              if (pressed) updateFromMouse(mouse.x, mouse.y)
            }
          }
        }

        Item {
          id: hueBox
          width: parent.width
          height: Commons.Style.space(10)

          Canvas {
            id: hueCanvas
            anchors.fill: parent
            visible: popover.open && popover.customExpanded
            onPaint: {
              if (!popover.open || !popover.customExpanded) return
              var ctx = getContext("2d")
              if (width <= 0 || height <= 0) return
              ctx.clearRect(0, 0, width, height)
              var grad = ctx.createLinearGradient(0, 0, width, 0)
              grad.addColorStop(0.0, "#FF0000")
              grad.addColorStop(1 / 6, "#FFFF00")
              grad.addColorStop(2 / 6, "#00FF00")
              grad.addColorStop(3 / 6, "#00FFFF")
              grad.addColorStop(4 / 6, "#0000FF")
              grad.addColorStop(5 / 6, "#FF00FF")
              grad.addColorStop(1.0, "#FF0000")
              ctx.fillStyle = grad
              ctx.fillRect(0, 0, width, height)
            }
          }

          Rectangle {
            width: Commons.Style.space(10)
            height: Commons.Style.space(14)
            radius: Commons.Style.space(4)
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round((popover.hue / 360) * Math.max(0, hueBox.width - width))
            color: "#FFFFFF"
            border.width: 1
            border.color: "#181B22"
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function updateHue(mx) {
              var h = Math.max(0, Math.min(360, (mx / Math.max(1, hueBox.width)) * 360))
              popover.applyHsv(h, popover.sat, popover.val)
            }
            onPressed: function(mouse) {
              if (hexInput.activeFocus) {
                hexInput.focus = false
                popover.refocusRequested()
              }
              updateHue(mouse.x)
            }
            onPositionChanged: function(mouse) {
              if (pressed) updateHue(mouse.x)
            }
          }
        }

        Rectangle {
          width: parent.width
          height: Commons.Style.space(26)
          radius: Commons.Style.space(6)
          color: Commons.Util.alpha(popover.fg, hexInput.activeFocus ? 0.12 : 0.06)
          border.width: 1
          border.color: hexInput.activeFocus
            ? Commons.Util.alpha(popover.accent, 0.7)
            : Commons.Util.alpha(popover.fg, 0.16)

          TextInput {
            id: hexInput
            activeFocusOnTab: visible
            Accessible.role: Accessible.EditableText
            Accessible.name: popover.tr("colors.hex", "Hex color")
            anchors.fill: parent
            anchors.leftMargin: Commons.Style.space(8)
            anchors.rightMargin: Commons.Style.space(8)
            verticalAlignment: TextInput.AlignVCenter
            color: popover.fg
            selectionColor: Commons.Util.alpha(popover.accent, 0.35)
            selectedTextColor: popover.fg
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
            maximumLength: 7
            selectByMouse: true
            validator: RegularExpressionValidator {
              regularExpression: /^#?[0-9A-Fa-f]{0,6}$/
            }
            onAccepted: {
              popover.applyHexText(true)
              popover.refocusRequested()
            }
            onActiveFocusChanged: {
              if (!activeFocus) {
                hexInput.text = popover.resolvedHex.toUpperCase()
                if (popover.open) popover.refocusRequested()
              }
            }
            Keys.onEscapePressed: function(event) {
              hexInput.text = popover.resolvedHex.toUpperCase()
              hexInput.focus = false
              popover.closeRequested()
              event.accepted = true
            }
          }
        }
      }

      // Stroke size (pen, highlighter and shape)
      Rectangle {
        visible: popover.showSizeControl
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.16)
      }

      PopoverHeading {
        visible: popover.showSizeControl
        width: parent.width
        section: true
        title: popover.tr("colors.size", "Size")
        value: Commons.I18n.formatNumber(popover.activeToolWidth)
      }

      Column {
        visible: popover.showSizeControl
        width: parent.width

        Item {
          id: sizeSlider
          width: parent.width
          height: Commons.Style.space(22)

          activeFocusOnTab: visible
          Accessible.role: Accessible.Slider
          Accessible.name: popover.tr("colors.size", "Size") + " " + popover.activeToolWidth
          Accessible.onIncreaseAction: popover.nudgeSize(1)
          Accessible.onDecreaseAction: popover.nudgeSize(-1)
          Keys.onLeftPressed: popover.nudgeSize(-1)
          Keys.onDownPressed: popover.nudgeSize(-1)
          Keys.onRightPressed: popover.nudgeSize(1)
          Keys.onUpPressed: popover.nudgeSize(1)

          Rectangle {
            anchors.fill: parent
            anchors.margins: -Commons.Style.space(3)
            visible: sizeSlider.activeFocus
            radius: Commons.Style.cornerRadius
            color: "transparent"
            border.width: Math.max(2, Commons.Style.space(2))
            border.color: popover.accent
          }

          Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: Commons.Style.space(3)
            radius: height / 2
            color: Commons.Util.alpha(popover.fg, 0.28)

            Rectangle {
              anchors.left: parent.left
              anchors.top: parent.top
              anchors.bottom: parent.bottom
              radius: height / 2
              width: Math.max(height, Math.round(popover.widthRatio * parent.width))
              color: popover.resolvedHex
            }
          }

          Rectangle {
            width: Commons.Style.space(14)
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(popover.widthRatio * Math.max(0, sizeSlider.width - width))
            color: popover.resolvedHex
            border.width: 2
            border.color: Model.isColorLight(popover.resolvedHex) ? "#111318" : "#FFFFFF"
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function updateWidth(mx) {
              if (!popover.service) return
              var t = Math.max(0, Math.min(1, mx / Math.max(1, sizeSlider.width)))
              var nextW = Math.round(popover.minStrokeWidth + t * (popover.maxStrokeWidth - popover.minStrokeWidth))
              popover.service.setActiveWidth(nextW)
            }
            onPressed: function(mouse) {
              if (hexInput.activeFocus) {
                hexInput.focus = false
                popover.refocusRequested()
              }
              updateWidth(mouse.x)
            }
            onPositionChanged: function(mouse) {
              if (pressed) updateWidth(mouse.x)
            }
          }
        }
      }
    }
  }
}
