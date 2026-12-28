pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import "WhiteboardModel.js" as Model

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

  readonly property bool hasSizeControl: activeTool === "pen" || activeTool === "highlighter" || activeTool === "shape"
  readonly property int activeSize: service ? service.activeToolWidth : Model.PEN_DEFAULT_WIDTH
  readonly property real sizeRatio: Math.max(0, Math.min(1, (activeSize - Model.minWidthFor(activeTool))
    / Math.max(1, Model.maxWidthFor(activeTool) - Model.minWidthFor(activeTool))))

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

  component Divider: Item {
    width: Commons.Style.space(10)
    height: toolbar.btnSize

    Rectangle {
      anchors.centerIn: parent
      width: 1
      height: Math.round(toolbar.btnSize * 0.5)
      color: Commons.Util.alpha(Commons.Color.popups.text, 0.24)
    }
  }

  implicitWidth: pill.implicitWidth
  implicitHeight: pill.implicitHeight

  DockSurface {
    id: pill
    quiet: true
    implicitWidth: row.implicitWidth + Commons.Style.space(12)
    implicitHeight: toolbar.btnSize + Commons.Style.space(12)
    width: implicitWidth
    height: implicitHeight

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
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F03EB}"
        tip: toolbar.tr("action.pen", "Pen (1) · Click again for color & size")
        active: toolbar.activeTool === "pen"
        onTriggered: toolbar.handleInkToolClick("pen")
        onAlternate: toolbar.openColorPickerForTool("pen")
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F0652}"
        tip: toolbar.tr("action.highlighter", "Highlighter (2) · Click again for color & size")
        active: toolbar.activeTool === "highlighter"
        onTriggered: toolbar.handleInkToolClick("highlighter")
        onAlternate: toolbar.openColorPickerForTool("highlighter")
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F1484}"
        tip: toolbar.tr("action.laser", "Laser pointer (3) · Click again or right-click for color")
        active: toolbar.activeTool === "laser"
        onTriggered: toolbar.handleInkToolClick("laser")
        onAlternate: toolbar.openColorPickerForTool("laser")
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F01FE}"
        tip: toolbar.tr("action.eraser", "Eraser (4) · [ / ] to resize")
        active: toolbar.activeTool === "eraser"
        onTriggered: if (toolbar.service) toolbar.service.setTool("eraser")
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F01C0}"
        tip: toolbar.whiteboardActive
          ? toolbar.tr("action.select", "Select & move (5 / V)")
          : toolbar.tr("action.cursor", "Cursor pass-through (5 / V)")
        active: toolbar.activeTool === "cursor"
        onTriggered: if (toolbar.service) toolbar.service.setTool("cursor")
      }

      // Miro whiteboard-only creation icons (Sticky, Shape, Text)
      Divider { visible: toolbar.whiteboardActive }
      DockButton {
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        glyph: "\u{F039B}"
        tip: toolbar.tr("action.sticky", "Sticky note (N)")
        active: toolbar.activeTool === "sticky"
        onTriggered: if (toolbar.service) toolbar.service.setTool("sticky")
        onAlternate: toolbar.openColorPickerForTool("sticky")
      }
      DockButton {
        id: shapeButton
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        tip: toolbar.tr("action.shape", "Shapes (R) · Click again or right-click to switch")
        active: toolbar.activeTool === "shape" || toolbar.shapePickerOpen
        onTriggered: toolbar.handleShapeClick()
        onAlternate: {
          if (toolbar.service) toolbar.service.setTool("shape")
          toolbar.toggleShapePicker()
        }

        ShapeIcon {
          anchors.centerIn: parent
          shape: toolbar.activeShape
          ink: shapeButton.contentInk
        }
      }
      DockButton {
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        glyph: "\u{F0284}"
        tip: toolbar.tr("action.text", "Text (T)")
        active: toolbar.activeTool === "text"
        onTriggered: if (toolbar.service) toolbar.service.setTool("text")
        onAlternate: toolbar.openColorPickerForTool("text")
      }
      DockButton {
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        glyph: "\u{F0976}"
        tip: toolbar.tr("action.image", "Insert image (I) · Right-click to paste clipboard (Ctrl+V)")
        onTriggered: toolbar.requestPickImage()
        onAlternate: toolbar.requestPasteImage()
      }

      // 2. Active colour and size (opens the colour & size popover)
      Divider { visible: toolbar.showInkControls }

      DockButton {
        id: colorChip
        visible: toolbar.showInkControls
        size: toolbar.btnSize
        width: toolbar.hasSizeControl ? Commons.Style.space(58) : size
        toggled: toolbar.colorPickerOpen
        tip: toolbar.hasSizeControl
          ? toolbar.tr("action.palette", "Color & size (P)")
          : toolbar.tr("action.paletteColor", "Color (P)")
        onTriggered: toolbar.toggleColorPicker()
        onAlternate: toolbar.toggleColorPicker()

        Row {
          anchors.centerIn: parent
          spacing: Commons.Style.space(4)

          Item {
            width: Commons.Style.space(22)
            height: width
            anchors.verticalCenter: parent.verticalCenter

            // The dot grows with the stroke size.
            Rectangle {
              anchors.centerIn: parent
              width: toolbar.hasSizeControl
                ? Math.round(Commons.Style.space(8) + toolbar.sizeRatio * Commons.Style.space(14))
                : Commons.Style.space(18)
              height: width
              radius: width / 2
              color: toolbar.activeColorHex
              border.width: 1
              border.color: Commons.Util.alpha(Commons.Color.popups.text, 0.6)
            }
          }

          Text {
            visible: toolbar.hasSizeControl
            width: Commons.Style.space(18)
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: Commons.I18n.formatNumber(toolbar.activeSize)
            color: Commons.Color.popups.text
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.bodySmall
          }
        }
      }

      // 3. Zoom icons (Screen mode only; Whiteboard has bottom-right Miro HUD)
      Divider { visible: !toolbar.whiteboardActive }

      DockButton {
        size: toolbar.btnSize
        visible: !toolbar.whiteboardActive
        glyph: "\u{F06EC}"
        tip: toolbar.tr("action.zoomOut", "Zoom out (-) · Right-click to reset")
        interactive: toolbar.zoomFactor > Model.MIN_ZOOM + 0.01
        onTriggered: if (toolbar.service) toolbar.service.zoomOut()
        onAlternate: if (toolbar.service) toolbar.service.zoomReset()
      }

      DockButton {
        visible: !toolbar.whiteboardActive && toolbar.isZoomed
        size: toolbar.btnSize
        width: Commons.Style.space(48)
        glyph: toolbar.formatZoomLabel(toolbar.zoomFactor)
        glyphSize: Commons.Style.font.bodySmall
        tip: toolbar.tr("action.zoomReset", "Reset zoom to 1.0× (0)")
        onTriggered: if (toolbar.service) toolbar.service.zoomReset()
      }

      DockButton {
        size: toolbar.btnSize
        visible: !toolbar.whiteboardActive
        glyph: "\u{F06ED}"
        tip: toolbar.tr("action.zoomIn", "Zoom in (+) · Right-click to reset")
        interactive: toolbar.zoomFactor < toolbar.maxZoomFactor - 0.01
        onTriggered: if (toolbar.service) toolbar.service.zoomIn()
        onAlternate: if (toolbar.service) toolbar.service.zoomReset()
      }

      Divider {}

      // 4. Spotlight & Whiteboard
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F0244}"
        tip: toolbar.tr("action.spotlight", "Spotlight (Hold Ctrl or press S · Scroll to resize)")
        toggled: !!toolbar.service && toolbar.service.spotlightLocked
        onTriggered: if (toolbar.service) toolbar.service.toggleSpotlight()
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F0428}"
        tip: toolbar.tr("action.whiteboard", "Whiteboard (W)")
        toggled: toolbar.whiteboardActive
        onTriggered: if (toolbar.service) toolbar.service.toggleWhiteboard()
      }
      DockButton {
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        glyph: toolbar.boardTheme === "light" ? "\u{F0594}" : "\u{F0599}"
        tip: toolbar.boardTheme === "light"
          ? toolbar.tr("action.boardThemeDark", "Dark whiteboard (B)")
          : toolbar.tr("action.boardThemeLight", "Light whiteboard (B)")
        onTriggered: if (toolbar.service) toolbar.service.toggleBoardTheme()
      }
      DockButton {
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        glyph: "\u{F15FF}"
        tip: toolbar.tr("action.boardGrid", "Dot grid (G)")
        toggled: toolbar.boardGrid
        onTriggered: if (toolbar.service) toolbar.service.toggleBoardGrid()
      }

      Divider {}

      // 5. Boards/Save / Undo / Clear / Close
      DockButton {
        size: toolbar.btnSize
        visible: toolbar.whiteboardActive
        glyph: (toolbar.service && toolbar.service.saveFlash) ? "\u{F012C}" : "\u{F0818}"
        tip: toolbar.tr("action.boards", "Boards & export · Right-click to save now (Ctrl+S)")
        toggled: toolbar.boardsPopoverOpen || (!!toolbar.service && toolbar.service.saveFlash)
        onTriggered: toolbar.toggleBoardsPopover()
        onAlternate: if (toolbar.service) toolbar.service.saveBoardNow()
      }
      DockButton {
        size: toolbar.btnSize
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
        onAlternate: if (toolbar.service) toolbar.service.redo()
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F0A7A}"
        tip: toolbar.tr("action.clear", "Clear layer (C)")
        danger: true
        interactive: !!toolbar.service && toolbar.service.strokeCount > 0
        onTriggered: if (toolbar.service) toolbar.service.clearActive()
      }
      DockButton {
        size: toolbar.btnSize
        glyph: "\u{F0156}"
        tip: toolbar.tr("action.close", "Close (Esc)")
        danger: true
        onTriggered: if (toolbar.service) toolbar.service.closeOverlay()
      }
    }
  }
}
