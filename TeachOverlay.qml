pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui as Ui
import "TeachModel.js" as Model

PanelWindow { // qmllint disable uncreatable-type
  id: overlay

  property var service: null
  property var catalog: null

  property var pinnedScreen: null
  property var activeStroke: null
  property var strokeStartPt: null
  property var activeShapeDraft: null
  property var shapeStartPt: null
  property var laserPoints: []
  property bool laserDrawing: false
  property real cursorX: -100
  property real cursorY: -100
  property bool cursorInside: false
  property bool hasPointerPos: false

  property bool colorPickerOpen: false
  property bool shapePickerOpen: false
  property bool boardsPopoverOpen: false
  property bool miniMapOpen: false
  property bool prevWhiteboardActive: false
  property bool ctrlPressed: false
  property bool ctrlHoldReady: false
  property bool spacePressed: false
  property bool panningBoard: false
  property real panLastX: 0
  property real panLastY: 0

  // Select / multi-select / move / resize / snap / marquee / inline edit state
  property var draggingItemIds: []
  property var dragStartBounds: null
  property var dragStartSnapshots: []
  property real dragStartWX: 0
  property real dragStartWY: 0
  property real dragAppliedDx: 0
  property real dragAppliedDy: 0
  property bool resizingItem: false
  property string resizingHandle: ""
  property var resizePrevSnapshot: null
  property bool marqueeActive: false
  property real marqueeStartWX: 0
  property real marqueeStartWY: 0
  property real marqueeCurWX: 0
  property real marqueeCurWY: 0
  property string hoveredItemId: ""
  property string hoveredHandle: ""
  property var activeSnapGuides: []
  property var activeSnapAnchor: null

  property string editingItemId: ""
  property var editingPrevSnapshot: null
  property bool editingIsNew: false
  property bool editingOnBoard: false
  readonly property string activeBoardId: overlay.service ? overlay.service.activeBoardId : ""

  property bool toolbarMoved: false
  property real dragOffsetX: 0
  property real dragOffsetY: 0

  readonly property bool overlayClosing: !!overlay.service && overlay.service.overlayClosing
  readonly property bool whiteboardActive: !!overlay.service && overlay.service.whiteboardActive
  readonly property bool passThrough: !!overlay.service && !overlay.whiteboardActive && overlay.service.activeTool === "cursor"
  readonly property bool onLightSurface: !!overlay.service && overlay.service.onLightSurface
  readonly property int canvasRevision: overlay.service ? overlay.service.canvasRevision : 0
  readonly property real boardZoom: overlay.service ? overlay.service.boardZoom : 1.0
  readonly property real boardPanX: overlay.service ? overlay.service.boardPanX : 0
  readonly property real boardPanY: overlay.service ? overlay.service.boardPanY : 0
  readonly property string boardTheme: overlay.service ? overlay.service.boardTheme : "light"
  readonly property bool boardGrid: !!overlay.service && overlay.service.boardGrid
  readonly property string activeTool: overlay.service ? overlay.service.activeTool : "pen"
  readonly property string activeShape: overlay.service ? overlay.service.activeShape : "arrow"
  readonly property int activeToolWidth: overlay.service ? overlay.service.activeToolWidth : Model.PEN_DEFAULT_WIDTH
  readonly property int eraserRadius: overlay.service ? overlay.service.eraserRadius : Model.ERASER_DEFAULT_RADIUS
  readonly property string selectedItemId: overlay.service ? overlay.service.selectedItemId : ""
  readonly property var selectedItemIds: overlay.service ? overlay.service.selectedItemIds : []
  readonly property bool toolUsesColor: overlay.activeTool === "pen" || overlay.activeTool === "highlighter"
    || overlay.activeTool === "laser" || overlay.activeTool === "sticky"
    || overlay.activeTool === "shape" || overlay.activeTool === "text"
    || (overlay.whiteboardActive && overlay.activeTool === "cursor" && overlay.selectedItemIds.length > 0)
  readonly property var selectionMeta: {
    var _ = overlay.canvasRevision
    var empty = {
      bounds: null,
      hasNonImage: false,
      hasClosedShape: false,
      hasTextCapable: false,
      singleEditable: false,
      colorHex: "#EF4444",
      fillMode: "tint"
    }
    if (!overlay.service || !overlay.whiteboardActive || overlay.selectedItemIds.length === 0) return empty
    var sels = overlay.service.selectedItemsList()
    if (!Array.isArray(sels) || sels.length === 0) return empty
    var bounds = Model.selectionBounds(overlay.service.boardItems, overlay.selectedItemIds)
    var hasNonImage = false
    var hasClosedShape = false
    var hasTextCapable = false
    var colorHex = "#EF4444"
    var fillMode = "tint"
    var colorPicked = false
    var fillPicked = false
    for (var i = 0; i < sels.length; i++) {
      var it = sels[i]
      if (!it) continue
      if (it.kind !== "image") {
        hasNonImage = true
        if (!colorPicked && it.colorId) {
          colorHex = it.kind === "sticky"
            ? Model.pastelStickyHex(it.colorId)
            : Model.resolveColorHex(it.colorId, overlay.onLightSurface, it.kind === "stroke" && it.tool === "highlighter")
          colorPicked = true
        }
      }
      if (it.kind === "shape" && !Model.isConnectorShape(it.shape) && it.shape !== "frame") {
        hasClosedShape = true
        hasTextCapable = true
        if (!fillPicked) {
          fillMode = Model.normalizeFillMode(it.fillMode)
          fillPicked = true
        }
      }
      if (it.kind === "sticky" || it.kind === "text") hasTextCapable = true
    }
    return {
      bounds: bounds,
      hasNonImage: hasNonImage,
      hasClosedShape: hasClosedShape,
      hasTextCapable: hasTextCapable,
      singleEditable: sels.length === 1 && overlay.isEditableItem(sels[0]),
      colorHex: colorHex,
      fillMode: fillMode
    }
  }
  readonly property bool spotlightActive: !overlay.passThrough && ((!!overlay.service && overlay.service.spotlightLocked) || (overlay.ctrlPressed && overlay.ctrlHoldReady))
  readonly property real effectiveCursorX: overlay.hasPointerPos ? overlay.cursorX : overlay.width * 0.5
  readonly property real effectiveCursorY: overlay.hasPointerPos ? overlay.cursorY : overlay.height * 0.5

  readonly property var editingItem: {
    var _ = overlay.canvasRevision
    if (!overlay.service || overlay.editingItemId === "") return null
    return overlay.service.findItemById(overlay.editingItemId)
  }

  property real spotlightFade: overlay.spotlightActive ? 1.0 : 0.0
  Behavior on spotlightFade {
    NumberAnimation {
      duration: Commons.Style.duration(130)
      easing.type: Easing.OutCubic
    }
  }

  property real animatedSpotlightRadius: overlay.service ? overlay.service.spotlightRadius : Model.SPOTLIGHT_DEFAULT_RADIUS
  Behavior on animatedSpotlightRadius {
    NumberAnimation {
      duration: Commons.Style.duration(80)
      easing.type: Easing.OutCubic
    }
  }

  function resetCtrlState() {
    ctrlGraceTimer.stop()
    overlay.ctrlPressed = false
    overlay.ctrlHoldReady = false
  }

  function syncCursorShape() {
    var nextShape = Qt.CrossCursor
    if (overlay.panningBoard || overlay.draggingItemIds.length > 0) nextShape = Qt.ClosedHandCursor
    else if (overlay.whiteboardActive && overlay.spacePressed) nextShape = Qt.OpenHandCursor
    else if (overlay.hoveredHandle === "tl" || overlay.hoveredHandle === "br") nextShape = Qt.SizeFDiagCursor
    else if (overlay.hoveredHandle === "tr" || overlay.hoveredHandle === "bl") nextShape = Qt.SizeBDiagCursor
    else if (overlay.hoveredHandle === "start" || overlay.hoveredHandle === "end") nextShape = Qt.SizeAllCursor
    else if (overlay.whiteboardActive && overlay.activeTool === "cursor" && overlay.hoveredItemId !== "") nextShape = Qt.OpenHandCursor
    else if (overlay.activeTool === "cursor") nextShape = Qt.ArrowCursor
    else if (overlay.activeTool === "sticky" || overlay.activeTool === "text") nextShape = Qt.IBeamCursor
    else if (overlay.activeTool === "laser" || overlay.activeTool === "eraser") nextShape = Qt.BlankCursor
    if (drawArea.cursorShape !== nextShape) drawArea.cursorShape = nextShape
  }

  onPanningBoardChanged: Qt.callLater(overlay.syncCursorShape)
  onSpacePressedChanged: Qt.callLater(overlay.syncCursorShape)
  onDraggingItemIdsChanged: Qt.callLater(overlay.syncCursorShape)
  onHoveredHandleChanged: Qt.callLater(overlay.syncCursorShape)
  onHoveredItemIdChanged: Qt.callLater(overlay.syncCursorShape)

  function resetPanState() {
    overlay.spacePressed = false
    overlay.panningBoard = false
  }

  function syncViewport() {
    if (overlay.service && overlay.width > 0 && overlay.height > 0 && typeof overlay.service.setBoardViewport === "function") {
      overlay.service.setBoardViewport(overlay.width, overlay.height)
    }
  }

  function boardPoint(sx, sy) {
    if (!overlay.whiteboardActive) return { x: sx, y: sy }
    return Model.screenToWorld(sx, sy, overlay.boardZoom, overlay.boardPanX, overlay.boardPanY)
  }

  function isRealScreen(candidate) {
    return !!candidate && !!candidate.name && candidate.name !== "FALLBACK"
      && candidate.width > 0 && candidate.height > 0
  }

  function resolveTargetScreen() {
    var screens = Quickshell.screens
    var focused = Hyprland.focusedMonitor
    if (focused && focused.name) {
      for (var i = 0; i < screens.length; i++) {
        if (isRealScreen(screens[i]) && screens[i].name === focused.name) {
          return screens[i]
        }
      }
    }
    for (var j = 0; j < screens.length; j++) {
      if (isRealScreen(screens[j])) return screens[j]
    }
    return null
  }

  function clampToolbar() {
    if (overlay.width <= 0 || overlay.height <= 0 || toolbar.width <= 0 || toolbar.height <= 0) return
    var margin = Math.max(Commons.Style.space(10), Commons.Style.gapsOut * 2)
    var maxX = Math.max(margin, overlay.width - toolbar.width - margin)
    var maxY = Math.max(margin, overlay.height - toolbar.height - margin)
    if (!overlay.toolbarMoved) {
      toolbar.x = Math.round(Math.max(margin, Math.min(maxX, (overlay.width - toolbar.width) / 2)))
      toolbar.y = Math.round(Math.max(margin, Math.min(maxY, overlay.height - toolbar.height - Math.max(Commons.Style.space(22), Commons.Style.gapsOut * 3))))
    } else {
      toolbar.x = Math.round(Math.max(margin, Math.min(maxX, toolbar.x)))
      toolbar.y = Math.round(Math.max(margin, Math.min(maxY, toolbar.y)))
    }
  }

  function recenterToolbar() {
    overlay.toolbarMoved = false
    overlay.clampToolbar()
  }

  function refocusKeys() {
    if (!overlay.passThrough && overlay.editingItemId === "") {
      Qt.callLater(function() {
        if (!overlay.passThrough && overlay.editingItemId === "" && !colorPopover.hexEditing && !boardsPopover.renaming) {
          keyCatcher.forceActiveFocus()
        }
      })
    }
  }

  function closePopovers() {
    overlay.colorPickerOpen = false
    overlay.shapePickerOpen = false
    overlay.boardsPopoverOpen = false
  }

  function isEditableItem(item) {
    if (!item) return false
    if (item.kind === "sticky" || item.kind === "text") return true
    if (item.kind === "shape" && !Model.isConnectorShape(item.shape)) return true
    return false
  }

  function resetInteractionState() {
    overlay.activeStroke = null
    overlay.strokeStartPt = null
    overlay.activeShapeDraft = null
    overlay.shapeStartPt = null
    overlay.laserDrawing = false
    overlay.draggingItemIds = []
    overlay.dragStartBounds = null
    overlay.dragStartSnapshots = []
    overlay.dragAppliedDx = 0
    overlay.dragAppliedDy = 0
    overlay.resizingItem = false
    overlay.resizingHandle = ""
    overlay.resizePrevSnapshot = null
    overlay.marqueeActive = false
    overlay.hoveredItemId = ""
    overlay.hoveredHandle = ""
    overlay.activeSnapGuides = []
    overlay.activeSnapAnchor = null
    if (overlay.service) overlay.service.endEraseBatch()
  }

  onActiveBoardIdChanged: {
    if (overlay.editingItemId !== "") {
      overlay.editingItemId = ""
      overlay.editingPrevSnapshot = null
      overlay.editingIsNew = false
      inlineTextEdit.focus = false
    }
    overlay.resetInteractionState()
  }

  onToolUsesColorChanged: {
    if (!overlay.toolUsesColor) overlay.colorPickerOpen = false
  }

  Connections {
    target: Commons.Color
    function onForegroundChanged() {
      if (overlay.whiteboardActive) gridCanvas.requestPaint()
    }
  }

  function syncBoardImages() {
    if (!overlay.whiteboardActive) return
    var list = overlay.service ? overlay.service.boardItems : []
    var assetsRoot = overlay.service ? overlay.service.assetsDir : ""
    var imgs = []
    if (Array.isArray(list)) {
      for (var i = 0; i < list.length; i++) {
        var it = list[i]
        if (it && it.kind === "image" && (assetsRoot ? Model.isSafeAssetPath(it.path, assetsRoot) : Model.isSafeImagePath(it.path))) {
          imgs.push(it)
        }
      }
    }

    var sameOrder = (imgs.length === boardImagesModel.count)
    if (sameOrder) {
      for (var k = 0; k < imgs.length; k++) {
        var existing = boardImagesModel.get(k)
        var kid = String(imgs[k].id || "")
        if (!existing || existing.imgId !== kid || existing.imgPath !== String(imgs[k].path)) {
          sameOrder = false
          break
        }
      }
    }

    if (sameOrder) {
      for (var u = 0; u < imgs.length; u++) {
        var src = imgs[u]
        var cur = boardImagesModel.get(u)
        var nw = Math.max(1, Number(src.naturalW) || Number(src.w) || 480)
        var nh = Math.max(1, Number(src.naturalH) || Number(src.h) || 320)
        if (cur.imgX !== src.x) boardImagesModel.setProperty(u, "imgX", src.x)
        if (cur.imgY !== src.y) boardImagesModel.setProperty(u, "imgY", src.y)
        if (cur.imgW !== src.w) boardImagesModel.setProperty(u, "imgW", src.w)
        if (cur.imgH !== src.h) boardImagesModel.setProperty(u, "imgH", src.h)
        if (cur.natW !== nw) boardImagesModel.setProperty(u, "natW", nw)
        if (cur.natH !== nh) boardImagesModel.setProperty(u, "natH", nh)
      }
      return
    }

    boardImagesModel.clear()
    for (var j = 0; j < imgs.length; j++) {
      var m = imgs[j]
      boardImagesModel.append({
        imgId: String(m.id || ""),
        imgPath: String(m.path),
        imgX: Number(m.x) || 0,
        imgY: Number(m.y) || 0,
        imgW: Math.max(Model.IMAGE_MIN_SIZE, Number(m.w) || 200),
        imgH: Math.max(Model.IMAGE_MIN_SIZE, Number(m.h) || 150),
        natW: Math.max(1, Number(m.naturalW) || Number(m.w) || 480),
        natH: Math.max(1, Number(m.naturalH) || Number(m.h) || 320),
        isSvg: /\.svg$/i.test(String(m.path))
      })
    }
  }

  function beginInlineEdit(itemId, isNew) {
    if (!overlay.service || !itemId) return
    var target = overlay.service.findItemById(itemId)
    if (!overlay.isEditableItem(target)) return
    overlay.resetInteractionState()
    overlay.closePopovers()
    overlay.editingItemId = itemId
    overlay.editingPrevSnapshot = Model.cloneItem(target)
    overlay.editingIsNew = isNew === true
    overlay.editingOnBoard = overlay.whiteboardActive
    inlineTextEdit.text = String(target.text || "")
    Qt.callLater(function() {
      inlineTextEdit.forceActiveFocus()
      inlineTextEdit.cursorPosition = inlineTextEdit.length
    })
    framesCanvas.requestPaint()
    boardItemsCanvas.requestPaint()
  }

  function finishInlineEdit() {
    if (overlay.editingItemId === "" || !overlay.service) return
    var id = overlay.editingItemId
    var prev = overlay.editingPrevSnapshot
    var isNew = overlay.editingIsNew
    var wasBoard = overlay.editingOnBoard
    var rawText = Model.sanitizeTextPreservingNewlines(inlineTextEdit.text, Model.MAX_TEXT_LEN)
    var trimmed = rawText.replace(/\s+$/, "")

    overlay.editingItemId = ""
    overlay.editingPrevSnapshot = null
    overlay.editingIsNew = false
    inlineTextEdit.focus = false

    // Rebase onto the live item in the original layer so color/fill tweaks made during edit are preserved
    var liveList = wasBoard ? overlay.service.boardItems : overlay.service.screenItems
    var liveItem = null
    if (Array.isArray(liveList)) {
      for (var li = liveList.length - 1; li >= 0; li--) {
        if (liveList[li] && liveList[li].id === id) {
          liveItem = liveList[li]
          break
        }
      }
    }
    var baseItem = liveItem ? Model.cloneItem(liveItem) : prev
    if (baseItem) {
      if (baseItem.kind === "text" && trimmed === "") {
        overlay.service.deleteItemById(id, !isNew, wasBoard)
      } else if (trimmed !== String(baseItem.text || "")) {
        var next = Model.cloneItem(baseItem)
        next.text = trimmed
        if (isNew) {
          overlay.service.replaceItemLive(id, next, wasBoard)
          if (wasBoard) overlay.service.scheduleBoardSave()
        } else {
          overlay.service.commitItemUpdate(id, baseItem, next, wasBoard)
        }
      }
    }
    framesCanvas.requestPaint()
    boardItemsCanvas.requestPaint()
    overlay.refocusKeys()
  }

  function hitResizeHandle(item, wx, wy) {
    if (!item) return ""
    var r = 12 / overlay.boardZoom
    var rSq = r * r
    if (item.kind === "shape" && Model.isConnectorShape(item.shape)) {
      var d2x = wx - item.x2
      var d2y = wy - item.y2
      if (d2x * d2x + d2y * d2y <= rSq) return "end"
      var d1x = wx - item.x1
      var d1y = wy - item.y1
      if (d1x * d1x + d1y * d1y <= rSq) return "start"
      return ""
    }
    if (item.kind !== "sticky" && item.kind !== "shape" && item.kind !== "image") return ""
    var b = Model.itemBounds(item)
    var pad = 4 / overlay.boardZoom
    var x = b.minX - pad
    var y = b.minY - pad
    var w = (b.maxX - b.minX) + pad * 2
    var h = (b.maxY - b.minY) + pad * 2
    var corners = [
      { id: "tl", cx: x, cy: y },
      { id: "tr", cx: x + w, cy: y },
      { id: "bl", cx: x, cy: y + h },
      { id: "br", cx: x + w, cy: y + h }
    ]
    for (var i = 0; i < corners.length; i++) {
      var dx = wx - corners[i].cx
      var dy = wy - corners[i].cy
      if ((dx * dx + dy * dy) <= rSq) return corners[i].id
    }
    return ""
  }

  function findTopItemAt(wx, wy) {
    if (!overlay.service) return null
    var list = overlay.service.activeItems
    if (!Array.isArray(list)) return null
    var tol = Math.max(6, 10 / (overlay.whiteboardActive ? overlay.boardZoom : 1.0))
    // Pass 1: non-frame items top-down so objects inside frames are always selected first
    for (var i = list.length - 1; i >= 0; i--) {
      var it = list[i]
      if (!it || (it.kind === "shape" && it.shape === "frame")) continue
      if (Model.itemHitTest(it, wx, wy, tol)) return it
    }
    // Pass 2: frames top-down
    for (var f = list.length - 1; f >= 0; f--) {
      var fr = list[f]
      if (!fr || fr.kind !== "shape" || fr.shape !== "frame") continue
      if (Model.itemHitTest(fr, wx, wy, tol)) return fr
    }
    return null
  }

  function tr(key, fallback) {
    return overlay.catalog ? overlay.catalog.t(key) : fallback
  }

  screen: overlay.pinnedScreen
  visible: !!overlay.service && (overlay.service.overlayOpen || overlay.service.overlayClosing) && !overlay.service.sessionLocked && !overlay.service.pickingFile && !!overlay.pinnedScreen
  color: "transparent"
  surfaceFormat.opaque: false
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "omarchy-teach-overlay"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: (overlay.passThrough || overlay.overlayClosing) ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  Region {
    id: noInputRegion
  }
  Region {
    id: toolbarMask
    item: toolbar
  }
  mask: overlay.overlayClosing ? noInputRegion : (overlay.passThrough ? toolbarMask : null)

  function repaintActiveCanvases() {
    if (overlay.whiteboardActive) {
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    } else if (!overlay.overlayClosing) {
      screenItemsCanvas.requestPaint()
    }
  }

  onServiceChanged: {
    overlay.syncViewport()
    overlay.syncBoardImages()
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    } else if (!overlay.overlayClosing) {
      screenItemsCanvas.requestPaint()
    }
  }
  onCanvasRevisionChanged: {
    if (overlay.whiteboardActive) {
      overlay.syncBoardImages()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    } else if (!overlay.overlayClosing) {
      screenItemsCanvas.requestPaint()
    }
  }
  onBoardZoomChanged: {
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
      liveCanvas.requestPaint()
    }
  }
  onBoardPanXChanged: {
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
      liveCanvas.requestPaint()
    }
  }
  onBoardPanYChanged: {
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
      liveCanvas.requestPaint()
    }
  }
  onWhiteboardActiveChanged: {
    overlay.resetInteractionState()
    if (!overlay.whiteboardActive) {
      var wasActive = overlay.prevWhiteboardActive
      overlay.prevWhiteboardActive = false
      overlay.resetPanState()
      overlay.shapePickerOpen = false
      overlay.boardsPopoverOpen = false
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      if (!overlay.overlayClosing) screenItemsCanvas.requestPaint()
      if (wasActive && Commons.Style.duration(260) > 0) {
        boardStage.exitActive = true
        boardStage.opacity = 1.0
        boardStage.scale = 1.0
        boardStage.y = 0
        boardStage.exitRadius = 0
        boardExitAnim.restart()
        boardHud.exitActive = true
        boardHud.opacity = 1.0
        boardHud.scale = 1.0
        boardHud.exitOffsetY = 0
        hudExitAnim.restart()
      } else {
        boardExitAnim.stop()
        hudExitAnim.stop()
        boardStage.exitActive = false
        boardHud.exitActive = false
        boardImagesModel.clear()
      }
    } else {
      overlay.prevWhiteboardActive = true
      boardExitAnim.stop()
      hudExitAnim.stop()
      boardStage.exitActive = false
      boardStage.opacity = 1.0
      boardStage.scale = 1.0
      boardStage.y = 0
      boardStage.exitRadius = 0
      boardHud.exitActive = false
      boardHud.opacity = 1.0
      boardHud.scale = 1.0
      boardHud.exitOffsetY = 0
      overlay.syncBoardImages()
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    }
    liveCanvas.requestPaint()
    Qt.callLater(overlay.syncCursorShape)
  }
  onBoardThemeChanged: {
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
      liveCanvas.requestPaint()
    }
  }
  onBoardGridChanged: if (overlay.whiteboardActive) gridCanvas.requestPaint()
  onActiveToolChanged: {
    overlay.resetInteractionState()
    if (overlay.editingItemId !== "") overlay.finishInlineEdit()
    if (!overlay.toolUsesColor) overlay.colorPickerOpen = false
    if (overlay.activeTool !== "shape") overlay.shapePickerOpen = false
    liveCanvas.requestPaint()
    Qt.callLater(overlay.syncCursorShape)
    overlay.refocusKeys()
  }
  onPassThroughChanged: {
    if (overlay.passThrough) {
      overlay.closePopovers()
      overlay.resetCtrlState()
      overlay.resetPanState()
    }
    overlay.refocusKeys()
  }
  onOverlayClosingChanged: {
    if (overlay.overlayClosing) {
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      overlay.resetInteractionState()
      overlay.laserPoints = []
      overlay.closePopovers()
      overlay.resetCtrlState()
      overlay.resetPanState()
      liveCanvas.requestPaint()
      if (Commons.Style.duration(200) > 0) {
        toolbar.opacity = 1.0
        toolbar.scale = 1.0
        toolbar.exitOffsetY = 0
        toolbarExitAnim.restart()
      }
    } else if (overlay.visible && overlay.service && overlay.service.overlayOpen) {
      toolbarExitAnim.stop()
      toolbar.opacity = 1.0
      toolbar.scale = 1.0
      toolbar.exitOffsetY = 0
      overlay.syncBoardImages()
      if (overlay.whiteboardActive) {
        gridCanvas.requestPaint()
        framesCanvas.requestPaint()
        boardItemsCanvas.requestPaint()
      } else {
        screenItemsCanvas.requestPaint()
      }
      overlay.refocusKeys()
    } else {
      toolbarExitAnim.stop()
      toolbar.opacity = 1.0
      toolbar.scale = 1.0
      toolbar.exitOffsetY = 0
    }
  }
  onVisibleChanged: {
    if (!visible) {
      if (overlay.service && overlay.service.pickingFile) {
        overlay.resetCtrlState()
        overlay.resetPanState()
        return
      }
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      overlay.resetInteractionState()
      overlay.closePopovers()
      overlay.resetCtrlState()
      overlay.resetPanState()
    } else {
      if (overlay.whiteboardActive) {
        overlay.syncBoardImages()
        gridCanvas.requestPaint()
        framesCanvas.requestPaint()
        boardItemsCanvas.requestPaint()
      } else if (!overlay.overlayClosing) {
        screenItemsCanvas.requestPaint()
      }
      overlay.refocusKeys()
    }
  }
  onEffectiveCursorXChanged: if (spotlightCanvas.visible) spotlightCanvas.requestPaint()
  onEffectiveCursorYChanged: if (spotlightCanvas.visible) spotlightCanvas.requestPaint()
  onAnimatedSpotlightRadiusChanged: if (spotlightCanvas.visible) spotlightCanvas.requestPaint()
  onSpotlightFadeChanged: spotlightCanvas.requestPaint()
  onWidthChanged: {
    overlay.clampToolbar()
    overlay.syncViewport()
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    } else if (!overlay.overlayClosing) {
      screenItemsCanvas.requestPaint()
    }
    if (spotlightCanvas.visible) spotlightCanvas.requestPaint()
  }
  onHeightChanged: {
    overlay.clampToolbar()
    overlay.syncViewport()
    if (overlay.whiteboardActive) {
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    } else if (!overlay.overlayClosing) {
      screenItemsCanvas.requestPaint()
    }
    if (spotlightCanvas.visible) spotlightCanvas.requestPaint()
  }

  Component.onCompleted: {
    overlay.pinnedScreen = overlay.resolveTargetScreen()
    overlay.clampToolbar()
    overlay.syncViewport()
    if (overlay.whiteboardActive) {
      overlay.syncBoardImages()
      gridCanvas.requestPaint()
      framesCanvas.requestPaint()
      boardItemsCanvas.requestPaint()
    } else if (!overlay.overlayClosing) {
      screenItemsCanvas.requestPaint()
    }
    overlay.refocusKeys()
  }

  Connections {
    target: Quickshell
    function onScreensChanged() {
      var screens = Quickshell.screens
      if (overlay.pinnedScreen && screens.indexOf(overlay.pinnedScreen) !== -1 && overlay.isRealScreen(overlay.pinnedScreen)) {
        return
      }
      overlay.pinnedScreen = overlay.resolveTargetScreen()
    }
  }

  Timer {
    id: laserTimer
    interval: 16
    repeat: true
    running: overlay.laserPoints.length > 0
    onTriggered: {
      var now = Date.now()
      var next = Model.pruneLaserPoints(overlay.laserPoints, now)
      overlay.laserPoints = next
      liveCanvas.requestPaint()
    }
  }

  Timer {
    id: ctrlGraceTimer
    interval: 75
    repeat: false
    onTriggered: {
      if (overlay.ctrlPressed) overlay.ctrlHoldReady = true
    }
  }

  HoverHandler {
    onPointChanged: {
      overlay.cursorX = point.position.x
      overlay.cursorY = point.position.y
      overlay.hasPointerPos = true
    }
  }

  // Layer 0.5: Screen-annotation strokes (revealed cleanly beneath whiteboard exit)
  Canvas {
    id: screenItemsCanvas
    anchors.fill: parent
    antialiasing: true
    visible: !overlay.whiteboardActive && !overlay.overlayClosing
    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (!overlay.service || overlay.whiteboardActive || overlay.overlayClosing) return
      var list = overlay.service.screenItems
      if (!Array.isArray(list) || list.length === 0) return
      // Pass 1: Highlighter strokes beneath pen strokes
      for (var i = 0; i < list.length; i++) {
        var hItem = list[i]
        if (!hItem || hItem.kind !== "stroke" || hItem.tool !== "highlighter") continue
        Model.drawStroke(ctx, hItem, false)
      }
      // Pass 2: Pen strokes & any other screen items
      for (var p = 0; p < list.length; p++) {
        var pItem = list[p]
        if (!pItem || (pItem.kind === "stroke" && pItem.tool === "highlighter")) continue
        Model.drawItem(ctx, pItem, false)
      }
    }
  }

  ListModel {
    id: boardImagesModel
  }

  // Layers 1–3: Cohesive whiteboard sheet (choreographed scale, slide, radius & fade exit)
  Item {
    id: boardStage
    property bool exitActive: false
    property real exitRadius: 0
    x: 0
    y: 0
    width: overlay.width
    height: overlay.height
    transformOrigin: Item.Center
    opacity: 1.0
    scale: 1.0
    visible: overlay.whiteboardActive || boardStage.exitActive

    ParallelAnimation {
      id: boardExitAnim
      NumberAnimation {
        target: boardStage
        property: "scale"
        to: 0.88
        duration: Commons.Style.duration(260)
        easing.type: Easing.OutQuart
      }
      NumberAnimation {
        target: boardStage
        property: "y"
        to: Math.round(Math.max(Commons.Style.space(36), overlay.height * 0.055))
        duration: Commons.Style.duration(260)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: boardStage
        property: "exitRadius"
        to: Commons.Style.space(22)
        duration: Commons.Style.duration(160)
        easing.type: Easing.OutCubic
      }
      SequentialAnimation {
        PauseAnimation {
          duration: Commons.Style.duration(40)
        }
        NumberAnimation {
          target: boardStage
          property: "opacity"
          to: 0.0
          duration: Commons.Style.duration(220)
          easing.type: Easing.OutQuad
        }
      }
      onFinished: {
        if (!overlay.whiteboardActive) {
          boardStage.exitActive = false
          boardImagesModel.clear()
        }
      }
    }

    // Layer 1: Whiteboard backdrop
    Rectangle {
      id: boardBackdrop
      anchors.fill: parent
      color: overlay.boardTheme === "light" ? "#F8F9FA" : "#111318"
      radius: Math.round(boardStage.exitRadius)
      border.width: boardStage.exitActive ? 1 : 0
      border.color: overlay.boardTheme === "light"
        ? "rgba(24, 27, 34, 0.16)"
        : "rgba(248, 250, 252, 0.18)"
    }

    // Layer 2: Adaptive infinite 4-quadrant dot grid
    Canvas {
      id: gridCanvas
      anchors.fill: parent
      antialiasing: true
      visible: overlay.boardGrid
      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if ((!overlay.whiteboardActive && !boardStage.exitActive) || !overlay.boardGrid || width <= 0 || height <= 0) return
        var z = overlay.boardZoom
        var px = overlay.boardPanX
        var py = overlay.boardPanY
        var step = Model.adaptiveGridStep(Commons.Style.space(28), z)
        var minX = Math.floor((-px) / z / step) * step - step
        var minY = Math.floor((-py) / z / step) * step - step
        var maxX = (-px + width) / z + step
        var maxY = (-py + height) / z + step
        var dotRadius = Math.max(0.55, 1.35 / Math.sqrt(z))

        ctx.save()
        ctx.translate(px, py)
        ctx.scale(z, z)
        ctx.fillStyle = overlay.boardTheme === "light"
          ? "rgba(24, 27, 34, 0.16)"
          : "rgba(248, 250, 252, 0.16)"
        for (var y = minY; y <= maxY; y += step) {
          for (var x = minX; x <= maxX; x += step) {
            ctx.beginPath()
            ctx.arc(x, y, dotRadius, 0, Math.PI * 2)
            ctx.fill()
          }
        }
        ctx.restore()
      }
    }

    // Layer 2.2: Miro Frames beneath images & ink annotations
    Canvas {
      id: framesCanvas
      anchors.fill: parent
      antialiasing: true
      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if (!overlay.service || (!overlay.whiteboardActive && !boardStage.exitActive)) return
        var list = overlay.service.boardItems
        if (!Array.isArray(list) || list.length === 0) return
        var onLight = overlay.boardTheme === "light"
        var z = overlay.boardZoom
        var px = overlay.boardPanX
        var py = overlay.boardPanY
        var viewPad = 48 / z
        var viewBounds = {
          minX: (-px) / z - viewPad,
          minY: (-py) / z - viewPad,
          maxX: (-px + width) / z + viewPad,
          maxY: (-py + height) / z + viewPad
        }
        ctx.save()
        ctx.translate(px, py)
        ctx.scale(z, z)
        for (var i = 0; i < list.length; i++) {
          var fr = list[i]
          if (!fr || fr.kind !== "shape" || fr.shape !== "frame") continue
          if (!Model.rectIntersects(Model.itemBounds(fr), viewBounds)) continue
          if (fr.id === overlay.editingItemId) {
            var blankFrame = Model.cloneItem(fr)
            if (blankFrame) {
              blankFrame.text = " "
              Model.drawShape(ctx, blankFrame, onLight)
            }
          } else {
            Model.drawShape(ctx, fr, onLight)
          }
        }
        ctx.restore()
      }
    }

    // Layer 2.5: Lossless GPU-composited native Images (diff-synced ListModel prevents texture reloads)
    Item {
      id: imageLayer
      anchors.fill: parent
      clip: true

      Repeater {
        model: boardImagesModel

        Item {
          id: imgDelegate
          required property string imgId
          required property string imgPath
          required property real imgX
          required property real imgY
          required property real imgW
          required property real imgH
          required property real natW
          required property real natH
          required property bool isSvg

          x: imgDelegate.imgX * overlay.boardZoom + overlay.boardPanX
          y: imgDelegate.imgY * overlay.boardZoom + overlay.boardPanY
          width: Math.max(1, imgDelegate.imgW * overlay.boardZoom)
          height: Math.max(1, imgDelegate.imgH * overlay.boardZoom)
          visible: (overlay.whiteboardActive || boardStage.exitActive)
            && x + width >= -40 && x <= overlay.width + 40
            && y + height >= -40 && y <= overlay.height + 40

          Rectangle {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: -3
            color: overlay.boardTheme === "light" ? "rgba(0, 0, 0, 0.12)" : "rgba(0, 0, 0, 0.32)"
          }

          Image {
            anchors.fill: parent
            source: Commons.Util.fileUrl(imgDelegate.imgPath)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            cache: true
            asynchronous: true
            Component.onCompleted: {
              var maxTex = imgDelegate.isSvg ? 2400 : 3072
              var tw = Math.min(maxTex, Math.max(imgDelegate.isSvg ? 1024 : 64, Math.round(imgDelegate.natW * (imgDelegate.isSvg ? 2 : 1))))
              var th = Math.min(maxTex, Math.max(imgDelegate.isSvg ? 1024 : 64, Math.round(imgDelegate.natH * (imgDelegate.isSvg ? 2 : 1))))
              sourceSize = Qt.size(tw, th)
            }
          }

          Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: overlay.boardTheme === "light" ? "rgba(24, 27, 34, 0.14)" : "rgba(248, 250, 252, 0.16)"
          }
        }
      }
    }

    // Layer 3: Viewport-culled Miro items & strokes in Z-order
    Canvas {
      id: boardItemsCanvas
      anchors.fill: parent
      antialiasing: true
      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if (!overlay.service || (!overlay.whiteboardActive && !boardStage.exitActive)) return
        var list = overlay.service.boardItems
        if (!Array.isArray(list) || list.length === 0) return
        var onLight = overlay.boardTheme === "light"
        var z = overlay.boardZoom
        var px = overlay.boardPanX
        var py = overlay.boardPanY
        var viewPad = 40 / z
        var viewBounds = {
          minX: (-px) / z - viewPad,
          minY: (-py) / z - viewPad,
          maxX: (-px + width) / z + viewPad,
          maxY: (-py + height) / z + viewPad
        }

        ctx.save()
        ctx.translate(px, py)
        ctx.scale(z, z)

        // Pass 1: Highlighter strokes beneath shapes, stickies, and pen ink
        for (var i = 0; i < list.length; i++) {
          var hItem = list[i]
          if (!hItem || hItem.kind !== "stroke" || hItem.tool !== "highlighter") continue
          if (!Model.rectIntersects(Model.itemBounds(hItem), viewBounds)) continue
          Model.drawStroke(ctx, hItem, onLight)
        }

        // Pass 2: Non-frame Shapes & Sticky notes
        for (var s = 0; s < list.length; s++) {
          var sItem = list[s]
          if (!sItem || (sItem.kind !== "shape" && sItem.kind !== "sticky")) continue
          if (sItem.kind === "shape" && sItem.shape === "frame") continue
          if (!Model.rectIntersects(Model.itemBounds(sItem), viewBounds)) continue
          if (sItem.id === overlay.editingItemId && (sItem.kind === "sticky" || (sItem.kind === "shape" && !Model.isConnectorShape(sItem.shape)))) {
            var blankObj = Model.cloneItem(sItem)
            if (blankObj) {
              blankObj.text = ""
              Model.drawItem(ctx, blankObj, onLight)
            }
          } else {
            Model.drawItem(ctx, sItem, onLight)
          }
        }

        // Pass 3: Pen strokes & Vector text
        for (var p = 0; p < list.length; p++) {
          var pItem = list[p]
          if (!pItem || pItem.kind === "image" || pItem.kind === "shape" || pItem.kind === "sticky") continue
          if (pItem.kind === "stroke" && pItem.tool === "highlighter") continue
          if (pItem.kind === "text" && pItem.id === overlay.editingItemId) continue
          if (!Model.rectIntersects(Model.itemBounds(pItem), viewBounds)) continue
          Model.drawItem(ctx, pItem, onLight)
        }

        // Pass 4: Hover highlight & Miro single/multi selection box
        if (overlay.whiteboardActive && overlay.editingItemId === "") {
          if (overlay.hoveredItemId !== "" && !overlay.service.isItemSelected(overlay.hoveredItemId)) {
            var hovItem = overlay.service.findItemById(overlay.hoveredItemId)
            if (hovItem) Model.drawHoverBox(ctx, hovItem, z)
          }
          var selIds = overlay.selectedItemIds
          if (Array.isArray(selIds) && selIds.length > 1) {
            var gBounds = Model.selectionBounds(list, selIds)
            if (gBounds) Model.drawMultiSelectionBox(ctx, gBounds, z)
          } else if (overlay.selectedItemId !== "") {
            var selected = overlay.service.findItemById(overlay.selectedItemId)
            if (selected) Model.drawSelectionBox(ctx, selected, z)
          }
        }

        ctx.restore()
      }
    }
  }

  // Layer 3.5: Mouse spotlight dim overlay
  Canvas {
    id: spotlightCanvas
    anchors.fill: parent
    antialiasing: true
    visible: overlay.spotlightFade > 0.005
    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (overlay.spotlightFade <= 0.005) return
      Model.drawSpotlight(
        ctx,
        width,
        height,
        overlay.effectiveCursorX,
        overlay.effectiveCursorY,
        overlay.animatedSpotlightRadius,
        overlay.spotlightFade,
        overlay.service ? overlay.service.spotlightDim : Model.SPOTLIGHT_DEFAULT_DIM
      )
    }
  }

  // Layer 4: Active stroke/shape draft, fading laser trail, and custom tool cursors
  Canvas {
    id: liveCanvas
    anchors.fill: parent
    antialiasing: true
    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (!overlay.service) return
      var onLight = overlay.onLightSurface

      if (overlay.activeStroke || overlay.activeShapeDraft || overlay.marqueeActive
          || overlay.activeSnapGuides.length > 0 || overlay.activeSnapAnchor) {
        ctx.save()
        if (overlay.whiteboardActive) {
          ctx.translate(overlay.boardPanX, overlay.boardPanY)
          ctx.scale(overlay.boardZoom, overlay.boardZoom)
        }
        if (overlay.activeSnapGuides.length > 0) {
          Model.drawSnapGuides(ctx, overlay.activeSnapGuides, overlay.boardZoom)
        }
        if (overlay.activeStroke) Model.drawStroke(ctx, overlay.activeStroke, onLight)
        if (overlay.activeShapeDraft) Model.drawShape(ctx, overlay.activeShapeDraft, onLight)
        if (overlay.activeSnapAnchor) {
          Model.drawAnchorDot(ctx, overlay.activeSnapAnchor, overlay.boardZoom)
        }
        if (overlay.marqueeActive) {
          Model.drawMarqueeBox(ctx, overlay.marqueeStartWX, overlay.marqueeStartWY, overlay.marqueeCurWX, overlay.marqueeCurWY, overlay.boardZoom)
        }
        ctx.restore()
      }

      if (overlay.laserPoints.length > 0 || (overlay.activeTool === "laser" && overlay.cursorInside && !overlay.passThrough)) {
        var laserHex = Model.resolveColorHex(overlay.service.laserColor, onLight)
        Model.drawLaser(
          ctx,
          overlay.laserPoints,
          Date.now(),
          laserHex,
          overlay.cursorX,
          overlay.cursorY,
          overlay.activeTool === "laser" && overlay.cursorInside && !overlay.passThrough,
          overlay.laserDrawing
        )
      }

      if (overlay.activeTool === "eraser" && overlay.cursorInside && !overlay.passThrough) {
        var r = overlay.eraserRadius
        ctx.save()
        ctx.beginPath()
        ctx.arc(overlay.cursorX, overlay.cursorY, r, 0, Math.PI * 2)
        ctx.fillStyle = onLight ? "rgba(24, 27, 34, 0.08)" : "rgba(248, 250, 252, 0.10)"
        ctx.fill()
        ctx.lineWidth = 1.5
        ctx.strokeStyle = onLight ? "rgba(24, 27, 34, 0.65)" : "rgba(248, 250, 252, 0.80)"
        ctx.stroke()
        ctx.restore()
      }
    }
  }

  // Layer 5: Drawing / Miro navigation input surface
  MouseArea {
    id: drawArea
    anchors.fill: parent
    enabled: !overlay.passThrough && !overlay.overlayClosing
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.CrossCursor

    onEntered: {
      overlay.cursorInside = true
      if (overlay.activeTool === "laser" || overlay.activeTool === "eraser") liveCanvas.requestPaint()
    }

    onExited: {
      overlay.cursorInside = false
      if (overlay.hoveredItemId !== "" || overlay.hoveredHandle !== "") {
        overlay.hoveredItemId = ""
        overlay.hoveredHandle = ""
        boardItemsCanvas.requestPaint()
      }
      if (overlay.activeTool === "laser" || overlay.activeTool === "eraser") liveCanvas.requestPaint()
    }

    onDoubleClicked: function(mouse) {
      if (!overlay.service || !overlay.whiteboardActive || mouse.button !== Qt.LeftButton) return
      if (overlay.activeTool !== "cursor") return
      var wp = overlay.boardPoint(mouse.x, mouse.y)
      var hit = overlay.findTopItemAt(wp.x, wp.y)
      if (overlay.isEditableItem(hit)) {
        overlay.service.selectItem(hit.id)
        overlay.beginInlineEdit(hit.id, false)
      }
    }

    onPressed: function(mouse) {
      if (!overlay.service) return
      if (overlay.editingItemId !== "") {
        overlay.finishInlineEdit()
        return
      }
      if (overlay.colorPickerOpen || overlay.shapePickerOpen || overlay.boardsPopoverOpen) {
        overlay.closePopovers()
        overlay.refocusKeys()
        return
      }
      keyCatcher.forceActiveFocus()
      overlay.cursorX = mouse.x
      overlay.cursorY = mouse.y
      overlay.cursorInside = true
      overlay.hasPointerPos = true

      // Pan infinite board with Right-drag, Middle-drag, or Space+Left-drag
      if (overlay.whiteboardActive
          && (mouse.button === Qt.RightButton || mouse.button === Qt.MiddleButton || overlay.spacePressed)) {
        overlay.panningBoard = true
        overlay.panLastX = mouse.x
        overlay.panLastY = mouse.y
        return
      }

      if (mouse.button !== Qt.LeftButton) return

      var tool = overlay.service.activeTool
      var wp = overlay.boardPoint(mouse.x, mouse.y)
      var z = overlay.whiteboardActive ? overlay.boardZoom : 1.0

      if (overlay.whiteboardActive && tool === "cursor") {
        var shiftDown = (mouse.modifiers & Qt.ShiftModifier) !== 0
        // Check 4-corner resize / endpoint handle on single selection first
        if (!shiftDown && overlay.selectedItemIds.length === 1 && overlay.selectedItemId !== "") {
          var sel = overlay.service.findItemById(overlay.selectedItemId)
          var handle = sel ? overlay.hitResizeHandle(sel, wp.x, wp.y) : ""
          if (handle !== "") {
            overlay.resizingItem = true
            overlay.resizingHandle = handle
            overlay.resizePrevSnapshot = Model.cloneItem(sel)
            return
          }
        }
        var hit = overlay.findTopItemAt(wp.x, wp.y)
        if (hit) {
          if (shiftDown) {
            overlay.service.toggleSelectItem(hit.id)
            return
          }
          if (!overlay.service.isItemSelected(hit.id)) {
            overlay.service.selectItem(hit.id)
          }
          var dragIds = overlay.service.selectedItemIds.slice()
          var startSnaps = []
          for (var ds = 0; ds < dragIds.length; ds++) {
            var dItem = overlay.service.findItemById(dragIds[ds])
            if (dItem) startSnaps.push(Model.cloneItem(dItem))
          }
          overlay.draggingItemIds = dragIds
          overlay.dragStartSnapshots = startSnaps
          overlay.dragStartBounds = Model.selectionBounds(overlay.service.boardItems, dragIds)
          overlay.dragStartWX = wp.x
          overlay.dragStartWY = wp.y
          overlay.dragAppliedDx = 0
          overlay.dragAppliedDy = 0
          overlay.activeSnapGuides = []
        } else {
          if (!shiftDown) overlay.service.clearSelection()
          overlay.marqueeActive = true
          overlay.marqueeStartWX = wp.x
          overlay.marqueeStartWY = wp.y
          overlay.marqueeCurWX = wp.x
          overlay.marqueeCurWY = wp.y
          liveCanvas.requestPaint()
        }
        return
      }

      if (overlay.whiteboardActive && tool === "sticky") {
        var stickyId = overlay.service.createStickyAt(wp.x, wp.y)
        overlay.service.setTool("cursor")
        overlay.service.selectItem(stickyId)
        overlay.beginInlineEdit(stickyId, true)
        return
      }

      if (overlay.whiteboardActive && tool === "text") {
        var textId = overlay.service.createTextAt(wp.x, wp.y)
        overlay.service.setTool("cursor")
        overlay.service.selectItem(textId)
        overlay.beginInlineEdit(textId, true)
        return
      }

      if (overlay.whiteboardActive && tool === "shape") {
        var sp = wp
        if (Model.isConnectorShape(overlay.activeShape) && !(mouse.modifiers & Qt.AltModifier)) {
          var startAnchor = Model.findNearestAnchor(overlay.service.boardItems, "", wp.x, wp.y, 16 / z)
          if (startAnchor) {
            sp = { x: startAnchor.x, y: startAnchor.y }
            overlay.activeSnapAnchor = startAnchor
          } else {
            overlay.activeSnapAnchor = null
          }
        } else {
          overlay.activeSnapAnchor = null
        }
        overlay.shapeStartPt = sp
        overlay.activeShapeDraft = {
          kind: "shape",
          shape: overlay.activeShape,
          colorId: overlay.service.activeColorId,
          fillMode: overlay.service.activeShapeFill,
          width: Math.max(1.5, overlay.service.activeToolWidth / z),
          x1: sp.x,
          y1: sp.y,
          x2: sp.x,
          y2: sp.y,
          text: ""
        }
        liveCanvas.requestPaint()
        return
      }

      if (tool === "pen" || tool === "highlighter") {
        overlay.strokeStartPt = wp
        overlay.activeStroke = {
          kind: "stroke",
          tool: tool,
          colorId: overlay.service.activeColorId,
          width: Math.max(0.75, overlay.service.activeToolWidth / z),
          points: [wp]
        }
        liveCanvas.requestPaint()
      } else if (tool === "laser") {
        overlay.laserDrawing = true
        var pts = overlay.laserPoints.slice()
        pts.push({ x: mouse.x, y: mouse.y, t: Date.now(), breakBefore: true })
        overlay.laserPoints = pts
        liveCanvas.requestPaint()
      } else if (tool === "eraser") {
        overlay.service.beginEraseBatch()
        overlay.service.eraseAt(wp.x, wp.y, overlay.eraserRadius / z)
        liveCanvas.requestPaint()
      }
    }

    onPositionChanged: function(mouse) {
      overlay.cursorX = mouse.x
      overlay.cursorY = mouse.y
      overlay.cursorInside = true
      overlay.hasPointerPos = true
      if (!overlay.service) return

      if (overlay.panningBoard) {
        var pdx = mouse.x - overlay.panLastX
        var pdy = mouse.y - overlay.panLastY
        overlay.panLastX = mouse.x
        overlay.panLastY = mouse.y
        overlay.service.panBoardBy(pdx, pdy)
        return
      }

      var wp = overlay.boardPoint(mouse.x, mouse.y)
      var z = overlay.whiteboardActive ? overlay.boardZoom : 1.0

      if (overlay.marqueeActive) {
        overlay.marqueeCurWX = wp.x
        overlay.marqueeCurWY = wp.y
        liveCanvas.requestPaint()
        return
      }

      if (overlay.resizingItem && overlay.resizePrevSnapshot) {
        var prev = overlay.resizePrevSnapshot
        var shiftDown = (mouse.modifiers & Qt.ShiftModifier) !== 0
        var altDown = (mouse.modifiers & Qt.AltModifier) !== 0
        var resized = null
        if (prev.kind === "shape" && Model.isConnectorShape(prev.shape)) {
          resized = Model.cloneItem(prev)
          var anchorX = overlay.resizingHandle === "start" ? prev.x2 : prev.x1
          var anchorY = overlay.resizingHandle === "start" ? prev.y2 : prev.y1
          var ex = wp.x
          var ey = wp.y
          if (!altDown) {
            var endAnchor = Model.findNearestAnchor(overlay.service.boardItems, prev.id, ex, ey, 16 / z)
            if (endAnchor) {
              ex = endAnchor.x
              ey = endAnchor.y
              overlay.activeSnapAnchor = endAnchor
            } else {
              overlay.activeSnapAnchor = null
            }
          } else {
            overlay.activeSnapAnchor = null
          }
          if (shiftDown && !overlay.activeSnapAnchor) {
            var cdx = ex - anchorX
            var cdy = ey - anchorY
            var cang = Math.round(Math.atan2(cdy, cdx) / (Math.PI / 4)) * (Math.PI / 4)
            var cdist = Math.sqrt(cdx * cdx + cdy * cdy)
            ex = anchorX + Math.cos(cang) * cdist
            ey = anchorY + Math.sin(cang) * cdist
          }
          if (overlay.resizingHandle === "start") {
            resized.x1 = Model.round1(ex)
            resized.y1 = Model.round1(ey)
          } else {
            resized.x2 = Model.round1(ex)
            resized.y2 = Model.round1(ey)
          }
          liveCanvas.requestPaint()
        } else if (prev.kind === "image") {
          resized = Model.resizeItemFromCorner(prev, overlay.resizingHandle, wp.x, wp.y, !shiftDown)
        } else if (prev.kind === "sticky") {
          resized = Model.resizeItemFromCorner(prev, overlay.resizingHandle, wp.x, wp.y, false)
        } else {
          resized = Model.resizeItemFromCorner(prev, overlay.resizingHandle, wp.x, wp.y, shiftDown)
        }
        if (resized) overlay.service.replaceItemLive(prev.id, resized)
        return
      }

      if (overlay.draggingItemIds.length > 0) {
        var rawDx = wp.x - overlay.dragStartWX
        var rawDy = wp.y - overlay.dragStartWY
        var targetDx = rawDx
        var targetDy = rawDy
        if (overlay.dragStartBounds && !(mouse.modifiers & Qt.AltModifier)) {
          var candBounds = {
            minX: overlay.dragStartBounds.minX + rawDx,
            minY: overlay.dragStartBounds.minY + rawDy,
            maxX: overlay.dragStartBounds.maxX + rawDx,
            maxY: overlay.dragStartBounds.maxY + rawDy
          }
          var snap = Model.computeSnapGuides(overlay.service.boardItems, overlay.draggingItemIds, candBounds, 6 / z)
          targetDx = rawDx + snap.dx
          targetDy = rawDy + snap.dy
          overlay.activeSnapGuides = snap.guides
        } else {
          overlay.activeSnapGuides = []
        }
        var roundedDx = Model.round1(targetDx)
        var roundedDy = Model.round1(targetDy)
        if (roundedDx !== overlay.dragAppliedDx || roundedDy !== overlay.dragAppliedDy) {
          overlay.dragAppliedDx = roundedDx
          overlay.dragAppliedDy = roundedDy
          for (var di = 0; di < overlay.dragStartSnapshots.length; di++) {
            var snapItem = overlay.dragStartSnapshots[di]
            var movedSnap = Model.translateItem(snapItem, roundedDx, roundedDy)
            if (movedSnap) overlay.service.replaceItemLive(snapItem.id, movedSnap, true)
          }
        }
        liveCanvas.requestPaint()
        return
      }

      var tool = overlay.service.activeTool
      if (!pressed && overlay.whiteboardActive && tool === "cursor") {
        var nextHandle = ""
        if (overlay.selectedItemIds.length === 1 && overlay.selectedItemId !== "") {
          var curSel = overlay.service.findItemById(overlay.selectedItemId)
          if (curSel) nextHandle = overlay.hitResizeHandle(curSel, wp.x, wp.y)
        }
        var nextHoverId = ""
        if (nextHandle === "") {
          var hov = overlay.findTopItemAt(wp.x, wp.y)
          if (hov) nextHoverId = hov.id
        }
        if (nextHandle !== overlay.hoveredHandle || nextHoverId !== overlay.hoveredItemId) {
          overlay.hoveredHandle = nextHandle
          overlay.hoveredItemId = nextHoverId
          boardItemsCanvas.requestPaint()
        }
        return
      }
      if (pressed && overlay.whiteboardActive && tool === "shape" && overlay.activeShapeDraft && overlay.shapeStartPt) {
        var sx = overlay.shapeStartPt.x
        var sy = overlay.shapeStartPt.y
        var ex2 = wp.x
        var ey2 = wp.y
        var isConn = Model.isConnectorShape(overlay.activeShape)
        if (isConn && !(mouse.modifiers & Qt.AltModifier)) {
          var draftAnchor = Model.findNearestAnchor(overlay.service.boardItems, "", ex2, ey2, 16 / z)
          if (draftAnchor) {
            ex2 = draftAnchor.x
            ey2 = draftAnchor.y
            overlay.activeSnapAnchor = draftAnchor
          } else {
            overlay.activeSnapAnchor = null
          }
        } else {
          overlay.activeSnapAnchor = null
        }
        if ((mouse.modifiers & Qt.ShiftModifier) && !overlay.activeSnapAnchor) {
          var sdx = ex2 - sx
          var sdy = ey2 - sy
          if (!isConn) {
            var side = Math.max(Math.abs(sdx), Math.abs(sdy))
            ex2 = sx + (sdx >= 0 ? side : -side)
            ey2 = sy + (sdy >= 0 ? side : -side)
          } else {
            var ang = Math.round(Math.atan2(sdy, sdx) / (Math.PI / 4)) * (Math.PI / 4)
            var dist = Math.sqrt(sdx * sdx + sdy * sdy)
            ex2 = sx + Math.cos(ang) * dist
            ey2 = sy + Math.sin(ang) * dist
          }
        }
        overlay.activeShapeDraft = {
          kind: "shape",
          shape: overlay.activeShapeDraft.shape,
          colorId: overlay.activeShapeDraft.colorId,
          fillMode: overlay.activeShapeDraft.fillMode,
          width: overlay.activeShapeDraft.width,
          x1: sx,
          y1: sy,
          x2: ex2,
          y2: ey2,
          text: ""
        }
        liveCanvas.requestPaint()
      } else if (pressed && (tool === "pen" || tool === "highlighter") && overlay.activeStroke) {
        var current = overlay.activeStroke
        var nextPts
        if ((mouse.modifiers & Qt.ShiftModifier) && overlay.strokeStartPt) {
          nextPts = [overlay.strokeStartPt, wp]
        } else {
          var existing = current.points
          var last = existing[existing.length - 1]
          var dx = wp.x - last.x
          var dy = wp.y - last.y
          var minDist = 2.0 / z
          if (dx * dx + dy * dy < minDist * minDist) return
          if (existing.length >= Model.MAX_POINTS_PER_STROKE) return
          existing.push(wp)
          nextPts = existing
        }
        overlay.activeStroke = {
          kind: "stroke",
          tool: current.tool,
          colorId: current.colorId,
          width: current.width,
          points: nextPts
        }
        liveCanvas.requestPaint()
      } else if (tool === "laser") {
        if (overlay.laserDrawing) {
          var pts = overlay.laserPoints.slice()
          pts.push({ x: mouse.x, y: mouse.y, t: Date.now(), breakBefore: false })
          overlay.laserPoints = pts
        }
        liveCanvas.requestPaint()
      } else if (tool === "eraser") {
        if (pressed) {
          overlay.service.eraseAt(wp.x, wp.y, overlay.eraserRadius / z)
        }
        liveCanvas.requestPaint()
      }
    }

    onReleased: {
      if (overlay.panningBoard) {
        overlay.panningBoard = false
        return
      }
      if (!overlay.service) return
      if (overlay.marqueeActive) {
        var mRect = {
          minX: overlay.marqueeStartWX,
          minY: overlay.marqueeStartWY,
          maxX: overlay.marqueeCurWX,
          maxY: overlay.marqueeCurWY
        }
        overlay.marqueeActive = false
        if (Math.abs(mRect.maxX - mRect.minX) >= 4 || Math.abs(mRect.maxY - mRect.minY) >= 4) {
          var list = overlay.service.boardItems
          var matched = []
          for (var mi = 0; mi < list.length; mi++) {
            if (Model.itemIntersectsRect(list[mi], mRect)) matched.push(list[mi].id)
          }
          overlay.service.setSelectedIds(matched)
        }
        liveCanvas.requestPaint()
        return
      }
      if (overlay.resizingItem && overlay.resizePrevSnapshot) {
        var latest = overlay.service.findItemById(overlay.resizePrevSnapshot.id)
        if (latest) overlay.service.commitItemUpdate(overlay.resizePrevSnapshot.id, overlay.resizePrevSnapshot, latest)
        overlay.resizingItem = false
        overlay.resizingHandle = ""
        overlay.resizePrevSnapshot = null
        overlay.activeSnapAnchor = null
        liveCanvas.requestPaint()
        return
      }
      if (overlay.draggingItemIds.length > 0) {
        overlay.service.commitItemsMove(overlay.draggingItemIds, overlay.dragAppliedDx, overlay.dragAppliedDy)
        overlay.draggingItemIds = []
        overlay.dragStartSnapshots = []
        overlay.dragStartBounds = null
        overlay.dragAppliedDx = 0
        overlay.dragAppliedDy = 0
        overlay.activeSnapGuides = []
        liveCanvas.requestPaint()
        return
      }

      var tool = overlay.service.activeTool
      if (overlay.activeShapeDraft) {
        var doneShape = overlay.activeShapeDraft
        overlay.activeShapeDraft = null
        overlay.shapeStartPt = null
        overlay.activeSnapAnchor = null
        var sdx = doneShape.x2 - doneShape.x1
        var sdy = doneShape.y2 - doneShape.y1
        if (sdx * sdx + sdy * sdy < 36) {
          var defSz = Model.defaultShapeSize(doneShape.shape)
          var szScale = 1.0 / Math.max(0.2, overlay.boardZoom)
          var dw = defSz.w * szScale
          var dh = defSz.h * szScale
          doneShape = {
            kind: "shape",
            shape: doneShape.shape,
            colorId: doneShape.colorId,
            fillMode: doneShape.fillMode,
            width: doneShape.width,
            x1: Model.round1(doneShape.x1 - dw * 0.5),
            y1: Model.round1(doneShape.y1 - dh * 0.5),
            x2: Model.round1(doneShape.x1 + dw * 0.5),
            y2: Model.round1(doneShape.y1 + dh * 0.5),
            text: ""
          }
        }
        var newShapeId = overlay.service.commitItem(doneShape)
        if (newShapeId && !Model.isConnectorShape(doneShape.shape)) {
          overlay.service.selectItem(newShapeId)
        }
        liveCanvas.requestPaint()
      } else if ((tool === "pen" || tool === "highlighter") && overlay.activeStroke) {
        var finished = overlay.activeStroke
        overlay.activeStroke = null
        overlay.strokeStartPt = null
        overlay.service.commitStroke(finished)
        liveCanvas.requestPaint()
      } else if (tool === "laser") {
        overlay.laserDrawing = false
        liveCanvas.requestPaint()
      } else if (tool === "eraser") {
        overlay.service.endEraseBatch()
      }
    }

    onCanceled: {
      overlay.panningBoard = false
      overlay.resetInteractionState()
      liveCanvas.requestPaint()
    }

    onWheel: function(wheel) {
      if (!overlay.service) return
      // Ctrl+Scroll always resizes spotlight circle
      if (overlay.spotlightActive || overlay.ctrlPressed) {
        if (overlay.ctrlPressed && !overlay.ctrlHoldReady) {
          ctrlGraceTimer.stop()
          overlay.ctrlHoldReady = true
        }
        var dy = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y * 0.5 : (wheel.angleDelta.y / 120.0) * 18.0
        if (dy !== 0) overlay.service.adjustSpotlightRadius(dy)
        wheel.accepted = true
        return
      }
      // Miro-style smooth scroll zoom / Shift horizontal pan on whiteboard, or Alt+Scroll on screen
      if (overlay.whiteboardActive && (wheel.modifiers & Qt.ShiftModifier)) {
        var hDelta = wheel.pixelDelta.x !== 0 ? wheel.pixelDelta.x : (wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y * 0.45)
        if (hDelta !== 0) overlay.service.panBoardBy(hDelta, 0)
        wheel.accepted = true
        return
      }
      if (overlay.whiteboardActive || (wheel.modifiers & Qt.AltModifier)) {
        if (overlay.whiteboardActive) {
          if (wheel.pixelDelta.y !== 0) {
            var clampedPx = Math.max(-180, Math.min(180, wheel.pixelDelta.y))
            overlay.service.zoomByFactor(Math.pow(1.0022, clampedPx), wheel.x, wheel.y)
          } else if (wheel.angleDelta.y !== 0) {
            var mult = wheel.angleDelta.y > 0 ? 1.14 : (1.0 / 1.14)
            overlay.service.zoomByFactor(mult, wheel.x, wheel.y)
          }
        } else {
          var wdy = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y
          if (wdy !== 0) {
            if (wdy > 0) overlay.service.zoomIn()
            else overlay.service.zoomOut()
          }
        }
        wheel.accepted = true
      }
    }
  }

  // Layer 5.5: Inline TextEdit for sticky notes, vector text, closed shapes, and frame titles
  Rectangle {
    id: inlineEditorBox
    z: 9
    visible: overlay.editingItemId !== "" && !!overlay.editingItem
    readonly property var targetItem: overlay.editingItem
    readonly property bool isSticky: !!targetItem && targetItem.kind === "sticky"
    readonly property bool isShape: !!targetItem && targetItem.kind === "shape"
    readonly property bool isFrame: isShape && targetItem.shape === "frame"
    readonly property real sRx: isShape ? Math.min(targetItem.x1, targetItem.x2) : 0
    readonly property real sRy: isShape ? Math.min(targetItem.y1, targetItem.y2) : 0
    readonly property real sRw: isShape ? Math.max(40, Math.abs(targetItem.x2 - targetItem.x1)) : 0
    readonly property real sRh: isShape ? Math.max(32, Math.abs(targetItem.y2 - targetItem.y1)) : 0
    readonly property real pad: isSticky ? 14 * overlay.boardZoom : (isFrame ? 4 : 6)

    x: {
      if (!targetItem) return 0
      if (isFrame) return Math.round(sRx * overlay.boardZoom + overlay.boardPanX)
      if (isShape) return Math.round((sRx + sRw * 0.13) * overlay.boardZoom + overlay.boardPanX)
      return Math.round(targetItem.x * overlay.boardZoom + overlay.boardPanX + (isSticky ? 0 : -4))
    }
    y: {
      if (!targetItem) return 0
      if (isFrame) return Math.round((sRy - Model.FRAME_TITLE_H) * overlay.boardZoom + overlay.boardPanY)
      if (isShape) return Math.round((sRy + sRh * 0.13) * overlay.boardZoom + overlay.boardPanY)
      return Math.round(targetItem.y * overlay.boardZoom + overlay.boardPanY + (isSticky ? 0 : -4))
    }
    width: {
      if (!targetItem) return 0
      if (isFrame) return Math.round(Math.max(140, Math.min(sRw, 240) * overlay.boardZoom))
      if (isShape) return Math.round(Math.max(80, sRw * 0.74 * overlay.boardZoom))
      return Math.round(isSticky ? targetItem.w * overlay.boardZoom : Math.max(180, (targetItem.fontSize * 12) * overlay.boardZoom))
    }
    height: {
      if (!targetItem) return 0
      if (isFrame) return Math.round(Math.max(24, (Model.FRAME_TITLE_H - 2) * overlay.boardZoom))
      if (isShape) return Math.round(Math.max(40, sRh * 0.74 * overlay.boardZoom))
      return Math.round(isSticky ? targetItem.h * overlay.boardZoom : Math.max(44, (targetItem.fontSize * 2.5) * overlay.boardZoom))
    }
    radius: isSticky ? Math.round(8 * overlay.boardZoom) : 4
    color: isFrame ? (overlay.onLightSurface ? "#FFFFFF" : "#181C24") : "transparent"
    border.width: (isSticky || isFrame) ? 2 : 1
    border.color: Commons.Color.accent

    TextEdit {
      id: inlineTextEdit
      anchors.fill: parent
      anchors.margins: inlineEditorBox.pad
      textFormat: TextEdit.PlainText
      wrapMode: (inlineEditorBox.isFrame || (!inlineEditorBox.isSticky && !inlineEditorBox.isShape)) ? TextEdit.NoWrap : TextEdit.Wrap
      horizontalAlignment: (inlineEditorBox.isShape && !inlineEditorBox.isFrame) ? TextEdit.AlignHCenter : TextEdit.AlignLeft
      verticalAlignment: inlineEditorBox.isShape ? TextEdit.AlignVCenter : TextEdit.AlignTop
      selectByMouse: true
      color: (inlineEditorBox.isSticky || (inlineEditorBox.isShape && !inlineEditorBox.isFrame && inlineEditorBox.targetItem && inlineEditorBox.targetItem.fillMode === "solid"))
        ? "#181B22"
        : ((inlineEditorBox.isShape || inlineEditorBox.isFrame)
          ? (overlay.onLightSurface ? "#181B22" : "#F8FAFC")
          : (inlineEditorBox.targetItem ? Model.resolveColorHex(inlineEditorBox.targetItem.colorId, overlay.onLightSurface, false) : Commons.Color.foreground))
      selectionColor: Commons.Util.alpha(Commons.Color.accent, 0.30)
      selectedTextColor: color
      font.family: "sans-serif"
      font.bold: inlineEditorBox.isFrame
      font.pixelSize: Math.max(10, Math.round((inlineEditorBox.isSticky
        ? ((inlineEditorBox.targetItem && isFinite(Number(inlineEditorBox.targetItem.fontSize)) && Number(inlineEditorBox.targetItem.fontSize) >= 10) ? Number(inlineEditorBox.targetItem.fontSize) : 15)
        : (inlineEditorBox.isFrame
          ? 13
          : (inlineEditorBox.isShape
            ? ((inlineEditorBox.targetItem && isFinite(Number(inlineEditorBox.targetItem.fontSize)) && Number(inlineEditorBox.targetItem.fontSize) >= 10)
              ? Number(inlineEditorBox.targetItem.fontSize)
              : Math.max(12, Math.min(20, Math.round(Math.min(inlineEditorBox.sRw, inlineEditorBox.sRh) * 0.16))))
            : (inlineEditorBox.targetItem ? inlineEditorBox.targetItem.fontSize : 22)))) * overlay.boardZoom))

      Keys.onEscapePressed: function(event) {
        overlay.finishInlineEdit()
        event.accepted = true
      }
      Keys.onPressed: function(event) {
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            && (inlineEditorBox.isFrame || (event.modifiers & Qt.ControlModifier))) {
          overlay.finishInlineEdit()
          event.accepted = true
        }
      }
    }
  }

  // Layer 6: Keyboard shortcuts
  Item {
    id: keyCatcher
    anchors.fill: parent
    focus: !overlay.passThrough && !colorPopover.hexEditing && !boardsPopover.renaming && overlay.editingItemId === ""
    onActiveFocusChanged: {
      if (!activeFocus) {
        overlay.resetCtrlState()
        overlay.resetPanState()
      }
    }

    Keys.priority: Keys.BeforeItem
    Keys.onPressed: function(event) {
      if (!overlay.service) return
      if (colorPopover.hexEditing || boardsPopover.renaming || overlay.editingItemId !== "") return
      var mods = event.modifiers
      var ctrl = (mods & Qt.ControlModifier) !== 0
      var shift = (mods & Qt.ShiftModifier) !== 0

      if (event.key === Qt.Key_Control) {
        if (!event.isAutoRepeat && !overlay.ctrlPressed) {
          overlay.ctrlPressed = true
          overlay.ctrlHoldReady = false
          ctrlGraceTimer.restart()
        }
        event.accepted = true
      } else if (event.key === Qt.Key_Space && !ctrl) {
        if (!event.isAutoRepeat) overlay.spacePressed = true
        event.accepted = true
      } else if (event.key === Qt.Key_Escape) {
        if (overlay.colorPickerOpen || overlay.shapePickerOpen || overlay.boardsPopoverOpen) {
          overlay.closePopovers()
        } else if (overlay.selectedItemId !== "") {
          overlay.service.clearSelection()
        } else {
          overlay.service.closeOverlay()
        }
        event.accepted = true
      } else if (!ctrl && overlay.whiteboardActive && overlay.selectedItemId !== ""
          && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
        var selEnter = overlay.service.findItemById(overlay.selectedItemId)
        if (overlay.isEditableItem(selEnter)) {
          overlay.beginInlineEdit(selEnter.id, false)
          event.accepted = true
        }
      } else if (!ctrl && overlay.whiteboardActive && overlay.selectedItemIds.length > 0
          && (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)) {
        overlay.service.deleteSelectedItems()
        event.accepted = true
      } else if (!ctrl && overlay.whiteboardActive && overlay.selectedItemIds.length > 0
          && (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
        var step = shift ? 16 : 4
        var ndx = event.key === Qt.Key_Left ? -step : (event.key === Qt.Key_Right ? step : 0)
        var ndy = event.key === Qt.Key_Up ? -step : (event.key === Qt.Key_Down ? step : 0)
        overlay.service.nudgeSelected(ndx, ndy)
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_A) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        if (overlay.whiteboardActive) overlay.service.selectAllBoardItems()
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_Z) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        if (shift) overlay.service.redo()
        else overlay.service.undo()
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_Y) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        overlay.service.redo()
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_S) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        if (overlay.whiteboardActive) overlay.service.saveBoardNow()
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_V) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        var vp = overlay.boardPoint(overlay.effectiveCursorX, overlay.effectiveCursorY)
        overlay.service.pasteImageFromClipboard(vp.x, vp.y)
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_D) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        if (overlay.whiteboardActive) overlay.service.duplicateSelected()
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_BracketRight) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        if (overlay.whiteboardActive) overlay.service.bringSelectedToFront()
        event.accepted = true
      } else if (ctrl && event.key === Qt.Key_BracketLeft) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        if (overlay.whiteboardActive) overlay.service.sendSelectedToBack()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_1) {
        overlay.service.setTool("pen")
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_2) {
        overlay.service.setTool("highlighter")
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_3) {
        overlay.service.setTool("laser")
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_4) {
        overlay.service.setTool("eraser")
        event.accepted = true
      } else if (!ctrl && (event.key === Qt.Key_5 || event.key === Qt.Key_V)) {
        overlay.service.setTool("cursor")
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_N && overlay.whiteboardActive) {
        overlay.service.setTool("sticky")
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_R && overlay.whiteboardActive) {
        if (overlay.activeTool === "shape") {
          overlay.colorPickerOpen = false
          overlay.boardsPopoverOpen = false
          overlay.shapePickerOpen = !overlay.shapePickerOpen
        } else {
          overlay.service.setTool("shape")
        }
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_T && overlay.whiteboardActive) {
        overlay.service.setTool("text")
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_I && overlay.whiteboardActive) {
        overlay.closePopovers()
        overlay.service.pickImagesFromDialog()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_F && overlay.whiteboardActive) {
        overlay.service.fitBoardToContent()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_S) {
        overlay.service.toggleSpotlight()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_P) {
        if (overlay.toolUsesColor) {
          overlay.shapePickerOpen = false
          overlay.boardsPopoverOpen = false
          overlay.colorPickerOpen = !overlay.colorPickerOpen
        }
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_W) {
        overlay.service.toggleWhiteboard()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_B && overlay.service.whiteboardActive) {
        overlay.service.toggleBoardTheme()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_G && overlay.service.whiteboardActive) {
        overlay.service.toggleBoardGrid()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_M && overlay.service.whiteboardActive) {
        overlay.miniMapOpen = !overlay.miniMapOpen
        event.accepted = true
      } else if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        overlay.service.zoomIn(overlay.effectiveCursorX, overlay.effectiveCursorY)
        event.accepted = true
      } else if (event.key === Qt.Key_Minus || event.key === Qt.Key_Underscore) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        overlay.service.zoomOut(overlay.effectiveCursorX, overlay.effectiveCursorY)
        event.accepted = true
      } else if (event.key === Qt.Key_0) {
        ctrlGraceTimer.stop()
        overlay.ctrlHoldReady = false
        overlay.service.zoomReset()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_C) {
        overlay.service.clearActive()
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_BracketLeft) {
        if (overlay.whiteboardActive && overlay.activeTool === "cursor" && overlay.selectedItemIds.length > 0) {
          overlay.service.adjustSelectedFontSize(-3)
        } else {
          overlay.service.stepSize(-1)
        }
        event.accepted = true
      } else if (!ctrl && event.key === Qt.Key_BracketRight) {
        if (overlay.whiteboardActive && overlay.activeTool === "cursor" && overlay.selectedItemIds.length > 0) {
          overlay.service.adjustSelectedFontSize(3)
        } else {
          overlay.service.stepSize(1)
        }
        event.accepted = true
      }
    }
    Keys.onReleased: function(event) {
      if (event.key === Qt.Key_Control && !event.isAutoRepeat) {
        overlay.resetCtrlState()
        event.accepted = true
      } else if (event.key === Qt.Key_Space && !event.isAutoRepeat) {
        overlay.spacePressed = false
        event.accepted = true
      }
    }
  }

  // Layer 7: Minimal icon-only floating dock
  TeachToolbar {
    id: toolbar
    z: 10
    service: overlay.service
    catalog: overlay.catalog
    colorPickerOpen: overlay.colorPickerOpen
    shapePickerOpen: overlay.shapePickerOpen
    boardsPopoverOpen: overlay.boardsPopoverOpen
    property real exitOffsetY: 0
    opacity: 1.0
    scale: 1.0
    transform: Translate {
      y: toolbar.exitOffsetY
    }
    enabled: !overlay.overlayClosing

    ParallelAnimation {
      id: toolbarExitAnim
      NumberAnimation {
        target: toolbar
        property: "opacity"
        to: 0.0
        duration: Commons.Style.duration(200)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: toolbar
        property: "scale"
        to: 0.92
        duration: Commons.Style.duration(200)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: toolbar
        property: "exitOffsetY"
        to: Commons.Style.space(16)
        duration: Commons.Style.duration(200)
        easing.type: Easing.OutCubic
      }
    }
    onWidthChanged: overlay.clampToolbar()
    onHeightChanged: overlay.clampToolbar()
    onToggleColorPicker: {
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      overlay.shapePickerOpen = false
      overlay.boardsPopoverOpen = false
      overlay.colorPickerOpen = !overlay.colorPickerOpen
    }
    onToggleShapePicker: {
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      overlay.colorPickerOpen = false
      overlay.boardsPopoverOpen = false
      overlay.shapePickerOpen = !overlay.shapePickerOpen
    }
    onToggleBoardsPopover: {
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      overlay.colorPickerOpen = false
      overlay.shapePickerOpen = false
      overlay.boardsPopoverOpen = !overlay.boardsPopoverOpen
    }
    onRequestPickImage: {
      overlay.closePopovers()
      if (overlay.service) overlay.service.pickImagesFromDialog()
    }
    onRequestPasteImage: {
      overlay.closePopovers()
      if (overlay.service) {
        var centerPt = overlay.boardPoint(overlay.width * 0.5, overlay.height * 0.5)
        overlay.service.pasteImageFromClipboard(centerPt.x, centerPt.y)
      }
    }
    onOpenColorPickerForTool: function(toolName) {
      if (overlay.editingItemId !== "") overlay.finishInlineEdit()
      overlay.shapePickerOpen = false
      overlay.boardsPopoverOpen = false
      if (overlay.service) overlay.service.setTool(toolName)
      overlay.colorPickerOpen = true
    }
    onRequestRecenter: overlay.recenterToolbar()
    onDragStarted: function(sx, sy) {
      overlay.toolbarMoved = true
      overlay.dragOffsetX = sx - toolbar.x
      overlay.dragOffsetY = sy - toolbar.y
    }
    onDragMoved: function(sx, sy) {
      var margin = Math.max(Commons.Style.space(10), Commons.Style.gapsOut * 2)
      var maxX = Math.max(margin, overlay.width - toolbar.width - margin)
      var maxY = Math.max(margin, overlay.height - toolbar.height - margin)
      toolbar.x = Math.round(Math.max(margin, Math.min(maxX, sx - overlay.dragOffsetX)))
      toolbar.y = Math.round(Math.max(margin, Math.min(maxY, sy - overlay.dragOffsetY)))
    }
  }

  // Layer 7.2: Contextual Miro Object Quick-Bar floating above selection
  ObjectQuickBar {
    id: objectQuickBar
    z: 10
    service: overlay.service
    catalog: overlay.catalog
    hasNonImage: overlay.selectionMeta.hasNonImage
    hasClosedShape: overlay.selectionMeta.hasClosedShape
    hasTextCapable: overlay.selectionMeta.hasTextCapable
    singleEditable: overlay.selectionMeta.singleEditable
    activeColorHex: overlay.selectionMeta.colorHex
    activeFillMode: overlay.selectionMeta.fillMode
    open: overlay.whiteboardActive && overlay.activeTool === "cursor"
      && overlay.selectedItemIds.length > 0 && !!overlay.selectionMeta.bounds
      && overlay.draggingItemIds.length === 0 && !overlay.resizingItem && !overlay.marqueeActive
      && overlay.editingItemId === "" && !overlay.colorPickerOpen
      && !overlay.shapePickerOpen && !overlay.boardsPopoverOpen
    visible: open || opacity > 0.01
    enabled: open

    readonly property var sb: overlay.selectionMeta.bounds
    readonly property real margin: Math.max(Commons.Style.space(10), Commons.Style.gapsOut * 2)
    x: {
      if (!sb) return margin
      var sx = ((sb.minX + sb.maxX) * 0.5) * overlay.boardZoom + overlay.boardPanX - width * 0.5
      return Math.round(Math.max(margin, Math.min(Math.max(margin, overlay.width - width - margin), sx)))
    }
    y: {
      if (!sb) return margin
      var topEdge = sb.minY * overlay.boardZoom + overlay.boardPanY
      var botEdge = sb.maxY * overlay.boardZoom + overlay.boardPanY
      var above = topEdge - height - Commons.Style.space(14)
      if (above >= margin) return Math.round(above)
      var maxBottom = Math.max(margin, toolbar.y - height - Commons.Style.space(10))
      var below = botEdge + Commons.Style.space(14)
      if (below <= maxBottom) return Math.round(below)
      return Math.round(maxBottom)
    }

    onRequestColorPicker: {
      overlay.shapePickerOpen = false
      overlay.boardsPopoverOpen = false
      overlay.colorPickerOpen = true
    }
    onRequestEditText: {
      if (overlay.selectedItemId !== "") overlay.beginInlineEdit(overlay.selectedItemId, false)
    }
  }

  // Layer 7.4: Interactive board mini-map above bottom-right HUD
  BoardMiniMap {
    id: miniMap
    z: 10
    service: overlay.service
    open: overlay.whiteboardActive && overlay.miniMapOpen
    viewWidth: overlay.width
    viewHeight: overlay.height
    boardZoom: overlay.boardZoom
    boardPanX: overlay.boardPanX
    boardPanY: overlay.boardPanY
    boardTheme: overlay.boardTheme
    canvasRevision: overlay.canvasRevision
    anchors.right: boardHud.right
    anchors.bottom: boardHud.top
    anchors.bottomMargin: Commons.Style.space(8)
  }

  // Layer 7.5: Miro-style bottom-right Zoom, Fit & Mini-map HUD (Whiteboard only)
  Rectangle {
    id: boardHud
    z: 10
    property bool exitActive: false
    property real exitOffsetY: 0
    opacity: 1.0
    scale: 1.0
    transform: Translate {
      y: boardHud.exitOffsetY
    }
    visible: overlay.whiteboardActive || boardHud.exitActive
    enabled: overlay.whiteboardActive && !overlay.overlayClosing

    ParallelAnimation {
      id: hudExitAnim
      NumberAnimation {
        target: boardHud
        property: "opacity"
        to: 0.0
        duration: Commons.Style.duration(200)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: boardHud
        property: "scale"
        to: 0.90
        duration: Commons.Style.duration(200)
        easing.type: Easing.OutCubic
      }
      NumberAnimation {
        target: boardHud
        property: "exitOffsetY"
        to: Commons.Style.space(14)
        duration: Commons.Style.duration(200)
        easing.type: Easing.OutCubic
      }
      onFinished: {
        if (!overlay.whiteboardActive) {
          boardHud.exitActive = false
        }
      }
    }
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: Math.max(Commons.Style.space(18), Commons.Style.gapsOut * 3)
    anchors.bottomMargin: Math.max(Commons.Style.space(22), Commons.Style.gapsOut * 3)
    height: Commons.Style.space(38)
    width: hudRow.implicitWidth + Commons.Style.space(12)
    radius: height / 2
    color: Commons.Util.alpha(Commons.Color.background, 0.72)
    border.width: 1
    border.color: Commons.Util.alpha(Commons.Color.foreground, 0.22)

    Row {
      id: hudRow
      anchors.centerIn: parent
      spacing: Commons.Style.space(2)

      Rectangle {
        width: Commons.Style.space(28)
        height: width
        radius: width / 2
        color: overlay.miniMapOpen
          ? Commons.Util.alpha(Commons.Color.accent, 0.18)
          : (mapMouse.containsMouse ? Commons.Util.alpha(Commons.Color.foreground, 0.10) : "transparent")
        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "\u{F0982}"
          color: overlay.miniMapOpen ? Commons.Color.accent
            : (mapMouse.containsMouse ? Commons.Color.foreground : Commons.Util.alpha(Commons.Color.foreground, 0.86))
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.icon
        }
        ToolTip {
          visible: mapMouse.containsMouse && !mapMouse.pressed
          text: overlay.tr("hud.minimap", "Toggle mini-map (M)")
          delay: 480
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(Commons.Color.foreground, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: overlay.tr("hud.minimap", "Toggle mini-map (M)")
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
          id: mapMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: overlay.miniMapOpen = !overlay.miniMapOpen
        }
      }

      Rectangle {
        width: Commons.Style.space(28)
        height: width
        radius: width / 2
        color: fitMouse.containsMouse ? Commons.Util.alpha(Commons.Color.foreground, 0.10) : "transparent"
        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "\u{F18F5}"
          color: fitMouse.containsMouse ? Commons.Color.foreground : Commons.Util.alpha(Commons.Color.foreground, 0.86)
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.icon
        }
        ToolTip {
          visible: fitMouse.containsMouse && !fitMouse.pressed
          text: overlay.tr("action.fitBoard", "Fit board to content (F)")
          delay: 480
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(Commons.Color.foreground, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: overlay.tr("action.fitBoard", "Fit board to content (F)")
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
          id: fitMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (overlay.service) overlay.service.fitBoardToContent()
        }
      }

      Rectangle {
        width: 1
        height: Commons.Style.space(14)
        anchors.verticalCenter: parent.verticalCenter
        color: Commons.Util.alpha(Commons.Color.foreground, 0.14)
      }

      Rectangle {
        width: Commons.Style.space(28)
        height: width
        radius: width / 2
        color: hudOutMouse.containsMouse ? Commons.Util.alpha(Commons.Color.foreground, 0.10) : "transparent"
        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "\u{F06EC}"
          color: hudOutMouse.containsMouse ? Commons.Color.foreground : Commons.Util.alpha(Commons.Color.foreground, 0.86)
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.icon
        }
        ToolTip {
          visible: hudOutMouse.containsMouse && !hudOutMouse.pressed
          text: overlay.tr("popup.zoomOut", "Zoom out")
          delay: 480
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(Commons.Color.foreground, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: overlay.tr("popup.zoomOut", "Zoom out")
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
          id: hudOutMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (overlay.service) overlay.service.zoomOut(overlay.width * 0.5, overlay.height * 0.5)
        }
      }

      Rectangle {
        width: Math.max(Commons.Style.space(44), hudPctText.implicitWidth + Commons.Style.space(10))
        height: Commons.Style.space(26)
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: hudPctMouse.containsMouse ? Commons.Util.alpha(Commons.Color.foreground, 0.10) : "transparent"
        Text {
          id: hudPctText
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: Commons.I18n.formatNumber(Math.round(overlay.boardZoom * 100)) + "%"
          color: Math.abs(overlay.boardZoom - 1.0) > 0.01 ? Commons.Color.accent : Commons.Color.foreground
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
          font.bold: true
        }
        ToolTip {
          visible: hudPctMouse.containsMouse && !hudPctMouse.pressed
          text: overlay.tr("action.zoomPercent", "Reset view to 100% (0)")
          delay: 480
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(Commons.Color.foreground, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: overlay.tr("action.zoomPercent", "Reset view to 100% (0)")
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
          id: hudPctMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (overlay.service) overlay.service.resetBoardCamera()
        }
      }

      Rectangle {
        width: Commons.Style.space(28)
        height: width
        radius: width / 2
        color: hudInMouse.containsMouse ? Commons.Util.alpha(Commons.Color.foreground, 0.10) : "transparent"
        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "\u{F06ED}"
          color: hudInMouse.containsMouse ? Commons.Color.foreground : Commons.Util.alpha(Commons.Color.foreground, 0.86)
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.icon
        }
        ToolTip {
          visible: hudInMouse.containsMouse && !hudInMouse.pressed
          text: overlay.tr("popup.zoomIn", "Zoom in")
          delay: 480
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(Commons.Color.foreground, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: overlay.tr("popup.zoomIn", "Zoom in")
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
          id: hudInMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (overlay.service) overlay.service.zoomIn(overlay.width * 0.5, overlay.height * 0.5)
        }
      }
    }
  }

  // Layer 8: Compact color & size popover
  ColorPickerPopover {
    id: colorPopover
    z: 11
    service: overlay.service
    catalog: overlay.catalog
    open: overlay.colorPickerOpen && !overlay.passThrough && !overlay.overlayClosing
    visible: open || opacity > 0.01
    enabled: open

    readonly property real gap: Commons.Style.space(10)
    readonly property real margin: Math.max(Commons.Style.space(10), Commons.Style.gapsOut * 2)
    x: Math.round(Math.max(margin, Math.min(Math.max(margin, overlay.width - width - margin), toolbar.x + (toolbar.width - width) * 0.5)))
    y: {
      var above = toolbar.y - height - gap
      if (above >= margin) return Math.round(above)
      return Math.round(Math.min(overlay.height - height - margin, toolbar.y + toolbar.height + gap))
    }

    onCloseRequested: {
      overlay.colorPickerOpen = false
      overlay.refocusKeys()
    }
    onRefocusRequested: overlay.refocusKeys()
  }

  // Layer 8.5: Full Miro Shape, Connector & Fill Mode Picker (Whiteboard only)
  ShapePickerPopover {
    id: shapePopover
    z: 11
    service: overlay.service
    catalog: overlay.catalog
    open: overlay.shapePickerOpen && overlay.whiteboardActive && !overlay.passThrough && !overlay.overlayClosing
    visible: open || opacity > 0.01
    enabled: open

    readonly property real gap: Commons.Style.space(10)
    readonly property real margin: Math.max(Commons.Style.space(10), Commons.Style.gapsOut * 2)
    x: Math.round(Math.max(margin, Math.min(Math.max(margin, overlay.width - width - margin), toolbar.x + (toolbar.width - width) * 0.5)))
    y: {
      var above = toolbar.y - height - gap
      if (above >= margin) return Math.round(above)
      return Math.round(Math.min(overlay.height - height - margin, toolbar.y + toolbar.height + gap))
    }

    onCloseRequested: {
      overlay.shapePickerOpen = false
      overlay.refocusKeys()
    }
  }

  // Layer 8.6: Boards, Explicit Save & Lossless SVG/PNG Export Popover (Whiteboard only)
  BoardsPopover {
    id: boardsPopover
    z: 11
    service: overlay.service
    catalog: overlay.catalog
    open: overlay.boardsPopoverOpen && overlay.whiteboardActive && !overlay.passThrough && !overlay.overlayClosing
    visible: open || opacity > 0.01
    enabled: open

    readonly property real gap: Commons.Style.space(10)
    readonly property real margin: Math.max(Commons.Style.space(10), Commons.Style.gapsOut * 2)
    x: Math.round(Math.max(margin, Math.min(Math.max(margin, overlay.width - width - margin), toolbar.x + toolbar.width - width)))
    y: {
      var above = toolbar.y - height - gap
      if (above >= margin) return Math.round(above)
      return Math.round(Math.min(overlay.height - height - margin, toolbar.y + toolbar.height + gap))
    }

    onCloseRequested: {
      overlay.boardsPopoverOpen = false
      overlay.refocusKeys()
    }
    onRefocusRequested: overlay.refocusKeys()
  }
}
