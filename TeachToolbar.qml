pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.Commons as Commons
import qs.Ui as Ui
import "TeachModel.js" as Model

Item {
  id: toolbar

  property var service: null
  property var catalog: null
  property bool colorPickerOpen: false
  property bool shapePickerOpen: false
  property bool boardsPopoverOpen: false

  signal requestRecenter()
  signal toggleColorPicker()
  signal toggleShapePicker()
  signal toggleBoardsPopover()
  signal requestPickImage()
  signal requestPasteImage()
  signal openColorPickerForTool(string toolName)
  signal dragStarted(real screenX, real screenY)
  signal dragMoved(real screenX, real screenY)

  readonly property color fg: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property color surfaceBg: Commons.Util.alpha(Commons.Color.background, 0.72)
  readonly property string activeTool: service ? service.activeTool : "pen"
  readonly property string activeShape: service ? service.activeShape : "arrow"
  readonly property bool isHighlighter: activeTool === "highlighter"
  readonly property string activeColorId: service ? service.activeColorId : "red"
  readonly property bool selectedIsSticky: !!service && service.selectedItemIsSticky
  readonly property string activeColorHex: (activeTool === "sticky" || selectedIsSticky)
    ? Model.pastelStickyHex(activeColorId)
    : Model.resolveColorHex(activeColorId, onLightSurface, isHighlighter)
  readonly property real zoomFactor: service ? service.effectiveZoom : 1.0
  readonly property real maxZoomFactor: service ? service.effectiveMaxZoom : Model.MAX_ZOOM
  readonly property bool isZoomed: service ? service.isZoomed : false
  readonly property bool whiteboardActive: service ? service.whiteboardActive : false
  readonly property string boardTheme: service ? service.boardTheme : "light"
  readonly property bool boardGrid: service ? service.boardGrid : true
  readonly property bool onLightSurface: service ? service.onLightSurface : false
  readonly property bool showInkControls: activeTool === "pen" || activeTool === "highlighter"
    || activeTool === "laser" || activeTool === "sticky"
    || activeTool === "shape" || activeTool === "text"
    || (whiteboardActive && activeTool === "cursor" && !!service && (service.selectedItemIds.length > 0 || service.selectedItemId !== ""))
  readonly property int btnSize: Commons.Style.space(36)

  readonly property string shapeGlyph: {
    if (activeShape === "rect") return "\u{F0763}"
    if (activeShape === "roundRect") return "\u{F0B5A}"
    if (activeShape === "pill") return "\u{F0402}"
    if (activeShape === "ellipse") return "\u{F0766}"
    if (activeShape === "diamond") return "\u{F070C}"
    if (activeShape === "triangle") return "\u{F0537}"
    if (activeShape === "parallelogram") return "\u{F08B6}"
    if (activeShape === "trapezoid") return "\u{F0234}"
    if (activeShape === "hexagon") return "\u{F02D9}"
    if (activeShape === "star") return "\u{F04D2}"
    if (activeShape === "blockArrow") return "\u{F0055}"
    if (activeShape === "chevron") return "\u{F0734}"
    if (activeShape === "cloud") return "\u{F0163}"
    if (activeShape === "cylinder") return "\u{F085A}"
    if (activeShape === "document") return "\u{F0224}"
    if (activeShape === "actor") return "\u{F0013}"
    if (activeShape === "server") return "\u{F048B}"
    if (activeShape === "window") return "\u{F08C6}"
    if (activeShape === "cube") return "\u{F01A7}"
    if (activeShape === "table") return "\u{F04F1}"
    if (activeShape === "axes") return "\u{F0D25}"
    if (activeShape === "brace") return "\u{F0169}"
    if (activeShape === "callout") return "\u{F0365}"
    if (activeShape === "frame") return "\u{F01A0}"
    if (activeShape === "doubleArrow") return "\u{F0E73}"
    if (activeShape === "elbowArrow") return "\u{F0E54}"
    if (activeShape === "curvedArrow") return "\u{F0558}"
    if (activeShape === "dashedArrow") return "\u{F055A}"
    if (activeShape === "line") return "\u{F055B}"
    return "\u{F005C}"
  }

  function tr(key, fallback) {
    return catalog ? catalog.t(key) : fallback
  }

  function formatZoomLabel(z) {
    var decimals = Math.abs(z - Math.round(z)) < 0.01 ? 1 : 2
    return Commons.I18n.formatNumber(z, decimals) + "×"
  }

  function handleInkToolClick(toolName) {
    if (!toolbar.service) return
    if (toolbar.activeTool === toolName) {
      toolbar.toggleColorPicker()
    } else {
      toolbar.service.setTool(toolName)
    }
  }

  function handleShapeClick() {
    if (!toolbar.service) return
    if (toolbar.activeTool === "shape") {
      toolbar.toggleShapePicker()
    } else {
      toolbar.service.setTool("shape")
    }
  }

  component IconBtn: Rectangle {
    id: btn
    property string glyph: ""
    property string tip: ""
    property bool selected: false
    property bool danger: false
    property bool interactive: true
    property int buttonSize: toolbar.btnSize
    property color foreground: toolbar.fg
    property color accentColor: toolbar.accent
    property color dangerColor: toolbar.urgent

    signal triggered()
    signal rightTriggered()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: Math.round(buttonSize / 2)
    opacity: interactive ? 1.0 : 0.30

    readonly property bool hot: interactive && btnMouse.containsMouse
    color: !interactive ? "transparent"
      : (btnMouse.pressed ? Commons.Util.alpha(danger ? dangerColor : (selected ? accentColor : foreground), 0.22)
      : (selected ? Commons.Util.alpha(accentColor, 0.18)
      : (hot ? Commons.Util.alpha(danger ? dangerColor : foreground, 0.10) : "transparent")))

    Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }

    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: btn.glyph
      color: btn.selected ? btn.accentColor
        : (btn.danger && btn.hot ? btn.dangerColor
        : (btn.hot ? btn.foreground : Commons.Util.alpha(btn.foreground, 0.86)))
      font.family: Commons.Style.font.family
      font.pixelSize: Commons.Style.font.iconLarge
      scale: btnMouse.pressed ? 0.90 : 1.0
      Behavior on scale {
        NumberAnimation {
          duration: Commons.Style.duration(130)
          easing.type: Easing.Bezier
          easing.bezierCurve: Commons.Style.easeOut
        }
      }
    }

    ToolTip {
      visible: btn.tip !== "" && btnMouse.containsMouse && !btnMouse.pressed
      text: btn.tip
      delay: 480
      padding: 0
      background: Ui.BorderSurface {
        color: Commons.Color.tooltip.background
        borderSpec: Commons.Border.flat(Commons.Util.alpha(toolbar.fg, 0.22), 1)
        radius: Commons.Style.space(6)
      }
      contentItem: Text {
        textFormat: Text.PlainText
        text: btn.tip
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
      id: btnMouse
      anchors.fill: parent
      enabled: btn.interactive
      hoverEnabled: true
      cursorShape: btn.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: function(mouse) {
        if (mouse.button === Qt.RightButton) btn.rightTriggered()
        else btn.triggered()
      }
    }
  }

  component Hairline: Rectangle {
    width: 1
    height: Math.round(toolbar.btnSize * 0.44)
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: Commons.Util.alpha(toolbar.fg, 0.14)
  }

  implicitWidth: pill.implicitWidth
  implicitHeight: pill.implicitHeight

  Rectangle {
    id: pill
    implicitWidth: row.implicitWidth + Commons.Style.space(16)
    implicitHeight: toolbar.btnSize + Commons.Style.space(12)
    width: implicitWidth
    height: implicitHeight
    radius: Math.round(height / 2)
    color: toolbar.surfaceBg
    border.width: 1
    border.color: Commons.Util.alpha(toolbar.fg, 0.22)

    MouseArea {
      id: dragArea
      anchors.fill: parent
      cursorShape: pressed ? Qt.ClosedHandCursor : Qt.ArrowCursor
      acceptedButtons: Qt.LeftButton
      onPressed: function(mouse) {
        var parentItem = toolbar.parent
        if (!parentItem) return
        var pt = dragArea.mapToItem(parentItem, mouse.x, mouse.y)
        toolbar.dragStarted(pt.x, pt.y)
      }
      onPositionChanged: function(mouse) {
        if (!pressed) return
        var parentItem = toolbar.parent
        if (!parentItem) return
        var pt = dragArea.mapToItem(parentItem, mouse.x, mouse.y)
        toolbar.dragMoved(pt.x, pt.y)
      }
      onDoubleClicked: toolbar.requestRecenter()
    }

    Row {
      id: row
      anchors.centerIn: parent
      spacing: Commons.Style.space(2)

      // 1. Primary tools
      IconBtn {
        glyph: "\u{F03EB}"
        tip: toolbar.tr("action.pen", "Pen (1) · Click again for color & size")
        selected: toolbar.activeTool === "pen"
        onTriggered: toolbar.handleInkToolClick("pen")
        onRightTriggered: toolbar.openColorPickerForTool("pen")
      }
      IconBtn {
        glyph: "\u{F0652}"
        tip: toolbar.tr("action.highlighter", "Highlighter (2) · Click again for color & size")
        selected: toolbar.activeTool === "highlighter"
        onTriggered: toolbar.handleInkToolClick("highlighter")
        onRightTriggered: toolbar.openColorPickerForTool("highlighter")
      }
      IconBtn {
        glyph: "\u{F1484}"
        tip: toolbar.tr("action.laser", "Laser pointer (3) · Click again or right-click for color")
        selected: toolbar.activeTool === "laser"
        onTriggered: toolbar.handleInkToolClick("laser")
        onRightTriggered: toolbar.openColorPickerForTool("laser")
      }
      IconBtn {
        glyph: "\u{F01FE}"
        tip: toolbar.tr("action.eraser", "Eraser (4) · [ / ] to resize")
        selected: toolbar.activeTool === "eraser"
        onTriggered: if (toolbar.service) toolbar.service.setTool("eraser")
      }
      IconBtn {
        glyph: "\u{F01C1}"
        tip: toolbar.whiteboardActive
          ? toolbar.tr("action.select", "Select & move (5 / V)")
          : toolbar.tr("action.cursor", "Cursor pass-through (5 / V)")
        selected: toolbar.activeTool === "cursor"
        onTriggered: if (toolbar.service) toolbar.service.setTool("cursor")
      }

      // Miro whiteboard-only creation icons (Sticky, Shape, Text)
      Item {
        visible: toolbar.whiteboardActive
        width: Commons.Style.space(10)
        height: toolbar.btnSize
        Hairline { anchors.centerIn: parent }
      }
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: "\u{F039B}"
        tip: toolbar.tr("action.sticky", "Sticky note (N)")
        selected: toolbar.activeTool === "sticky"
        onTriggered: if (toolbar.service) toolbar.service.setTool("sticky")
        onRightTriggered: toolbar.openColorPickerForTool("sticky")
      }
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: toolbar.shapeGlyph
        tip: toolbar.tr("action.shape", "Shapes (R) · Click again or right-click to switch")
        selected: toolbar.activeTool === "shape" || toolbar.shapePickerOpen
        onTriggered: toolbar.handleShapeClick()
        onRightTriggered: {
          if (toolbar.service) toolbar.service.setTool("shape")
          toolbar.toggleShapePicker()
        }
      }
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: "\u{F0284}"
        tip: toolbar.tr("action.text", "Text (T)")
        selected: toolbar.activeTool === "text"
        onTriggered: if (toolbar.service) toolbar.service.setTool("text")
        onRightTriggered: toolbar.openColorPickerForTool("text")
      }
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: "\u{F0976}"
        tip: toolbar.tr("action.image", "Insert image (I) · Right-click to paste clipboard (Ctrl+V)")
        onTriggered: toolbar.requestPickImage()
        onRightTriggered: toolbar.requestPasteImage()
      }

      // 2. Single active color dot (opens color & size popover)
      Item {
        visible: toolbar.showInkControls
        width: Commons.Style.space(10)
        height: toolbar.btnSize
        Hairline { anchors.centerIn: parent }
      }

      Rectangle {
        id: colorDotBtn
        visible: toolbar.showInkControls
        width: toolbar.btnSize
        height: toolbar.btnSize
        radius: width / 2
        color: toolbar.colorPickerOpen
          ? Commons.Util.alpha(toolbar.accent, 0.16)
          : (colorDotMouse.containsMouse ? Commons.Util.alpha(toolbar.fg, 0.10) : "transparent")

        Behavior on color { ColorAnimation { duration: Commons.Style.duration(120) } }

        Rectangle {
          anchors.centerIn: parent
          width: Commons.Style.space(22)
          height: width
          radius: width / 2
          color: "transparent"
          border.width: toolbar.colorPickerOpen ? 2 : 0
          border.color: toolbar.colorPickerOpen ? toolbar.accent : "transparent"

          Rectangle {
            anchors.centerIn: parent
            width: Commons.Style.space(16)
            height: width
            radius: width / 2
            color: toolbar.activeColorHex
            border.width: 1
            border.color: Commons.Util.alpha(toolbar.fg, colorDotMouse.containsMouse ? 0.65 : 0.35)
            scale: colorDotMouse.pressed ? 0.88 : (colorDotMouse.containsMouse ? 1.08 : 1.0)
            Behavior on scale {
              NumberAnimation {
                duration: Commons.Style.duration(130)
                easing.type: Easing.Bezier
                easing.bezierCurve: Commons.Style.easeOut
              }
            }
          }
        }

        ToolTip {
          visible: colorDotMouse.containsMouse && !colorDotMouse.pressed
          text: (toolbar.activeTool === "pen" || toolbar.activeTool === "highlighter" || toolbar.activeTool === "shape")
            ? toolbar.tr("action.palette", "Color & size (P)")
            : toolbar.tr("action.paletteColor", "Color (P)")
          delay: 480
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(toolbar.fg, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: (toolbar.activeTool === "pen" || toolbar.activeTool === "highlighter" || toolbar.activeTool === "shape")
              ? toolbar.tr("action.palette", "Color & size (P)")
              : toolbar.tr("action.paletteColor", "Color (P)")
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
          id: colorDotMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: toolbar.toggleColorPicker()
        }
      }

      // 3. Zoom icons (Screen mode only; Whiteboard has bottom-right Miro HUD)
      Item {
        visible: !toolbar.whiteboardActive
        width: Commons.Style.space(10)
        height: toolbar.btnSize
        Hairline { anchors.centerIn: parent }
      }

      IconBtn {
        visible: !toolbar.whiteboardActive
        glyph: "\u{F06EC}"
        tip: toolbar.tr("action.zoomOut", "Zoom out (-) · Right-click to reset")
        interactive: toolbar.zoomFactor > Model.MIN_ZOOM + 0.01
        onTriggered: if (toolbar.service) toolbar.service.zoomOut()
        onRightTriggered: if (toolbar.service) toolbar.service.zoomReset()
      }

      Rectangle {
        visible: !toolbar.whiteboardActive && toolbar.isZoomed
        anchors.verticalCenter: parent.verticalCenter
        width: zoomBadgeText.implicitWidth + Commons.Style.space(12)
        height: Commons.Style.space(24)
        radius: height / 2
        color: zoomBadgeMouse.containsMouse
          ? Commons.Util.alpha(toolbar.accent, 0.24)
          : Commons.Util.alpha(toolbar.accent, 0.14)

        Text {
          id: zoomBadgeText
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: toolbar.formatZoomLabel(toolbar.zoomFactor)
          color: toolbar.accent
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          font.bold: true
        }

        ToolTip {
          visible: zoomBadgeMouse.containsMouse
          text: toolbar.tr("action.zoomReset", "Reset zoom to 1.0× (0)")
          delay: 420
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(toolbar.fg, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: toolbar.tr("action.zoomReset", "Reset zoom to 1.0× (0)")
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
          id: zoomBadgeMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (toolbar.service) toolbar.service.zoomReset()
        }
      }

      IconBtn {
        visible: !toolbar.whiteboardActive
        glyph: "\u{F06ED}"
        tip: toolbar.tr("action.zoomIn", "Zoom in (+) · Right-click to reset")
        interactive: toolbar.zoomFactor < toolbar.maxZoomFactor - 0.01
        onTriggered: if (toolbar.service) toolbar.service.zoomIn()
        onRightTriggered: if (toolbar.service) toolbar.service.zoomReset()
      }

      Item {
        width: Commons.Style.space(10)
        height: toolbar.btnSize
        Hairline { anchors.centerIn: parent }
      }

      // 4. Spotlight & Whiteboard
      IconBtn {
        glyph: "\u{F04AD}"
        tip: toolbar.tr("action.spotlight", "Spotlight (Hold Ctrl or press S · Scroll to resize)")
        selected: !!toolbar.service && toolbar.service.spotlightLocked
        onTriggered: if (toolbar.service) toolbar.service.toggleSpotlight()
      }
      IconBtn {
        glyph: "\u{F0428}"
        tip: toolbar.tr("action.whiteboard", "Whiteboard (W)")
        selected: toolbar.whiteboardActive
        onTriggered: if (toolbar.service) toolbar.service.toggleWhiteboard()
      }
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: toolbar.boardTheme === "light" ? "\u{F0594}" : "\u{F0599}"
        tip: toolbar.boardTheme === "light"
          ? toolbar.tr("action.boardThemeDark", "Dark whiteboard (B)")
          : toolbar.tr("action.boardThemeLight", "Light whiteboard (B)")
        onTriggered: if (toolbar.service) toolbar.service.toggleBoardTheme()
      }
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: "\u{F15FF}"
        tip: toolbar.tr("action.boardGrid", "Dot grid (G)")
        selected: toolbar.boardGrid
        onTriggered: if (toolbar.service) toolbar.service.toggleBoardGrid()
      }

      Item {
        width: Commons.Style.space(10)
        height: toolbar.btnSize
        Hairline { anchors.centerIn: parent }
      }

      // 5. Boards/Save / Undo / Clear / Close
      IconBtn {
        visible: toolbar.whiteboardActive
        glyph: (toolbar.service && toolbar.service.saveFlash) ? "\u{F012C}" : "\u{F0818}"
        tip: toolbar.tr("action.boards", "Boards & export · Right-click to save now (Ctrl+S)")
        selected: toolbar.boardsPopoverOpen || (!!toolbar.service && toolbar.service.saveFlash)
        onTriggered: toolbar.toggleBoardsPopover()
        onRightTriggered: if (toolbar.service) toolbar.service.saveBoardNow()
      }
      IconBtn {
        glyph: "\u{F054C}"
        tip: (!!toolbar.service && !toolbar.service.canUndo && toolbar.service.canRedo)
          ? toolbar.tr("action.redo", "Redo (Ctrl+Y / Ctrl+Shift+Z)")
          : toolbar.tr("action.undo", "Undo (Ctrl+Z) · Right-click to redo (Ctrl+Y / Ctrl+Shift+Z)")
        interactive: !!toolbar.service && (toolbar.service.canUndo || toolbar.service.canRedo)
        onTriggered: {
          if (!toolbar.service) return
          if (toolbar.service.canUndo) toolbar.service.undo()
          else toolbar.service.redo()
        }
        onRightTriggered: if (toolbar.service) toolbar.service.redo()
      }
      IconBtn {
        glyph: "\u{F0A7A}"
        tip: toolbar.tr("action.clear", "Clear layer (C)")
        danger: true
        interactive: !!toolbar.service && toolbar.service.strokeCount > 0
        onTriggered: if (toolbar.service) toolbar.service.clearActive()
      }
      IconBtn {
        glyph: "\u{F0156}"
        tip: toolbar.tr("action.close", "Close (Esc)")
        danger: true
        onTriggered: if (toolbar.service) toolbar.service.closeOverlay()
      }
    }
  }
}
