pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.Commons as Commons
import qs.Ui as Ui
import "TeachModel.js" as Model

Item {
  id: popover

  property var service: null
  property var catalog: null
  property bool open: false

  readonly property bool hexEditing: hexInput.activeFocus
  readonly property color fg: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color surfaceBg: Commons.Util.alpha(Commons.Color.background, 0.84)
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

  Rectangle {
    id: card
    width: popover.width
    implicitHeight: col.implicitHeight + Commons.Style.space(24)
    height: implicitHeight
    radius: Commons.Style.space(14)
    color: popover.surfaceBg
    border.width: 1
    border.color: Commons.Util.alpha(popover.fg, 0.22)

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

      // 12 vibrant color circles (6x2 grid)
      Grid {
        id: presetGrid
        width: parent.width
        columns: 6
        rowSpacing: Commons.Style.space(6)
        columnSpacing: Math.max(2, Math.floor((width - Commons.Style.space(28) * 6) / 5))

        Repeater {
          model: Model.COLORS

          Item {
            id: presetItem
            required property var modelData
            width: Commons.Style.space(28)
            height: width

            readonly property bool selected: popover.activeColorId === modelData.id
            readonly property string swatchHex: Model.resolveColorHex(modelData.id, popover.onLightSurface, popover.isHighlighter)

            Rectangle {
              anchors.centerIn: parent
              width: Commons.Style.space(26)
              height: width
              radius: width / 2
              color: "transparent"
              border.width: presetItem.selected ? 2 : 0
              border.color: presetItem.selected ? popover.fg : "transparent"

              Rectangle {
                anchors.centerIn: parent
                width: Commons.Style.space(20)
                height: width
                radius: width / 2
                color: presetItem.swatchHex
                border.width: 1
                border.color: Commons.Util.alpha(popover.fg, presetMouse.containsMouse ? 0.65 : 0.22)
                scale: presetMouse.pressed ? 0.88 : (presetMouse.containsMouse ? 1.1 : 1.0)
                Behavior on scale {
                  NumberAnimation {
                    duration: Commons.Style.duration(120)
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Commons.Style.easeOut
                  }
                }
              }
            }

            ToolTip {
              visible: presetMouse.containsMouse && !presetMouse.pressed
              text: popover.colorLabel(presetItem.modelData.id)
              delay: 420
              padding: 0
              background: Ui.BorderSurface {
                color: Commons.Color.tooltip.background
                borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
                radius: Commons.Style.space(6)
              }
              contentItem: Text {
                textFormat: Text.PlainText
                text: popover.colorLabel(presetItem.modelData.id)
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
              id: presetMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (popover.service) popover.service.setColor(presetItem.modelData.id)
              }
            }
          }
        }
      }

      // Compact toggle pill for custom HSV / hex picker
      Rectangle {
        width: parent.width
        height: Commons.Style.space(28)
        radius: height / 2
        color: customToggleMouse.containsMouse || popover.customExpanded
          ? Commons.Util.alpha(popover.fg, 0.10)
          : Commons.Util.alpha(popover.fg, 0.05)

        Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }

        Row {
          anchors.left: parent.left
          anchors.leftMargin: Commons.Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Commons.Style.space(7)

          Rectangle {
            width: Commons.Style.space(12)
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: popover.resolvedHex
            border.width: 1
            border.color: Commons.Util.alpha(popover.fg, 0.35)
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: popover.resolvedHex.toUpperCase()
            color: Commons.Util.alpha(popover.fg, 0.90)
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
          }
        }

        Text {
          anchors.right: parent.right
          anchors.rightMargin: Commons.Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "\u{F03D8}"
          color: popover.customExpanded ? popover.accent : Commons.Util.alpha(popover.fg, 0.65)
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.body
        }

        MouseArea {
          id: customToggleMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            popover.customExpanded = !popover.customExpanded
            if (popover.customExpanded) popover.syncFromActiveColor()
          }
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

      // Minimal single-row size slider directly under color choice (pen & highlighter)
      Rectangle {
        visible: popover.showSizeControl
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.12)
      }

      Row {
        visible: popover.showSizeControl
        width: parent.width
        spacing: Commons.Style.space(8)

        Rectangle {
          width: Commons.Style.space(4)
          height: width
          radius: width / 2
          anchors.verticalCenter: parent.verticalCenter
          color: Commons.Util.alpha(popover.fg, 0.55)
        }

        Item {
          id: sizeSlider
          width: parent.width - Commons.Style.space(4) - Commons.Style.space(10) - sizeValueText.implicitWidth - parent.spacing * 3
          height: Commons.Style.space(20)
          anchors.verticalCenter: parent.verticalCenter

          Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: Commons.Style.space(3)
            radius: height / 2
            color: Commons.Util.alpha(popover.fg, 0.18)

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

        Rectangle {
          width: Commons.Style.space(10)
          height: width
          radius: width / 2
          anchors.verticalCenter: parent.verticalCenter
          color: Commons.Util.alpha(popover.fg, 0.55)
        }

        Text {
          id: sizeValueText
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: Commons.I18n.formatNumber(popover.activeToolWidth)
          color: Commons.Util.alpha(popover.fg, 0.72)
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
        }
      }
    }
  }
}
