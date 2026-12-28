pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "WhiteboardModel.js" as Model

Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property string pluginId: "io.github.omar-ayman-ali.teach"
  readonly property string homeDir: String(Quickshell.env("HOME") || "")
  readonly property bool hasHomeDir: homeDir !== "" && homeDir.charAt(0) === "/"
  readonly property string stateDir: hasHomeDir ? (homeDir + "/.local/state/omarchy-teach") : ""
  readonly property string boardsDir: hasHomeDir ? (stateDir + "/boards") : ""
  readonly property string assetsDir: hasHomeDir ? (stateDir + "/assets") : ""
  readonly property string exportDir: hasHomeDir ? (homeDir + "/Pictures/omarchy-whiteboard") : ""
  readonly property string indexFilePath: hasHomeDir ? (stateDir + "/index.json") : ""
  readonly property string legacyBoardFilePath: hasHomeDir ? (stateDir + "/board.json") : ""
  readonly property string helperScriptPath: decodeURIComponent(Qt.resolvedUrl("whiteboard_io.py").toString().replace(/^file:\/\//, ""))

  // Configurable defaults (pushed by BarWidget.qml from shell.json)
  property string defaultBoardTheme: "light"
  property bool showBoardGrid: true
  property bool resetZoomOnClose: true
  property bool crispIntegerZoom: true
  property real defaultSpotlightRadius: Model.SPOTLIGHT_DEFAULT_RADIUS
  property real spotlightDim: Model.SPOTLIGHT_DEFAULT_DIM
  property bool settingsApplied: false

  // Resource limits matching whiteboard_io.py
  readonly property int maxPendingExports: 4
  readonly property int maxExportSvgBytes: 20 * 1024 * 1024
  readonly property int maxExportJobBytes: 24 * 1024 * 1024
  readonly property int maxPendingExportBytes: 24 * 1024 * 1024
  readonly property int maxBoards: 100

  // Multi-board persistence state
  property bool dirsReady: false
  property bool indexLoaded: false
  property bool indexFileMissing: false
  property bool indexWritable: false
  property string indexLoadError: ""
  property string legacyBoardText: ""
  property bool legacyBoardChecked: false
  property bool defaultBoardFileMissing: false
  property bool boardLoaded: false
  property bool boardWritable: false
  property string boardLoadError: ""
  property bool readOnlyEditWarned: false
  property bool boardDirty: false
  property int boardEditSeq: 0
  property int boardWritingEditSeq: 0
  property bool saveFlash: false
  property string activeBoardId: "default"
  property var boardsList: [{ id: "default", name: "Board 1", updatedAt: 0, itemCount: 0 }]
  property string pendingNewBoardId: ""
  property string pendingNewBoardName: ""
  property var pendingBoardAction: null
  property var deleteBoardQueue: []
  property var pendingDeleteAfterIndexSave: []
  property string lastExportPath: ""
  property string lastStatusNotice: ""

  // Async image / picker / export tracking
  property bool pickingFile: false
  property string filePickerMode: "portal"
  property var pendingPasteJob: null
  property var pendingImportJob: null
  property string pendingExportMode: ""
  property var exportQueue: []
  property string activeExportJobJson: ""
  property int activeExportJobBytes: 0
  property int exportSeq: 0
  property int boardSeqCounter: 2

  // Live session state
  property bool overlayOpen: false
  property bool overlayClosing: false
  property bool whiteboardActive: false
  property bool spotlightLocked: false
  property real spotlightRadius: Model.SPOTLIGHT_DEFAULT_RADIUS
  property string boardTheme: "light"
  property bool boardGrid: true
  property string activeTool: "pen"
  property string activeShape: "arrow"
  property string activeShapeFill: "tint"
  property string penColor: "red"
  property string highlighterColor: "yellow"
  property string laserColor: "red"
  property string stickyColor: "yellow"
  property int penWidth: Model.PEN_DEFAULT_WIDTH
  property int highlighterWidth: Model.HIGHLIGHTER_DEFAULT_WIDTH
  property int eraserRadius: Model.ERASER_DEFAULT_RADIUS
  property real zoomFactor: 1.0
  property real lastSentZoom: 1.0
  property bool initialZoomDisableAaKnown: false
  property bool initialZoomDisableAa: false
  property real boardZoom: 1.0
  property real boardPanX: 0
  property real boardPanY: 0
  property real boardViewWidth: 1200
  property real boardViewHeight: 750
  property bool sessionLocked: false

  // Pending zoom coalescing & Hyprland 0.57+ (eval) / legacy (keyword) mode
  property bool hasPendingZoom: false
  property real pendingZoomFactor: 1.0
  property string zoomWriteMode: "eval"
  property bool zoomFallbackTried: false

  // Separate item layers & lightweight delta undo/redo stacks
  property var screenItems: []
  property var screenUndo: []
  property var screenRedo: []
  property var boardItems: []
  property var boardUndo: []
  property var boardRedo: []
  property string selectedItemId: ""
  property var selectedItemIds: []
  property int nextItemSeq: 1
  property var pendingEraseEntries: []
  property var eraseBaseItems: []
  property int canvasRevision: 0

  readonly property string currentBoardFilePath: root.boardsDir + "/" + root.activeBoardId + ".json"
  readonly property string activeBoardName: {
    var list = root.boardsList
    if (Array.isArray(list)) {
      for (var i = 0; i < list.length; i++) {
        if (list[i] && list[i].id === root.activeBoardId) {
          return String(list[i].name || list[i].id)
        }
      }
    }
    return "Board 1"
  }
  readonly property bool selectedItemIsSticky: {
    var _ = root.canvasRevision
    if (!root.whiteboardActive || root.activeTool !== "cursor" || root.selectedItemId === "") return false
    var sel = root.findItemById(root.selectedItemId)
    return !!sel && sel.kind === "sticky"
  }
  readonly property string activeColorId: {
    var _ = root.canvasRevision
    if (root.whiteboardActive && root.activeTool === "cursor" && root.selectedItemId !== "") {
      var sel = root.findItemById(root.selectedItemId)
      if (sel && sel.kind !== "image" && sel.colorId) return String(sel.colorId)
    }
    if (root.activeTool === "highlighter") return root.highlighterColor
    if (root.activeTool === "laser") return root.laserColor
    if (root.activeTool === "sticky") return root.stickyColor
    return root.penColor
  }
  readonly property int activeToolWidth: root.activeTool === "highlighter" ? root.highlighterWidth : root.penWidth
  readonly property var activeItems: root.whiteboardActive ? root.boardItems : root.screenItems
  readonly property var activeStrokes: root.activeItems
  readonly property int strokeCount: root.activeItems ? root.activeItems.length : 0
  readonly property int boardItemCount: root.boardItems ? root.boardItems.length : 0
  readonly property bool canUndo: (root.whiteboardActive ? root.boardUndo : root.screenUndo).length > 0
  readonly property bool canRedo: (root.whiteboardActive ? root.boardRedo : root.screenRedo).length > 0
  readonly property real effectiveZoom: root.overlayOpen && root.whiteboardActive ? root.boardZoom : root.zoomFactor
  readonly property real effectiveMaxZoom: root.overlayOpen && root.whiteboardActive ? Model.BOARD_MAX_ZOOM : Model.MAX_ZOOM
  readonly property bool isZoomed: root.overlayOpen && root.whiteboardActive
    ? Math.abs(root.boardZoom - 1.0) > 0.01
    : root.zoomFactor > 1.01
  readonly property bool onLightSurface: root.whiteboardActive && root.boardTheme === "light"

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function tr(key, fallback) {
    var val = strings.t(key)
    return val ? val : String(fallback || key)
  }

  function allocateItemId() {
    var id = "i" + String(root.nextItemSeq)
    root.nextItemSeq = root.nextItemSeq + 1
    return id
  }

  function allocateBoardId(nameHint) {
    var base = Model.sanitizeBoardId(nameHint)
    if (!base) base = "board-" + String(Date.now()).slice(-6)
    var existing = Model.newIdSet()
    for (var i = 0; i < root.boardsList.length; i++) {
      if (root.boardsList[i] && root.boardsList[i].id) existing[root.boardsList[i].id] = true
    }
    var candidate = base
    var suffix = 2
    while (existing[candidate] || Model.isReservedId(candidate)) {
      var tail = "-" + String(suffix)
      candidate = base.slice(0, Math.max(1, 48 - tail.length)) + tail
      suffix++
    }
    return candidate
  }

  function sanitizeNotifyArg(value, fallback) {
    var s = String(value === undefined || value === null ? "" : value)
    if (!s) s = String(fallback || "")
    if (s.length > 0 && s.charAt(0) === "-") return "\u200B" + s
    return s
  }

  function notifyDesktop(headline, detail, glyph) {
    var cmd = ["omarchy-notification-send", "--app-name", "omarchy-whiteboard"]
    if (glyph) {
      cmd.push("-g")
      cmd.push(glyph)
    }
    cmd.push(root.sanitizeNotifyArg(headline, "omarchy-whiteboard"))
    if (detail) cmd.push(root.sanitizeNotifyArg(detail, ""))
    Quickshell.execDetached(cmd)
  }

  function ensureIndexWritable() {
    if (root.indexLoaded && root.indexWritable) return true
    root.notifyDesktop(
      root.tr("notify.indexReadOnly", "Board index is read-only"),
      root.tr("notify.preservingIndex", "Preserving existing index.json (%1)").arg(root.indexLoadError || "not_loaded"),
      "\u{F0156}"
    )
    return false
  }

  function resetBoardLocalState() {
    saveBoardTimer.stop()
    root.boardDirty = false
    root.boardLoaded = false
    root.boardWritable = false
    root.boardLoadError = ""
    root.readOnlyEditWarned = false
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.boardUndo = []
    root.boardRedo = []
    root.pendingEraseEntries = []
    root.eraseBaseItems = []
  }

  function notifyImageTooLarge() {
    root.notifyDesktop(
      root.tr("notify.imageTooLarge", "Image too large"),
      root.tr("notify.imageLimitDetail", "Maximum supported image size is 20 MB"),
      "\u{F0156}"
    )
  }

  function drainDeleteBoardQueue() {
    if (deleteBoardProc.running || root.deleteBoardQueue.length === 0) return
    var q = root.deleteBoardQueue.slice()
    var bid = q.shift()
    root.deleteBoardQueue = q
    deleteBoardProc.command = ["/usr/bin/python3", root.helperScriptPath, "delete-board-file", root.boardsDir, bid]
    deleteBoardProc.running = true
  }

  function applyPendingBoardAction() {
    var action = root.pendingBoardAction
    if (!action) return
    root.pendingBoardAction = null
    if (action.type === "create") {
      root.performCreateBoard(action.name)
    } else if (action.type === "switch") {
      root.performSwitchBoard(action.id)
    }
  }

  function syncSequenceFromItems(items) {
    var maxSeq = root.nextItemSeq
    if (!Array.isArray(items)) return
    for (var i = 0; i < items.length; i++) {
      var id = items[i] && items[i].id ? String(items[i].id) : ""
      var match = /^i(\d+)$/.exec(id)
      if (match) {
        var n = parseInt(match[1], 10)
        if (isFinite(n) && n + 1 > maxSeq) maxSeq = n + 1
      }
    }
    root.nextItemSeq = maxSeq
  }

  function updateActiveBoardMeta() {
    var list = Array.isArray(root.boardsList) ? root.boardsList.slice() : []
    var found = false
    var nowMs = Date.now()
    var count = root.boardItems ? root.boardItems.length : 0
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].id === root.activeBoardId) {
        list[i] = {
          id: list[i].id,
          name: list[i].name,
          updatedAt: nowMs,
          itemCount: count
        }
        found = true
        break
      }
    }
    if (!found) {
      list.push({ id: root.activeBoardId, name: root.activeBoardName, updatedAt: nowMs, itemCount: count })
    }
    root.boardsList = list
  }

  function writeIndexNow() {
    if (!root.indexLoaded || !root.indexWritable) return false
    var payload = Model.serializeBoardIndex({
      activeBoardId: root.activeBoardId,
      boards: root.boardsList
    })
    indexFile.setText(payload)
    return true
  }

  function markBoardUnreadable(reason) {
    root.resetBoardLocalState()
    root.boardLoadError = String(reason || "unreadable")
    root.boardTheme = root.defaultBoardTheme
    root.boardGrid = root.showBoardGrid
    root.boardZoom = 1.0
    root.boardPanX = 0
    root.boardPanY = 0
    root.boardItems = []
    root.canvasRevision++
    root.notifyDesktop(
      root.tr("notify.boardUnreadable", "Board file unreadable"),
      root.tr("notify.preservingBoard", "Preserving existing %1.json (%2)").arg(root.activeBoardId).arg(root.boardLoadError),
      "\u{F0156}"
    )
  }

  function loadBoardFromText(raw) {
    var parsed = Model.parseBoardState(raw)
    if (!parsed.ok) {
      root.markBoardUnreadable("invalid")
      return false
    }
    root.resetBoardLocalState()
    root.boardLoaded = true
    root.boardWritable = true
    root.boardTheme = parsed.boardTheme
    root.boardGrid = parsed.boardGrid
    root.boardZoom = parsed.camera.zoom
    root.boardPanX = parsed.camera.panX
    root.boardPanY = parsed.camera.panY
    root.boardItems = parsed.items
    root.syncSequenceFromItems(parsed.items)
    root.updateActiveBoardMeta()
    root.canvasRevision++
    return true
  }

  function resetEmptyBoardState() {
    root.resetBoardLocalState()
    root.boardTheme = root.defaultBoardTheme
    root.boardGrid = root.showBoardGrid
    root.boardZoom = 1.0
    root.boardPanX = 0
    root.boardPanY = 0
    root.boardItems = []
    root.boardLoaded = true
    root.boardWritable = true
    root.canvasRevision++
  }

  function scheduleBoardSave() {
    if (!root.boardLoaded || !root.boardWritable) {
      if (root.boardLoadError !== "" && !root.readOnlyEditWarned) {
        root.readOnlyEditWarned = true
        root.notifyDesktop(
          root.tr("notify.boardReadOnly", "Board is read-only"),
          root.tr("notify.preservingBoard", "Preserving existing %1.json (%2)").arg(root.activeBoardId).arg(root.boardLoadError),
          "\u{F0156}"
        )
      }
      return
    }
    root.boardEditSeq = root.boardEditSeq + 1
    root.boardDirty = true
    saveBoardTimer.restart()
  }

  function writeBoardNow() {
    if (!root.hasHomeDir || !root.boardLoaded || !root.boardWritable || !root.boardDirty) return false
    saveBoardTimer.stop()
    root.boardWritingEditSeq = root.boardEditSeq
    root.updateActiveBoardMeta()
    var payload = Model.serializeBoardState({
      boardTheme: root.boardTheme,
      boardGrid: root.boardGrid,
      camera: {
        zoom: root.boardZoom,
        panX: root.boardPanX,
        panY: root.boardPanY
      },
      items: root.boardItems
    })
    boardFile.setText(payload)
    root.writeIndexNow()
    return true
  }

  function saveBoardNow() {
    if (!root.boardLoaded || !root.boardWritable) {
      if (root.boardLoadError !== "") {
        root.notifyDesktop(
          root.tr("notify.boardReadOnly", "Board is read-only"),
          root.tr("notify.preservingBoard", "Preserving existing %1.json (%2)").arg(root.activeBoardId).arg(root.boardLoadError),
          "\u{F0156}"
        )
      }
      return false
    }
    root.boardEditSeq = root.boardEditSeq + 1
    root.boardDirty = true
    root.writeBoardNow()
    root.saveFlash = true
    saveFlashTimer.restart()
    return true
  }

  function ensurePendingNewBoardRegistered() {
    if (root.pendingNewBoardId === "" || root.pendingNewBoardId !== root.activeBoardId) return
    var newId = root.pendingNewBoardId
    var newName = root.pendingNewBoardName || newId
    root.pendingNewBoardId = ""
    root.pendingNewBoardName = ""
    var list = Array.isArray(root.boardsList) ? root.boardsList.slice() : []
    var exists = false
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].id === newId) {
        exists = true
        break
      }
    }
    if (!exists) {
      list.push({ id: newId, name: newName, updatedAt: Date.now(), itemCount: root.boardItems.length })
      root.boardsList = list
    }
  }

  function performCreateBoard(requestedName) {
    var cleanName = Model.sanitizeBoardName(requestedName, "Board " + String(root.boardSeqCounter))
    root.boardSeqCounter = root.boardSeqCounter + 1
    var newId = root.allocateBoardId(cleanName)
    root.pendingNewBoardId = newId
    root.pendingNewBoardName = cleanName
    root.boardTheme = root.defaultBoardTheme
    root.boardGrid = root.showBoardGrid
    root.boardZoom = 1.0
    root.boardPanX = 0
    root.boardPanY = 0
    root.boardItems = []
    root.resetBoardLocalState()
    root.activeBoardId = newId
    root.canvasRevision++
    return newId
  }

  function createBoard(requestedName) {
    if (!root.ensureIndexWritable()) return ""
    if (Array.isArray(root.boardsList) && root.boardsList.length >= root.maxBoards) {
      root.notifyDesktop(
        root.tr("notify.boardLimit", "Board limit reached"),
        root.tr("notify.boardLimitDetail", "Maximum %1 boards allowed").arg(String(root.maxBoards)),
        "\u{F0156}"
      )
      return ""
    }
    if (root.boardDirty && root.boardWritable && root.boardLoaded) {
      root.pendingBoardAction = { type: "create", name: requestedName }
      root.writeBoardNow()
      return "pending"
    }
    return root.performCreateBoard(requestedName)
  }

  function performSwitchBoard(bid) {
    root.pendingNewBoardId = ""
    root.pendingNewBoardName = ""
    root.resetBoardLocalState()
    root.activeBoardId = bid
    root.writeIndexNow()
    return true
  }

  function switchBoard(targetId) {
    var bid = Model.sanitizeBoardId(targetId)
    if (!bid || bid === root.activeBoardId) return false
    var found = false
    for (var i = 0; i < root.boardsList.length; i++) {
      if (root.boardsList[i] && root.boardsList[i].id === bid) {
        found = true
        break
      }
    }
    if (!found) return false
    if (root.boardDirty && root.boardWritable && root.boardLoaded) {
      root.pendingBoardAction = { type: "switch", id: bid }
      root.writeBoardNow()
      return true
    }
    return root.performSwitchBoard(bid)
  }

  function renameBoard(boardId, newName) {
    if (!root.ensureIndexWritable()) return false
    var bid = Model.sanitizeBoardId(boardId || root.activeBoardId)
    var clean = Model.sanitizeBoardName(newName, "")
    if (!bid || !clean) return false
    var list = Array.isArray(root.boardsList) ? root.boardsList.slice() : []
    var changed = false
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].id === bid) {
        list[i] = {
          id: list[i].id,
          name: clean,
          updatedAt: Date.now(),
          itemCount: list[i].itemCount
        }
        changed = true
        break
      }
    }
    if (!changed) return false
    root.boardsList = list
    root.writeIndexNow()
    root.saveFlash = true
    saveFlashTimer.restart()
    return true
  }

  function deleteBoard(boardId) {
    if (!root.ensureIndexWritable()) return false
    var bid = Model.sanitizeBoardId(boardId)
    if (!bid || !Array.isArray(root.boardsList) || root.boardsList.length <= 1) return false
    var remaining = []
    var removed = false
    for (var i = 0; i < root.boardsList.length; i++) {
      if (root.boardsList[i] && root.boardsList[i].id === bid) removed = true
      else remaining.push(root.boardsList[i])
    }
    if (!removed || remaining.length === 0) return false
    var deletingActive = (bid === root.activeBoardId)
    root.boardsList = remaining
    if (deletingActive) {
      root.pendingNewBoardId = ""
      root.pendingNewBoardName = ""
      root.pendingBoardAction = null
      root.resetBoardLocalState()
      root.activeBoardId = remaining[0].id
    }
    var pendingDel = root.pendingDeleteAfterIndexSave.slice()
    pendingDel.push(bid)
    root.pendingDeleteAfterIndexSave = pendingDel
    if (!root.writeIndexNow()) {
      root.pendingDeleteAfterIndexSave = []
      return false
    }
    return true
  }

  function configure(settings) {
    if (!settings) return
    var nextTheme = Model.normalizeBoardTheme(settings.defaultBoardTheme)
    var nextGrid = settings.showBoardGrid !== false
    var nextReset = settings.resetZoomOnClose !== false

    root.defaultBoardTheme = nextTheme
    root.showBoardGrid = nextGrid
    root.resetZoomOnClose = nextReset
    if (settings.crispIntegerZoom !== undefined && settings.crispIntegerZoom !== null) {
      root.crispIntegerZoom = settings.crispIntegerZoom !== false
    }
    if (settings.spotlightRadius !== undefined && settings.spotlightRadius !== null) {
      root.defaultSpotlightRadius = Model.clampSpotlightRadius(settings.spotlightRadius)
    }
    if (settings.spotlightDim !== undefined && settings.spotlightDim !== null) {
      root.spotlightDim = Model.clampSpotlightDim(settings.spotlightDim)
    }

    if (!root.settingsApplied) {
      if (!root.boardLoaded || root.boardItems.length === 0) {
        root.boardTheme = nextTheme
        root.boardGrid = nextGrid
      }
      root.spotlightRadius = root.defaultSpotlightRadius
      root.settingsApplied = true
    }
  }

  function setSessionLocked(locked) {
    var nextLocked = !!locked
    if (root.sessionLocked === nextLocked) return
    root.sessionLocked = nextLocked
    if (nextLocked) {
      overlayCloseTimer.stop()
      root.overlayClosing = false
      if (filePickerProc.running) {
        root.pickingFile = false
        filePickerProc.running = false
      }
      if (root.overlayOpen) {
        root.closeOverlay(true)
      }
      if (root.zoomFactor > 1.01 || root.lastSentZoom > 1.01) {
        root.applyCompositorZoom(Model.MIN_ZOOM)
      }
    }
  }

  function openOverlay(tool, whiteboard) {
    if (root.sessionLocked) return false
    overlayCloseTimer.stop()
    root.overlayClosing = false
    var prevBoard = root.whiteboardActive
    if (whiteboard !== undefined && whiteboard !== null) {
      root.whiteboardActive = !!whiteboard
    }
    if (tool !== undefined && tool !== null && String(tool) !== "") {
      var normalized = Model.normalizeTool(tool)
      root.activeTool = normalized
      if (normalized === "cursor" && !root.whiteboardActive && whiteboard === false) {
        root.whiteboardActive = false
      }
    } else if (root.whiteboardActive && root.activeTool === "cursor") {
      root.activeTool = "pen"
    }
    if (!root.whiteboardActive && (root.activeTool === "sticky" || root.activeTool === "shape" || root.activeTool === "text")) {
      root.activeTool = "pen"
    }
    root.overlayOpen = true
    if (root.whiteboardActive && root.zoomFactor > 1.01) {
      root.applyCompositorZoom(1.0)
    } else if (!root.whiteboardActive && prevBoard && root.zoomFactor > 1.01) {
      root.applyCompositorZoom(root.zoomFactor)
    } else if (!root.whiteboardActive) {
      root.refreshZoom()
    }
    return true
  }

  function closeOverlay(immediate) {
    if (!root.overlayOpen) return
    var wasBoard = root.whiteboardActive
    var closeAnimMs = Commons.Style.duration(260)
    var animateClose = wasBoard && !immediate && !root.sessionLocked && !root.pickingFile
      && closeAnimMs > 0 && !!overlayLoader.item
    if (animateClose) {
      // Set overlayClosing BEFORE overlayOpen = false so overlayLoader stays active continuously
      root.overlayClosing = true
      overlayCloseTimer.interval = closeAnimMs + 35
      overlayCloseTimer.restart()
    } else {
      overlayCloseTimer.stop()
      root.overlayClosing = false
    }
    root.overlayOpen = false
    root.whiteboardActive = false
    root.spotlightLocked = false
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.pendingEraseEntries = []
    if (root.boardDirty) root.writeBoardNow()
    if (root.sessionLocked) {
      if (root.zoomFactor > 1.01 || root.lastSentZoom > 1.01) {
        root.applyCompositorZoom(Model.MIN_ZOOM)
      }
    } else if (root.resetZoomOnClose) {
      if (root.zoomFactor > 1.01 || wasBoard || root.lastSentZoom > 1.01) {
        root.setScreenZoom(Model.MIN_ZOOM)
      }
    } else if (wasBoard && root.zoomFactor > 1.01) {
      root.applyCompositorZoom(root.zoomFactor)
    }
  }

  function toggleOverlay() {
    if (root.overlayOpen) root.closeOverlay()
    else root.openOverlay(undefined, undefined)
  }

  function setWhiteboard(enabled) {
    var next = !!enabled
    var changed = root.whiteboardActive !== next
    root.whiteboardActive = next
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.pendingEraseEntries = []
    if (!next && (root.activeTool === "sticky" || root.activeTool === "shape" || root.activeTool === "text")) {
      root.activeTool = "pen"
    }
    if (changed && root.overlayOpen) {
      if (next) {
        if (root.zoomFactor > 1.01) root.applyCompositorZoom(1.0)
      } else {
        if (root.zoomFactor > 1.01) root.applyCompositorZoom(root.zoomFactor)
      }
    }
    root.canvasRevision++
  }

  function toggleWhiteboard() {
    if (!root.overlayOpen) {
      root.openOverlay("pen", true)
      return
    }
    root.setWhiteboard(!root.whiteboardActive)
  }

  function setSpotlightLocked(enabled) {
    var next = !!enabled
    if (next && root.activeTool === "cursor" && !root.whiteboardActive) {
      root.activeTool = "pen"
    }
    root.spotlightLocked = next
  }

  function toggleSpotlight() {
    if (!root.overlayOpen) {
      var launchTool = root.activeTool === "cursor" ? "pen" : root.activeTool
      if (root.openOverlay(launchTool, false)) {
        root.spotlightLocked = true
      }
      return
    }
    root.setSpotlightLocked(!root.spotlightLocked)
  }

  function adjustSpotlightRadius(deltaPx) {
    var delta = Number(deltaPx) || 0
    root.spotlightRadius = Model.clampSpotlightRadius(root.spotlightRadius + delta)
  }

  function resetSpotlightRadius() {
    root.spotlightRadius = root.defaultSpotlightRadius
  }

  function setTool(tool) {
    var next = Model.normalizeTool(tool)
    if (!root.whiteboardActive && (next === "sticky" || next === "shape" || next === "text")) {
      root.setWhiteboard(true)
    }
    root.activeTool = next
    if (next !== "cursor") {
      root.selectedItemIds = []
      root.selectedItemId = ""
    }
  }

  function setShape(shapeName) {
    root.activeShape = Model.normalizeShape(shapeName)
    if (!root.whiteboardActive) root.setWhiteboard(true)
    root.activeTool = "shape"
    root.selectedItemIds = []
    root.selectedItemId = ""
  }

  function applyBatchUpdates(prevs, nexts) {
    if (!Array.isArray(prevs) || !Array.isArray(nexts) || prevs.length === 0) return false
    var isBoard = root.whiteboardActive
    var list = (isBoard ? root.boardItems : root.screenItems).slice()
    var map = {}
    for (var k = 0; k < nexts.length; k++) map[nexts[k].id] = nexts[k]
    for (var i = 0; i < list.length; i++) {
      if (list[i] && map[list[i].id]) list[i] = Model.cloneItem(map[list[i].id])
    }
    if (isBoard) {
      root.boardItems = list
      root.scheduleBoardSave()
    } else {
      root.screenItems = list
    }
    if (prevs.length === 1) {
      root.pushDelta(isBoard, { op: "update", id: prevs[0].id, prev: prevs[0], next: nexts[0] })
    } else {
      root.pushDelta(isBoard, { op: "updateMany", prevs: prevs, nexts: nexts })
    }
    root.canvasRevision++
    return true
  }

  function setShapeFill(mode) {
    var normalized = Model.normalizeFillMode(mode)
    root.activeShapeFill = normalized
    if (root.whiteboardActive && root.selectedItemIds.length > 0) {
      var sels = root.selectedItemsList()
      var prevs = []
      var nexts = []
      for (var i = 0; i < sels.length; i++) {
        var sel = sels[i]
        if (sel && sel.kind === "shape" && !Model.isConnectorShape(sel.shape) && sel.shape !== "frame" && sel.fillMode !== normalized) {
          prevs.push(Model.cloneItem(sel))
          var next = Model.cloneItem(sel)
          next.fillMode = normalized
          nexts.push(next)
        }
      }
      root.applyBatchUpdates(prevs, nexts)
    }
  }

  function cycleSelectedShapeFill() {
    var sels = root.selectedItemsList()
    var cur = root.activeShapeFill
    for (var i = 0; i < sels.length; i++) {
      if (sels[i] && sels[i].kind === "shape" && !Model.isConnectorShape(sels[i].shape) && sels[i].shape !== "frame") {
        cur = Model.normalizeFillMode(sels[i].fillMode)
        break
      }
    }
    var idx = Model.FILL_MODES.indexOf(cur)
    var nextMode = Model.FILL_MODES[(idx + 1) % Model.FILL_MODES.length]
    root.setShapeFill(nextMode)
  }

  function adjustSelectedFontSize(delta) {
    if (!root.whiteboardActive || root.selectedItemIds.length === 0) return false
    var d = Number(delta) || 0
    if (d === 0) return false
    var sels = root.selectedItemsList()
    var prevs = []
    var nexts = []
    for (var i = 0; i < sels.length; i++) {
      var sel = sels[i]
      if (!sel) continue
      if (sel.kind === "text") {
        var tCur = Number(sel.fontSize) || Model.TEXT_DEFAULT_SIZE
        var tNext = Math.max(10, Math.min(96, Math.round(tCur + d)))
        if (tNext !== tCur) {
          prevs.push(Model.cloneItem(sel))
          var tCopy = Model.cloneItem(sel)
          tCopy.fontSize = tNext
          nexts.push(tCopy)
        }
      } else if (sel.kind === "sticky") {
        var sCur = (isFinite(Number(sel.fontSize)) && Number(sel.fontSize) >= 10) ? Number(sel.fontSize) : 15
        var sNext = Math.max(10, Math.min(48, Math.round(sCur + d)))
        if (sNext !== sCur) {
          prevs.push(Model.cloneItem(sel))
          var sCopy = Model.cloneItem(sel)
          sCopy.fontSize = sNext
          nexts.push(sCopy)
        }
      } else if (sel.kind === "shape" && !Model.isConnectorShape(sel.shape) && sel.shape !== "frame") {
        var rw = Math.abs(sel.x2 - sel.x1)
        var rh = Math.abs(sel.y2 - sel.y1)
        var autoFs = Math.max(12, Math.min(20, Math.round(Math.min(rw, rh) * 0.16)))
        var cCur = (isFinite(Number(sel.fontSize)) && Number(sel.fontSize) >= 10) ? Number(sel.fontSize) : autoFs
        var cNext = Math.max(10, Math.min(48, Math.round(cCur + d)))
        if (cNext !== cCur) {
          prevs.push(Model.cloneItem(sel))
          var cCopy = Model.cloneItem(sel)
          cCopy.fontSize = cNext
          nexts.push(cCopy)
        }
      }
    }
    return root.applyBatchUpdates(prevs, nexts)
  }

  function setSelectedIds(ids) {
    var clean = []
    var seen = {}
    if (Array.isArray(ids)) {
      for (var i = 0; i < ids.length; i++) {
        var id = String(ids[i] || "")
        if (id && !seen[id]) {
          seen[id] = true
          clean.push(id)
        }
      }
    }
    root.selectedItemIds = clean
    root.selectedItemId = clean.length > 0 ? clean[clean.length - 1] : ""
    root.canvasRevision++
  }

  function selectItem(id) {
    var sid = String(id || "")
    root.setSelectedIds(sid ? [sid] : [])
  }

  function toggleSelectItem(id) {
    var sid = String(id || "")
    if (!sid) return
    var next = root.selectedItemIds.slice()
    var idx = next.indexOf(sid)
    if (idx !== -1) next.splice(idx, 1)
    else next.push(sid)
    root.setSelectedIds(next)
  }

  function selectAllBoardItems() {
    if (!root.whiteboardActive) return 0
    var ids = []
    for (var i = 0; i < root.boardItems.length; i++) {
      if (root.boardItems[i] && root.boardItems[i].id) ids.push(root.boardItems[i].id)
    }
    if (ids.length > 0) root.activeTool = "cursor"
    root.setSelectedIds(ids)
    return ids.length
  }

  function isItemSelected(id) {
    return !!id && root.selectedItemIds.indexOf(String(id)) !== -1
  }

  function selectedItemsList() {
    var out = []
    if (!Array.isArray(root.selectedItemIds) || root.selectedItemIds.length === 0) return out
    var wanted = Model.newIdSet()
    for (var k = 0; k < root.selectedItemIds.length; k++) wanted[root.selectedItemIds[k]] = true
    var list = root.activeItems
    for (var i = 0; i < list.length; i++) {
      if (list[i] && wanted[list[i].id]) out.push(list[i])
    }
    return out
  }

  function clearSelection() {
    if (root.selectedItemIds.length === 0 && root.selectedItemId === "") return
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.canvasRevision++
  }

  function findItemById(id) {
    if (!id) return null
    var list = root.activeItems
    for (var i = list.length - 1; i >= 0; i--) {
      if (list[i] && list[i].id === id) return list[i]
    }
    return null
  }

  function setColor(colorId) {
    var next = Model.normalizeColorId(colorId)
    if (root.whiteboardActive && root.activeTool === "cursor" && root.selectedItemIds.length > 0) {
      var sels = root.selectedItemsList()
      var prevs = []
      var nexts = []
      var lastKind = ""
      var lastTool = ""
      for (var i = 0; i < sels.length; i++) {
        var sel = sels[i]
        if (sel && sel.kind !== "image") {
          prevs.push(Model.cloneItem(sel))
          var updated = Model.cloneItem(sel)
          updated.colorId = next
          nexts.push(updated)
          lastKind = sel.kind
          lastTool = sel.tool || ""
        }
      }
      if (prevs.length > 0) {
        root.applyBatchUpdates(prevs, nexts)
        if (lastKind === "sticky") root.stickyColor = next
        else if (lastKind === "stroke" && lastTool === "highlighter") root.highlighterColor = next
        else root.penColor = next
        return
      }
    }
    if (root.activeTool === "highlighter") {
      root.highlighterColor = next
    } else if (root.activeTool === "laser") {
      root.laserColor = next
    } else if (root.activeTool === "sticky") {
      root.stickyColor = next
    } else {
      root.penColor = next
    }
  }

  function setToolWidth(tool, width) {
    var normalized = Model.normalizeTool(tool)
    if (normalized === "highlighter") {
      root.highlighterWidth = Model.clampStrokeWidth("highlighter", width)
    } else {
      root.penWidth = Model.clampStrokeWidth("pen", width)
    }
  }

  function setActiveWidth(width) {
    if (root.activeTool === "eraser") {
      root.eraserRadius = Model.clampEraserRadius(width)
      return
    }
    root.setToolWidth(root.activeTool === "highlighter" ? "highlighter" : "pen", width)
  }

  function stepSize(delta) {
    var d = Math.floor(Number(delta) || 0)
    if (root.activeTool === "highlighter") {
      root.highlighterWidth = Model.stepStrokeWidth("highlighter", root.highlighterWidth, d)
    } else if (root.activeTool === "eraser") {
      root.eraserRadius = Model.clampEraserRadius(root.eraserRadius + d * 4)
    } else {
      root.penWidth = Model.stepStrokeWidth("pen", root.penWidth, d)
    }
  }

  function cycleSize() {
    if (root.activeTool === "highlighter") {
      root.highlighterWidth = Model.cycleStrokeWidth("highlighter", root.highlighterWidth)
    } else if (root.activeTool === "eraser") {
      root.eraserRadius = Model.cycleEraserRadius(root.eraserRadius)
    } else {
      root.penWidth = Model.cycleStrokeWidth("pen", root.penWidth)
    }
  }

  function toggleBoardTheme() {
    root.boardTheme = root.boardTheme === "light" ? "dark" : "light"
    root.canvasRevision++
    root.scheduleBoardSave()
  }

  function toggleBoardGrid() {
    root.boardGrid = !root.boardGrid
    root.scheduleBoardSave()
  }

  function pushDelta(isBoard, entry) {
    var current = (isBoard ? root.boardUndo : root.screenUndo).slice()
    current.push(entry)
    if (current.length > Model.MAX_HISTORY) current.shift()
    if (isBoard) {
      root.boardUndo = current
      root.boardRedo = []
    } else {
      root.screenUndo = current
      root.screenRedo = []
    }
  }

  function totalBoardPoints(items) {
    var sum = 0
    if (!Array.isArray(items)) return 0
    for (var i = 0; i < items.length; i++) {
      var it = items[i]
      if (!it) continue
      if (it.kind === "stroke" && Array.isArray(it.points)) sum += it.points.length
      else sum += 1
    }
    return sum
  }

  function commitItem(rawItem) {
    var copy = Model.cloneItem(rawItem)
    if (!copy) return ""
    if (copy.kind === "stroke" && copy.points.length > 2) {
      copy.points = Model.simplifyPoints(copy.points, 0.6)
    }
    var isBoard = root.whiteboardActive
    var list = (isBoard ? root.boardItems : root.screenItems).slice()
    if (list.length >= Model.MAX_ITEMS) {
      root.notifyDesktop(
        root.tr("notify.itemLimit", "Canvas limit reached"),
        root.tr("notify.itemLimitDetail", "Maximum %1 items per layer").arg(String(Model.MAX_ITEMS)),
        "\u{F0156}"
      )
      return ""
    }
    var addedPts = (copy.kind === "stroke" && Array.isArray(copy.points)) ? copy.points.length : 1
    if (root.totalBoardPoints(list) + addedPts > Model.MAX_BOARD_TOTAL_POINTS) {
      root.notifyDesktop(
        root.tr("notify.itemLimit", "Canvas limit reached"),
        root.tr("notify.pointLimitDetail", "Board point limit reached; clear or start a new board"),
        "\u{F0156}"
      )
      return ""
    }
    if (!copy.id) {
      copy.id = root.allocateItemId()
    }
    list.push(copy)
    if (isBoard) {
      root.boardItems = list
      root.scheduleBoardSave()
    } else {
      root.screenItems = list
    }
    root.pushDelta(isBoard, { op: "add", item: Model.cloneItem(copy) })
    root.canvasRevision++
    return copy.id
  }

  function commitStroke(stroke) {
    if (!stroke) return ""
    stroke.kind = "stroke"
    return root.commitItem(stroke)
  }

  function createStickyAt(wx, wy) {
    var item = {
      kind: "sticky",
      colorId: root.stickyColor,
      x: wx - Model.STICKY_DEFAULT_W * 0.5,
      y: wy - Model.STICKY_DEFAULT_H * 0.5,
      w: Model.STICKY_DEFAULT_W,
      h: Model.STICKY_DEFAULT_H,
      text: ""
    }
    var id = root.commitItem(item)
    root.selectItem(id)
    return id
  }

  function createTextAt(wx, wy) {
    var item = {
      kind: "text",
      colorId: root.penColor,
      x: wx,
      y: wy - Model.TEXT_DEFAULT_SIZE * 0.6,
      fontSize: Model.TEXT_DEFAULT_SIZE,
      text: ""
    }
    var id = root.commitItem(item)
    root.selectItem(id)
    return id
  }

  function duplicateSelected() {
    if (!root.whiteboardActive || root.selectedItemIds.length === 0) return ""
    var sels = root.selectedItemsList()
    if (sels.length === 0) return ""
    var offset = 24 / Math.max(0.2, root.boardZoom)
    var created = []
    var createdIds = []
    var list = root.boardItems.slice()
    for (var i = 0; i < sels.length; i++) {
      if (list.length >= Model.MAX_ITEMS) {
        root.notifyDesktop(
          root.tr("notify.itemLimit", "Canvas limit reached"),
          root.tr("notify.itemLimitDetail", "Maximum %1 items per layer").arg(String(Model.MAX_ITEMS)),
          "\u{F0156}"
        )
        break
      }
      var moved = Model.translateItem(sels[i], offset, offset)
      if (!moved) continue
      moved.id = root.allocateItemId()
      list.push(moved)
      created.push(Model.cloneItem(moved))
      createdIds.push(moved.id)
    }
    if (created.length === 0) return ""
    root.boardItems = list
    root.scheduleBoardSave()
    if (created.length === 1) {
      root.pushDelta(true, { op: "add", item: created[0] })
    } else {
      root.pushDelta(true, { op: "addMany", items: created })
    }
    root.setSelectedIds(createdIds)
    return createdIds[createdIds.length - 1]
  }

  function reorderSelected(toFront) {
    if (!root.whiteboardActive || root.selectedItemIds.length === 0) return false
    var list = root.boardItems.slice()
    if (root.selectedItemIds.length === 1) {
      var sid = root.selectedItemIds[0]
      var fromIdx = -1
      for (var i = 0; i < list.length; i++) {
        if (list[i] && list[i].id === sid) {
          fromIdx = i
          break
        }
      }
      if (fromIdx === -1) return false
      var toIdx = toFront ? (list.length - 1) : 0
      if (fromIdx === toIdx) return false
      var moved = list.splice(fromIdx, 1)[0]
      list.splice(toIdx, 0, moved)
      root.boardItems = list
      root.pushDelta(true, { op: "reorder", id: moved.id, fromIndex: fromIdx, toIndex: toIdx })
      root.scheduleBoardSave()
      root.canvasRevision++
      return true
    }
    var wanted = Model.newIdSet()
    for (var k = 0; k < root.selectedItemIds.length; k++) wanted[root.selectedItemIds[k]] = true
    var prevOrderIds = []
    var picked = []
    var rest = []
    for (var j = 0; j < list.length; j++) {
      if (!list[j]) continue
      prevOrderIds.push(list[j].id)
      if (wanted[list[j].id]) picked.push(list[j])
      else rest.push(list[j])
    }
    if (picked.length === 0) return false
    var reordered = toFront ? rest.concat(picked) : picked.concat(rest)
    var nextOrderIds = []
    var changed = false
    for (var n = 0; n < reordered.length; n++) {
      nextOrderIds.push(reordered[n].id)
      if (nextOrderIds[n] !== prevOrderIds[n]) changed = true
    }
    if (!changed) return false
    root.boardItems = reordered
    root.pushDelta(true, { op: "reorderMany", prevOrderIds: prevOrderIds, nextOrderIds: nextOrderIds })
    root.scheduleBoardSave()
    root.canvasRevision++
    return true
  }

  function bringSelectedToFront() {
    return root.reorderSelected(true)
  }

  function sendSelectedToBack() {
    return root.reorderSelected(false)
  }

  function insertImportedImages(imagesList, centerWX, centerWY) {
    if (!Array.isArray(imagesList) || imagesList.length === 0 || root.sessionLocked) return 0
    if (!root.whiteboardActive) root.setWhiteboard(true)
    var z = Math.max(0.2, root.boardZoom)
    var cx = isFinite(Number(centerWX)) ? Number(centerWX) : (root.boardViewWidth * 0.5 - root.boardPanX) / z
    var cy = isFinite(Number(centerWY)) ? Number(centerWY) : (root.boardViewHeight * 0.5 - root.boardPanY) / z
    var lastId = ""
    var added = 0
    for (var i = 0; i < imagesList.length; i++) {
      var entry = imagesList[i]
      if (!entry || !Model.isSafeAssetPath(entry.path, root.assetsDir)) continue
      var sz = Model.computeInitialImageSize(entry.w, entry.h, Model.IMAGE_MAX_INIT_DIM)
      var worldW = Math.max(Model.IMAGE_MIN_SIZE, Model.round1(sz.w / z))
      var worldH = Math.max(Model.IMAGE_MIN_SIZE, Model.round1(sz.h / z))
      var stagger = i * (28 / z)
      var imgItem = {
        kind: "image",
        path: entry.path,
        x: cx - worldW * 0.5 + stagger,
        y: cy - worldH * 0.5 + stagger,
        w: worldW,
        h: worldH,
        naturalW: Math.max(1, Number(entry.w) || sz.w),
        naturalH: Math.max(1, Number(entry.h) || sz.h)
      }
      var id = root.commitItem(imgItem)
      if (id) {
        lastId = id
        added++
      }
    }
    if (lastId) {
      root.activeTool = "cursor"
      root.selectItem(lastId)
    }
    return added
  }

  function pasteImageFromClipboard(targetWX, targetWY) {
    if (pasteImgProc.running || root.sessionLocked || !root.hasHomeDir) return false
    root.pendingPasteJob = {
      boardId: root.activeBoardId,
      hasTarget: isFinite(Number(targetWX)) && isFinite(Number(targetWY)),
      wx: Number(targetWX),
      wy: Number(targetWY)
    }
    pasteImgProc.command = ["/usr/bin/python3", root.helperScriptPath, "paste-image", root.assetsDir]
    pasteImgProc.running = true
    return true
  }

  function importImageFiles(paths, targetWX, targetWY) {
    if (importImgProc.running || root.sessionLocked || !root.hasHomeDir || !Array.isArray(paths) || paths.length === 0) return false
    var cleaned = []
    for (var i = 0; i < paths.length && cleaned.length < 32; i++) {
      var p = String(paths[i] || "")
      if (p && p.charAt(0) === "/") cleaned.push(p)
    }
    if (cleaned.length === 0) return false
    var skippedExtra = Math.max(0, paths.length - 32)
    root.pendingImportJob = {
      boardId: root.activeBoardId,
      hasTarget: isFinite(Number(targetWX)) && isFinite(Number(targetWY)),
      wx: Number(targetWX),
      wy: Number(targetWY),
      skippedExtra: skippedExtra
    }
    importImgProc.command = ["/usr/bin/python3", root.helperScriptPath, "import-image", root.assetsDir].concat(cleaned)
    importImgProc.running = true
    return true
  }

  function pickImagesFromDialog() {
    if (filePickerProc.running || root.sessionLocked || !root.hasHomeDir) return false
    root.pickingFile = true
    root.filePickerMode = "portal"
    filePickerProc.command = [
      "omarchy-file-select",
      "--title", root.tr("dialog.insertImage", "Insert image"),
      "--multiple",
      "--extensions", "png jpg jpeg webp svg gif bmp"
    ]
    filePickerProc.running = true
    return true
  }

  function buildExportStem() {
    root.exportSeq = root.exportSeq + 1
    var slug = Model.sanitizeBoardId(root.activeBoardName) || "board"
    var d = new Date()
    function pad2(n) { return n < 10 ? "0" + n : String(n) }
    function pad3(n) { return n < 10 ? "00" + n : (n < 100 ? "0" + n : String(n)) }
    var stamp = d.getFullYear() + pad2(d.getMonth() + 1) + pad2(d.getDate())
      + "-" + pad2(d.getHours()) + pad2(d.getMinutes()) + pad2(d.getSeconds())
      + "-" + pad3(d.getMilliseconds()) + "-" + String(root.exportSeq)
    return slug + "-" + stamp
  }

  function utf8ByteLength(value) {
    var s = String(value === undefined || value === null ? "" : value)
    var total = 0
    for (var i = 0; i < s.length; i++) {
      var code = s.charCodeAt(i)
      if (code < 0x80) {
        total += 1
      } else if (code < 0x800) {
        total += 2
      } else if (code >= 0xD800 && code <= 0xDBFF && i + 1 < s.length) {
        var next = s.charCodeAt(i + 1)
        if (next >= 0xDC00 && next <= 0xDFFF) {
          total += 4
          i++
        } else {
          total += 3
        }
      } else {
        total += 3
      }
    }
    return total
  }

  function pendingExportBytes() {
    var total = 0
    for (var i = 0; i < root.exportQueue.length; i++) {
      total += Number(root.exportQueue[i].bytes) || 0
    }
    return total
  }

  function drainExportQueue() {
    if (exportPostProc.running || root.exportQueue.length === 0) return
    var q = root.exportQueue.slice()
    var job = q.shift()
    root.exportQueue = q
    root.pendingExportMode = String(job.mode || "svg")
    root.activeExportJobJson = String(job.json || "")
    root.activeExportJobBytes = Number(job.bytes) || 0
    exportPostProc.running = true
  }

  function startBoardExport(mode) {
    if (!root.hasHomeDir) return ""
    var m = mode === "png" ? "png" : "svg"
    var activeCount = exportPostProc.running ? 1 : 0
    if (activeCount + root.exportQueue.length >= root.maxPendingExports) {
      root.notifyDesktop(
        root.tr("notify.exportBusy", "Export busy"),
        root.tr("notify.exportBusyDetail", "Too many active or pending exports, try again shortly"),
        "\u{F0156}"
      )
      return ""
    }
    var stem = root.buildExportStem()
    var outPath = root.exportDir + "/" + stem + (m === "png" ? ".png" : ".svg")
    var bgHex = root.boardTheme === "light" ? "#F8F9FA" : "#111318"
    var svg = Model.exportBoardSvg({
      boardTheme: root.boardTheme,
      boardGrid: root.boardGrid,
      backgroundHex: bgHex,
      items: root.boardItems,
      maxBytes: root.maxExportSvgBytes
    })
    if (!svg || svg.length > root.maxExportSvgBytes || (svg.length * 3 > root.maxExportSvgBytes && root.utf8ByteLength(svg) > root.maxExportSvgBytes)) {
      root.notifyDesktop(
        root.tr("notify.exportFailed", "Export failed"),
        root.tr("notify.svgLimitDetail", "Board SVG exceeds the 20 MB limit"),
        "\u{F0156}"
      )
      return ""
    }
    var jobJson = JSON.stringify({ mode: m, outPath: outPath, scale: 2, svg: svg })
    var jobBytes = root.utf8ByteLength(jobJson) + 1
    if (jobBytes > root.maxExportJobBytes) {
      root.notifyDesktop(
        root.tr("notify.exportFailed", "Export failed"),
        root.tr("notify.exportJobLimitDetail", "Export request exceeds the 24 MB limit"),
        "\u{F0156}"
      )
      return ""
    }
    if (root.activeExportJobBytes + root.pendingExportBytes() + jobBytes > root.maxPendingExportBytes) {
      root.notifyDesktop(
        root.tr("notify.exportBusy", "Export busy"),
        root.tr("notify.exportQueueFull", "Pending export queue is full, try again shortly"),
        "\u{F0156}"
      )
      return ""
    }
    var q = root.exportQueue.slice()
    q.push({ mode: m, outPath: outPath, bytes: jobBytes, json: jobJson })
    root.exportQueue = q
    root.drainExportQueue()
    return outPath
  }

  function exportBoardSvg() {
    return root.startBoardExport("svg")
  }

  function exportBoardPng() {
    return root.startBoardExport("png")
  }

  function moveItemsBy(ids, dx, dy) {
    if (!Array.isArray(ids) || ids.length === 0 || (!dx && !dy)) return
    var wanted = Model.newIdSet()
    for (var k = 0; k < ids.length; k++) wanted[String(ids[k])] = true
    var isBoard = root.whiteboardActive
    var list = (isBoard ? root.boardItems : root.screenItems).slice()
    var changed = false
    for (var i = 0; i < list.length; i++) {
      if (list[i] && wanted[list[i].id]) {
        list[i] = Model.translateItem(list[i], dx, dy)
        changed = true
      }
    }
    if (!changed) return
    if (isBoard) root.boardItems = list
    else root.screenItems = list
    root.canvasRevision++
  }

  function moveItemBy(id, dx, dy) {
    if (!id) return
    root.moveItemsBy([id], dx, dy)
  }

  function commitItemsMove(ids, totalDx, totalDy) {
    if (!Array.isArray(ids) || ids.length === 0) return
    if (Math.abs(totalDx) < 0.5 && Math.abs(totalDy) < 0.5) return
    var isBoard = root.whiteboardActive
    if (ids.length === 1) {
      root.pushDelta(isBoard, { op: "move", id: ids[0], dx: Model.round1(totalDx), dy: Model.round1(totalDy) })
    } else {
      root.pushDelta(isBoard, { op: "moveMany", ids: ids.slice(), dx: Model.round1(totalDx), dy: Model.round1(totalDy) })
    }
    if (isBoard) root.scheduleBoardSave()
  }

  function commitItemMove(id, totalDx, totalDy) {
    if (!id) return
    root.commitItemsMove([id], totalDx, totalDy)
  }

  function nudgeSelected(dx, dy) {
    if (!root.whiteboardActive || root.selectedItemIds.length === 0) return false
    var ids = root.selectedItemIds.slice()
    root.moveItemsBy(ids, dx, dy)
    root.commitItemsMove(ids, dx, dy)
    return true
  }

  function replaceItemLive(id, updatedItem, explicitIsBoard) {
    var copy = Model.cloneItem(updatedItem)
    if (!id || !copy) return
    copy.id = id
    var isBoard = explicitIsBoard !== undefined ? !!explicitIsBoard : root.whiteboardActive
    var list = (isBoard ? root.boardItems : root.screenItems).slice()
    for (var i = list.length - 1; i >= 0; i--) {
      if (list[i] && list[i].id === id) {
        list[i] = copy
        break
      }
    }
    if (isBoard) root.boardItems = list
    else root.screenItems = list
    root.canvasRevision++
  }

  function commitItemUpdate(id, prevItem, nextItem, explicitIsBoard) {
    var prev = Model.cloneItem(prevItem)
    var next = Model.cloneItem(nextItem)
    if (!id || !prev || !next) return
    prev.id = id
    next.id = id
    var isBoard = explicitIsBoard !== undefined ? !!explicitIsBoard : root.whiteboardActive
    if (JSON.stringify(prev) === JSON.stringify(next)) return
    root.replaceItemLive(id, next, isBoard)
    root.pushDelta(isBoard, { op: "update", id: id, prev: prev, next: next })
    if (isBoard) root.scheduleBoardSave()
  }

  function discardLastUndoIfAdd(id, isBoard) {
    var stack = (isBoard ? root.boardUndo : root.screenUndo).slice()
    if (stack.length === 0) return
    var top = stack[stack.length - 1]
    if (top && top.op === "add" && top.item && top.item.id === id) {
      stack.pop()
      if (isBoard) root.boardUndo = stack
      else root.screenUndo = stack
    }
  }

  function deleteItemById(id, recordUndo, explicitIsBoard) {
    if (!id) return false
    var shouldUndo = recordUndo !== false
    var isBoard = explicitIsBoard !== undefined ? !!explicitIsBoard : root.whiteboardActive
    var current = isBoard ? root.boardItems : root.screenItems
    var removedEntries = []
    var remaining = []
    for (var i = 0; i < current.length; i++) {
      if (current[i] && current[i].id === id) {
        removedEntries.push({ index: i, item: Model.cloneItem(current[i]) })
      } else {
        remaining.push(current[i])
      }
    }
    if (removedEntries.length === 0) return false
    if (isBoard) {
      root.boardItems = remaining
      root.scheduleBoardSave()
    } else {
      root.screenItems = remaining
    }
    if (shouldUndo) {
      root.pushDelta(isBoard, { op: "remove", entries: removedEntries })
    } else {
      root.discardLastUndoIfAdd(id, isBoard)
    }
    if (root.isItemSelected(id)) {
      root.setSelectedIds(root.selectedItemIds.filter(function(x) { return x !== id }))
    } else {
      root.canvasRevision++
    }
    return true
  }

  function deleteSelectedItems() {
    if (!root.whiteboardActive || root.selectedItemIds.length === 0) return false
    var wanted = Model.newIdSet()
    for (var k = 0; k < root.selectedItemIds.length; k++) wanted[root.selectedItemIds[k]] = true
    var current = root.boardItems
    var removedEntries = []
    var remaining = []
    for (var i = 0; i < current.length; i++) {
      if (current[i] && wanted[current[i].id]) {
        removedEntries.push({ index: i, item: Model.cloneItem(current[i]) })
      } else {
        remaining.push(current[i])
      }
    }
    if (removedEntries.length === 0) return false
    root.boardItems = remaining
    root.pushDelta(true, { op: "remove", entries: removedEntries })
    root.scheduleBoardSave()
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.canvasRevision++
    return true
  }

  function beginEraseBatch() {
    var list = root.whiteboardActive ? root.boardItems : root.screenItems
    var indexMap = Model.newIdSet()
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].id) indexMap[list[i].id] = i
    }
    root.eraseBaseItems = indexMap
    root.pendingEraseEntries = []
  }

  function eraseAt(wx, wy, radius) {
    var isBoard = root.whiteboardActive
    var current = isBoard ? root.boardItems : root.screenItems
    if (!current || current.length === 0) return false
    var baseIdx = root.eraseBaseItems
    var remaining = []
    var batch = root.pendingEraseEntries.slice()
    var removed = false
    for (var i = 0; i < current.length; i++) {
      var cand = current[i]
      var isProtected = !cand || cand.kind === "image" || (cand.kind === "shape" && cand.shape === "frame")
      if (!isProtected && Model.itemHitTest(cand, wx, wy, radius)) {
        var origIdx = (baseIdx && baseIdx[cand.id] !== undefined) ? baseIdx[cand.id] : i
        batch.push({ index: origIdx, item: Model.cloneItem(cand) })
        if (root.isItemSelected(cand.id)) {
          root.selectedItemIds = root.selectedItemIds.filter(function(x) { return x !== cand.id })
          root.selectedItemId = root.selectedItemIds.length > 0 ? root.selectedItemIds[root.selectedItemIds.length - 1] : ""
        }
        removed = true
      } else {
        remaining.push(cand)
      }
    }
    if (!removed) return false
    root.pendingEraseEntries = batch
    if (isBoard) {
      root.boardItems = remaining
      root.scheduleBoardSave()
    } else {
      root.screenItems = remaining
    }
    root.canvasRevision++
    return true
  }

  function endEraseBatch() {
    if (root.pendingEraseEntries.length > 0) {
      root.pushDelta(root.whiteboardActive, { op: "remove", entries: root.pendingEraseEntries.slice() })
      root.pendingEraseEntries = []
    }
    root.eraseBaseItems = []
  }

  function undo() {
    var isBoard = root.whiteboardActive
    var undoStack = (isBoard ? root.boardUndo : root.screenUndo).slice()
    if (undoStack.length === 0) return false
    var redoStack = (isBoard ? root.boardRedo : root.screenRedo).slice()
    var entry = undoStack.pop()
    redoStack.push(entry)
    if (redoStack.length > Model.MAX_HISTORY) redoStack.shift()
    var nextItems = Model.applyHistoryEntry(isBoard ? root.boardItems : root.screenItems, entry, true)
    if (isBoard) {
      root.boardUndo = undoStack
      root.boardRedo = redoStack
      root.boardItems = nextItems
      root.scheduleBoardSave()
    } else {
      root.screenUndo = undoStack
      root.screenRedo = redoStack
      root.screenItems = nextItems
    }
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.canvasRevision++
    return true
  }

  function redo() {
    var isBoard = root.whiteboardActive
    var redoStack = (isBoard ? root.boardRedo : root.screenRedo).slice()
    if (redoStack.length === 0) return false
    var undoStack = (isBoard ? root.boardUndo : root.screenUndo).slice()
    var entry = redoStack.pop()
    undoStack.push(entry)
    if (undoStack.length > Model.MAX_HISTORY) undoStack.shift()
    var nextItems = Model.applyHistoryEntry(isBoard ? root.boardItems : root.screenItems, entry, false)
    if (isBoard) {
      root.boardUndo = undoStack
      root.boardRedo = redoStack
      root.boardItems = nextItems
      root.scheduleBoardSave()
    } else {
      root.screenUndo = undoStack
      root.screenRedo = redoStack
      root.screenItems = nextItems
    }
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.canvasRevision++
    return true
  }

  function clearActive() {
    var isBoard = root.whiteboardActive
    var current = isBoard ? root.boardItems : root.screenItems
    if (!current || current.length === 0) return false
    root.pushDelta(isBoard, { op: "clear", items: Model.cloneItems(current) })
    if (isBoard) {
      root.boardItems = []
      root.scheduleBoardSave()
    } else {
      root.screenItems = []
    }
    root.selectedItemIds = []
    root.selectedItemId = ""
    root.canvasRevision++
    return true
  }

  function setBoardViewport(w, h) {
    var nw = Number(w) || 0
    var nh = Number(h) || 0
    if (nw > 0) root.boardViewWidth = nw
    if (nh > 0) root.boardViewHeight = nh
  }

  function setBoardZoomAt(nextZoom, pivotX, pivotY) {
    var clamped = Model.clampBoardZoom(nextZoom)
    var px = isFinite(Number(pivotX)) ? Number(pivotX) : root.boardViewWidth * 0.5
    var py = isFinite(Number(pivotY)) ? Number(pivotY) : root.boardViewHeight * 0.5
    var pan = Model.computeZoomedPan(root.boardZoom, root.boardPanX, root.boardPanY, clamped, px, py)
    root.boardZoom = clamped
    root.boardPanX = pan.x
    root.boardPanY = pan.y
    root.canvasRevision++
    root.scheduleBoardSave()
  }

  function setBoardPan(panX, panY) {
    var pan = Model.clampBoardPan(panX, panY)
    root.boardPanX = pan.x
    root.boardPanY = pan.y
    root.scheduleBoardSave()
  }

  function panBoardBy(dx, dy) {
    root.setBoardPan(root.boardPanX + (Number(dx) || 0), root.boardPanY + (Number(dy) || 0))
  }

  function fitBoardToContent() {
    var cam = Model.computeFitCamera(root.boardItems, root.boardViewWidth, root.boardViewHeight, 80)
    root.boardZoom = cam.zoom
    root.boardPanX = cam.panX
    root.boardPanY = cam.panY
    root.canvasRevision++
    root.scheduleBoardSave()
  }

  function resetBoardCamera() {
    root.boardZoom = 1.0
    root.boardPanX = 0
    root.boardPanY = 0
    root.canvasRevision++
    root.scheduleBoardSave()
  }

  function refreshZoom() {
    if (!zoomReadProc.running && !zoomWriteProc.running) {
      zoomReadProc.running = true
    }
    if (!root.initialZoomDisableAaKnown && !zoomAaReadProc.running) {
      zoomAaReadProc.running = true
    }
  }

  function zoomWriteCommand(factor) {
    var formatted = Model.formatZoomValue(factor)
    if (root.zoomWriteMode === "keyword") {
      return ["hyprctl", "keyword", "cursor:zoom_factor", formatted]
    }
    var disableAa = (root.crispIntegerZoom && Model.isIntegerZoom(factor))
      ? true
      : (root.initialZoomDisableAaKnown ? root.initialZoomDisableAa : false)
    return ["hyprctl", "eval", "hl.config({ cursor = { zoom_factor = " + formatted + ", zoom_disable_aa = " + (disableAa ? "true" : "false") + " } })"]
  }

  function applyCompositorZoom(factor) {
    var clamped = Model.clampZoom(factor)
    if (zoomWriteProc.running) {
      root.hasPendingZoom = true
      root.pendingZoomFactor = clamped
      return
    }
    root.hasPendingZoom = false
    root.lastSentZoom = clamped
    zoomWriteProc.command = root.zoomWriteCommand(clamped)
    zoomWriteProc.running = true
  }

  function setScreenZoom(factor) {
    var clamped = Model.clampZoom(factor)
    root.zoomFactor = clamped
    if (!(root.overlayOpen && root.whiteboardActive)) {
      root.applyCompositorZoom(clamped)
    }
  }

  function setZoom(factor) {
    if (root.overlayOpen && root.whiteboardActive) {
      root.setBoardZoomAt(factor, root.boardViewWidth * 0.5, root.boardViewHeight * 0.5)
      return
    }
    root.setScreenZoom(factor)
  }

  function zoomByFactor(mult, pivotX, pivotY) {
    var m = Number(mult)
    if (!isFinite(m) || m <= 0) return
    if (root.overlayOpen && root.whiteboardActive) {
      root.setBoardZoomAt(root.boardZoom * m, pivotX, pivotY)
    } else {
      root.setScreenZoom(root.zoomFactor * m)
    }
  }

  function zoomIn(pivotX, pivotY) {
    if (root.overlayOpen && root.whiteboardActive) {
      root.setBoardZoomAt(Model.nextBoardZoomIn(root.boardZoom), pivotX, pivotY)
      return
    }
    root.setScreenZoom(Model.nextZoomIn(root.zoomFactor))
  }

  function zoomOut(pivotX, pivotY) {
    if (root.overlayOpen && root.whiteboardActive) {
      root.setBoardZoomAt(Model.nextBoardZoomOut(root.boardZoom), pivotX, pivotY)
      return
    }
    root.setScreenZoom(Model.nextZoomOut(root.zoomFactor))
  }

  function zoomReset() {
    if (root.overlayOpen && root.whiteboardActive) {
      root.resetBoardCamera()
      return
    }
    root.setScreenZoom(Model.MIN_ZOOM)
  }

  function statusJson() {
    return JSON.stringify({
      overlayOpen: root.overlayOpen,
      whiteboardActive: root.whiteboardActive,
      activeBoardId: root.activeBoardId,
      activeBoardName: root.activeBoardName,
      boardCount: root.boardsList.length,
      boardDirty: root.boardDirty,
      boardTheme: root.boardTheme,
      boardGrid: root.boardGrid,
      activeTool: root.activeTool,
      activeShape: root.activeShape,
      activeShapeFill: root.activeShapeFill,
      activeColor: root.activeColorId,
      penWidth: root.penWidth,
      highlighterWidth: root.highlighterWidth,
      eraserRadius: root.eraserRadius,
      zoomFactor: root.zoomFactor,
      boardZoom: root.boardZoom,
      boardPanX: root.boardPanX,
      boardPanY: root.boardPanY,
      effectiveZoom: root.effectiveZoom,
      crispIntegerZoom: root.crispIntegerZoom,
      spotlightLocked: root.spotlightLocked,
      spotlightRadius: root.spotlightRadius,
      strokeCount: root.strokeCount,
      itemCount: root.strokeCount,
      boardItemCount: root.boardItemCount,
      boardLoaded: root.boardLoaded,
      boardWritable: root.boardWritable,
      boardLoadError: root.boardLoadError,
      indexWritable: root.indexWritable,
      indexLoadError: root.indexLoadError,
      pendingExports: root.exportQueue.length,
      lastExportPath: root.lastExportPath,
      canUndo: root.canUndo,
      canRedo: root.canRedo
    })
  }

  Component.onCompleted: {
    if (root.hasHomeDir) ensureDirProc.running = true
    else root.dirsReady = true
    root.refreshZoom()
  }

  Component.onDestruction: {
    if (root.boardDirty) root.writeBoardNow()
    if (root.zoomFactor > 1.01 || root.lastSentZoom > 1.01) {
      Quickshell.execDetached(root.zoomWriteCommand(Model.MIN_ZOOM))
    }
  }

  Process {
    id: ensureDirProc
    running: false
    command: ["mkdir", "-p", "--", root.boardsDir, root.assetsDir, root.exportDir]
    onExited: root.dirsReady = true
    onRunningChanged: {
      if (!running && !root.dirsReady) root.dirsReady = true
    }
  }

  FileView {
    id: legacyBoardFile
    path: root.dirsReady && root.hasHomeDir ? root.legacyBoardFilePath : ""
    preload: root.dirsReady && root.hasHomeDir
    watchChanges: false
    printErrors: false
    onLoaded: {
      root.legacyBoardText = text()
      root.legacyBoardChecked = true
      if (root.indexFileMissing && root.defaultBoardFileMissing && root.boardLoaded && root.boardWritable && root.activeBoardId === "default" && root.boardItems.length === 0) {
        var parsedLegacy = Model.parseBoardState(root.legacyBoardText)
        if (parsedLegacy.ok && parsedLegacy.items.length > 0) {
          root.loadBoardFromText(root.legacyBoardText)
          root.defaultBoardFileMissing = false
          root.saveBoardNow()
        }
      }
    }
    onLoadFailed: function(error) {
      root.legacyBoardText = ""
      root.legacyBoardChecked = true
      if (error !== FileViewError.FileNotFound) {
        console.warn("omarchy-whiteboard: legacy board.json unreadable:", FileViewError.toString(error))
      }
    }
  }

  FileView {
    id: indexFile
    path: root.dirsReady && root.hasHomeDir ? root.indexFilePath : ""
    preload: root.dirsReady && root.hasHomeDir
    watchChanges: false
    atomicWrites: true
    printErrors: false
    onLoaded: {
      var parsed = Model.parseBoardIndex(text())
      if (parsed.ok) {
        root.boardsList = parsed.boards
        root.activeBoardId = parsed.activeBoardId
        root.boardSeqCounter = parsed.boards.length + 1
        root.indexFileMissing = false
        root.indexWritable = true
        root.indexLoadError = ""
      } else {
        root.indexFileMissing = false
        root.indexWritable = false
        root.indexLoadError = "invalid"
        root.notifyDesktop(
          root.tr("notify.indexUnreadable", "Board index unreadable"),
          root.tr("notify.preservingIndex", "Preserving existing index.json (%1)").arg("invalid"),
          "\u{F0156}"
        )
      }
      root.indexLoaded = true
    }
    onLoadFailed: function(error) {
      if (error === FileViewError.FileNotFound) {
        root.indexFileMissing = true
        root.indexWritable = true
        root.indexLoadError = ""
      } else {
        root.indexFileMissing = false
        root.indexWritable = false
        root.indexLoadError = FileViewError.toString(error)
        root.notifyDesktop(
          root.tr("notify.indexUnreadable", "Board index unreadable"),
          root.tr("notify.preservingIndex", "Preserving existing index.json (%1)").arg(root.indexLoadError),
          "\u{F0156}"
        )
      }
      root.indexLoaded = true
    }
    onSaved: {
      root.indexFileMissing = false
      if (root.pendingDeleteAfterIndexSave.length > 0) {
        var nextQ = root.deleteBoardQueue.concat(root.pendingDeleteAfterIndexSave)
        root.pendingDeleteAfterIndexSave = []
        root.deleteBoardQueue = nextQ
        Qt.callLater(root.drainDeleteBoardQueue)
      }
    }
    onSaveFailed: function(error) {
      root.pendingDeleteAfterIndexSave = []
      root.notifyDesktop(
        root.tr("notify.indexSaveFailed", "Board index save failed"),
        root.tr("notify.saveFailedDetail", "Could not write %1 (%2)").arg("index.json").arg(FileViewError.toString(error)),
        "\u{F0156}"
      )
    }
  }

  FileView {
    id: boardFile
    path: root.indexLoaded ? root.currentBoardFilePath : ""
    preload: root.indexLoaded
    watchChanges: false
    atomicWrites: true
    printErrors: false
    onLoaded: {
      if (root.activeBoardId === "default") root.defaultBoardFileMissing = false
      if (root.pendingNewBoardId !== "" && root.pendingNewBoardId === root.activeBoardId) {
        if (root.loadBoardFromText(text())) {
          root.ensurePendingNewBoardRegistered()
          root.writeIndexNow()
        } else {
          root.pendingNewBoardId = ""
          root.pendingNewBoardName = ""
        }
        return
      }
      root.loadBoardFromText(text())
    }
    onLoadFailed: function(error) {
      if (error === FileViewError.FileNotFound) {
        if (root.activeBoardId === "default") root.defaultBoardFileMissing = true
        if (root.pendingNewBoardId !== "" && root.pendingNewBoardId === root.activeBoardId) {
          root.resetEmptyBoardState()
          root.ensurePendingNewBoardRegistered()
          root.saveBoardNow()
          return
        }
        if (root.activeBoardId === "default" && root.indexFileMissing && root.legacyBoardText !== "") {
          var parsedLegacy = Model.parseBoardState(root.legacyBoardText)
          if (parsedLegacy.ok) {
            root.loadBoardFromText(root.legacyBoardText)
            root.defaultBoardFileMissing = false
            root.saveBoardNow()
            return
          }
        }
        root.resetEmptyBoardState()
        return
      }
      if (root.activeBoardId === "default") root.defaultBoardFileMissing = false
      if (root.pendingNewBoardId !== "" && root.pendingNewBoardId === root.activeBoardId) {
        root.pendingNewBoardId = ""
        root.pendingNewBoardName = ""
      }
      root.markBoardUnreadable(FileViewError.toString(error))
    }
    onSaved: {
      if (root.boardEditSeq === root.boardWritingEditSeq) {
        root.boardDirty = false
      }
      if (root.activeBoardId === "default") root.defaultBoardFileMissing = false
      if (root.pendingBoardAction) {
        Qt.callLater(root.applyPendingBoardAction)
      }
    }
    onSaveFailed: function(error) {
      root.boardDirty = true
      root.pendingBoardAction = null
      root.notifyDesktop(
        root.tr("notify.boardSaveFailed", "Board save failed"),
        root.tr("notify.saveFailedDetail", "Could not write %1 (%2)").arg(root.activeBoardId + ".json").arg(FileViewError.toString(error)),
        "\u{F0156}"
      )
    }
  }

  Process {
    id: exportPostProc
    running: false
    stdinEnabled: true
    command: ["/usr/bin/python3", root.helperScriptPath, "export-stdin"]
    stdout: StdioCollector {
      id: exportPostStdout
      waitForEnd: true
    }
    onStarted: {
      if (root.activeExportJobJson !== "") {
        var payload = root.activeExportJobJson + "\n"
        root.activeExportJobJson = ""
        exportPostProc.write(payload)
      } else {
        exportPostProc.write("\n")
      }
    }
    onRunningChanged: {
      if (!running && root.activeExportJobJson !== "") {
        root.pendingExportMode = ""
        root.activeExportJobJson = ""
        root.activeExportJobBytes = 0
        Qt.callLater(root.drainExportQueue)
      }
    }
    onExited: function(exitCode) {
      var mode = root.pendingExportMode
      root.pendingExportMode = ""
      root.activeExportJobJson = ""
      root.activeExportJobBytes = 0
      var out = String(exportPostStdout.text || "").trim()
      var ok = false
      var errCode = ""
      try {
        var parsed = JSON.parse(out)
        if (exitCode === 0 && parsed && parsed.ok && parsed.path) {
          root.lastExportPath = String(parsed.path)
          var shortPath = root.lastExportPath.replace(root.homeDir, "~")
          root.notifyDesktop(
            mode === "png"
              ? root.tr("notify.exportedPng", "Exported lossless PNG")
              : root.tr("notify.exportedSvg", "Exported vector SVG"),
            shortPath,
            mode === "png" ? "\u{F021F}" : "\u{F0721}"
          )
          ok = true
        } else if (parsed && parsed.error) {
          errCode = String(parsed.error)
        }
      } catch (e) {
        // Fall through to failure notice.
      }
      if (!ok) {
        var detail = root.tr("notify.exportPermDetail", "Check ~/Pictures/omarchy-whiteboard permissions")
        if (errCode === "image_too_large") detail = root.tr("notify.embedTooLarge", "An embedded image exceeds the 20 MB limit")
        else if (errCode === "export_too_large") detail = root.tr("notify.exportTooLarge", "Export exceeds the size limit")
        root.notifyDesktop(root.tr("notify.exportFailed", "Export failed"), detail, "\u{F0156}")
      }
      Qt.callLater(root.drainExportQueue)
    }
  }

  Process {
    id: pasteImgProc
    running: false
    stdout: StdioCollector {
      id: pasteImgStdout
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var job = root.pendingPasteJob
      root.pendingPasteJob = null
      var out = String(pasteImgStdout.text || "").trim()
      if (exitCode !== 0 || !out || root.sessionLocked) return
      if (job && job.boardId !== root.activeBoardId) return
      try {
        var parsed = JSON.parse(out)
        if (parsed && parsed.ok && parsed.path) {
          root.insertImportedImages([parsed], job && job.hasTarget ? job.wx : undefined, job && job.hasTarget ? job.wy : undefined)
        } else if (parsed && parsed.reason === "image_too_large") {
          root.notifyImageTooLarge()
        } else if (parsed && parsed.reason === "clipboard_too_large") {
          root.notifyDesktop(
            root.tr("notify.clipboardTooLarge", "Clipboard data too large"),
            root.tr("notify.clipboardTooLargeDetail", "Could not read oversized clipboard metadata"),
            "\u{F0156}"
          )
        } else if (parsed && parsed.reason === "no_image") {
          root.notifyDesktop(
            root.tr("notify.noClipboardImage", "Clipboard has no image"),
            root.tr("notify.noClipboardImageDetail", "Copy a screenshot or image file first"),
            "\u{F0976}"
          )
        }
      } catch (e) {
        // Ignore malformed helper output.
      }
    }
  }

  Process {
    id: importImgProc
    running: false
    stdout: StdioCollector {
      id: importImgStdout
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var job = root.pendingImportJob
      root.pendingImportJob = null
      var out = String(importImgStdout.text || "").trim()
      if (exitCode !== 0 || !out || root.sessionLocked) return
      if (job && job.boardId !== root.activeBoardId) return
      try {
        var parsed = JSON.parse(out)
        if (parsed && parsed.ok && Array.isArray(parsed.images)) {
          root.insertImportedImages(parsed.images, job && job.hasTarget ? job.wx : undefined, job && job.hasTarget ? job.wy : undefined)
          if (parsed.skippedTooLarge > 0) {
            root.notifyDesktop(
              root.tr("notify.someImagesSkipped", "Some images skipped"),
              root.tr("notify.someImagesSkippedDetail", "%1 exceeded the 20 MB limit").arg(String(parsed.skippedTooLarge)),
              "\u{F0156}"
            )
          }
          var totalSkippedLimit = (Number(parsed.skippedLimit) || 0) + (job ? (Number(job.skippedExtra) || 0) : 0)
          if (totalSkippedLimit > 0) {
            root.notifyDesktop(
              root.tr("notify.batchCapped", "Import batch capped"),
              root.tr("notify.batchCappedDetail", "Skipped %1 extra files (max 32 at once)").arg(String(totalSkippedLimit)),
              "\u{F0156}"
            )
          }
        } else if (parsed && parsed.reason === "image_too_large") {
          root.notifyImageTooLarge()
        }
      } catch (e) {
        // Ignore malformed helper output.
      }
    }
  }

  Process {
    id: filePickerProc
    running: false
    stdout: StdioCollector {
      id: filePickerStdout
      waitForEnd: true
    }
    onRunningChanged: {
      if (!running && root.pickingFile && root.filePickerMode !== "zenity-pending") {
        root.pickingFile = false
      }
    }
    onExited: function(exitCode) {
      if (root.sessionLocked) {
        root.pickingFile = false
        return
      }
      if (root.filePickerMode === "portal" && exitCode === 2) {
        root.filePickerMode = "zenity-pending"
        Qt.callLater(function() {
          if (root.sessionLocked) {
            root.pickingFile = false
            root.filePickerMode = "portal"
            return
          }
          root.filePickerMode = "zenity"
          filePickerProc.command = [
            "zenity",
            "--file-selection",
            "--title=" + root.tr("dialog.insertImage", "Insert image"),
            "--multiple",
            "--separator=\n",
            "--file-filter=Images | *.png *.jpg *.jpeg *.webp *.svg *.gif *.bmp"
          ]
          filePickerProc.running = true
        })
        return
      }
      root.pickingFile = false
      root.filePickerMode = "portal"
      if (exitCode !== 0) return
      var raw = String(filePickerStdout.text || "")
      var lines = raw.split(/\r?\n/)
      var paths = []
      for (var i = 0; i < lines.length; i++) {
        var line = lines[i]
        if (line.length > 0 && line.charAt(0) === "/") paths.push(line)
      }
      if (paths.length > 0) {
        root.importImageFiles(paths, undefined, undefined)
      }
    }
  }

  Process {
    id: deleteBoardProc
    running: false
    command: []
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.notifyDesktop(
          root.tr("notify.deleteBoardFailed", "Could not remove board file"),
          root.tr("notify.deleteBoardFailedDetail", "Check ~/.local/state/omarchy-teach/boards permissions"),
          "\u{F0156}"
        )
      }
      Qt.callLater(root.drainDeleteBoardQueue)
    }
    onRunningChanged: {
      if (!running) Qt.callLater(root.drainDeleteBoardQueue)
    }
  }

  Timer {
    id: saveBoardTimer
    interval: 600
    repeat: false
    onTriggered: root.writeBoardNow()
  }

  Timer {
    id: saveFlashTimer
    interval: 1100
    repeat: false
    onTriggered: root.saveFlash = false
  }

  Process {
    id: zoomReadProc
    running: false
    command: ["hyprctl", "-j", "getoption", "cursor:zoom_factor"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (!zoomWriteProc.running && !root.hasPendingZoom && !(root.overlayOpen && root.whiteboardActive)) {
          root.zoomFactor = Model.parseZoomOptionJson(text)
        }
      }
    }
  }

  Process {
    id: zoomAaReadProc
    running: false
    command: ["hyprctl", "-j", "getoption", "cursor:zoom_disable_aa"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var parsed = JSON.parse(String(text || "{}"))
          if (parsed && parsed.int !== undefined) {
            root.initialZoomDisableAa = parsed.int !== 0
            root.initialZoomDisableAaKnown = true
          }
        } catch (e) {
          // Leave unknown; defaults to false.
        }
      }
    }
  }

  Process {
    id: zoomWriteProc
    running: false
    command: []
    stdout: StdioCollector {
      id: zoomWriteStdout
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var out = String(zoomWriteStdout.text || "").toLowerCase()
      var target = root.hasPendingZoom ? root.pendingZoomFactor : root.lastSentZoom
      if (root.zoomWriteMode === "eval" && !root.zoomFallbackTried
          && (exitCode !== 0 || out.indexOf("unknown request") !== -1 || out.indexOf("error") !== -1)) {
        root.zoomWriteMode = "keyword"
        root.zoomFallbackTried = true
        root.hasPendingZoom = false
        Qt.callLater(function() {
          root.lastSentZoom = target
          zoomWriteProc.command = root.zoomWriteCommand(target)
          zoomWriteProc.running = true
        })
        return
      }
      if (exitCode !== 0) {
        Qt.callLater(root.refreshZoom)
      }
      if (root.hasPendingZoom) {
        var next = root.pendingZoomFactor
        root.hasPendingZoom = false
        Qt.callLater(function() {
          root.lastSentZoom = next
          zoomWriteProc.command = root.zoomWriteCommand(next)
          zoomWriteProc.running = true
        })
      }
    }
  }

  Timer {
    id: overlayCloseTimer
    interval: 295
    repeat: false
    onTriggered: root.overlayClosing = false
  }

  Loader {
    id: overlayLoader
    active: (root.overlayOpen || root.overlayClosing) && !root.sessionLocked
    source: Qt.resolvedUrl("WhiteboardOverlay.qml")
    onLoaded: {
      if (item) {
        item.service = root
        item.catalog = strings
      }
    }
  }

  Commons.ShellIpc {
    target: "io.github.omar-ayman-ali.teach"

    function toggle(): string {
      if (root.sessionLocked) return "locked"
      root.toggleOverlay()
      return "ok"
    }

    function open(): string {
      return root.openOverlay(undefined, undefined) ? "ok" : "locked"
    }

    function close(): string {
      if (root.sessionLocked) return "locked"
      root.closeOverlay()
      return "ok"
    }

    function whiteboard(): string {
      if (root.sessionLocked) return "locked"
      root.toggleWhiteboard()
      return "ok"
    }

    function tool(name: string): string {
      if (root.sessionLocked) return "locked"
      root.setTool(name)
      return root.activeTool
    }

    function shape(name: string): string {
      if (root.sessionLocked) return "locked"
      root.setShape(name)
      return root.activeShape
    }

    function fill(mode: string): string {
      if (root.sessionLocked) return "locked"
      root.setShapeFill(mode)
      return root.activeShapeFill
    }

    function color(value: string): string {
      if (root.sessionLocked) return "locked"
      root.setColor(value)
      return root.activeColorId
    }

    function size(value: string): string {
      if (root.sessionLocked) return "locked"
      root.setActiveWidth(Number(value))
      return String(root.activeTool === "eraser" ? root.eraserRadius : root.activeToolWidth)
    }

    function addImage(path: string): string {
      if (root.sessionLocked) return "locked"
      return root.importImageFiles([path], undefined, undefined) ? "ok" : "invalid"
    }

    function pasteImage(): string {
      if (root.sessionLocked) return "locked"
      return root.pasteImageFromClipboard(undefined, undefined) ? "ok" : "busy"
    }

    function save(): string {
      if (root.sessionLocked) return "locked"
      return root.saveBoardNow() ? "saved" : (root.boardLoadError ? "read_only" : "not_loaded")
    }

    function newBoard(name: string): string {
      if (root.sessionLocked) return "locked"
      return root.createBoard(name)
    }

    function switchBoard(id: string): string {
      if (root.sessionLocked) return "locked"
      return root.switchBoard(id) ? "ok" : "not_found"
    }

    function deleteBoard(id: string): string {
      if (root.sessionLocked) return "locked"
      return root.deleteBoard(id) ? "ok" : "cannot_delete"
    }

    function boards(): string {
      if (root.sessionLocked) return JSON.stringify({ locked: true })
      return JSON.stringify({ activeBoardId: root.activeBoardId, boards: root.boardsList })
    }

    function exportSvg(): string {
      if (root.sessionLocked) return "locked"
      return root.exportBoardSvg()
    }

    function exportPng(): string {
      if (root.sessionLocked) return "locked"
      return root.exportBoardPng()
    }

    function spotlight(): string {
      if (root.sessionLocked) return "locked"
      root.toggleSpotlight()
      return root.spotlightLocked ? "on" : "off"
    }

    function fit(): string {
      if (root.sessionLocked) return "locked"
      root.fitBoardToContent()
      return Model.formatZoomValue(root.boardZoom)
    }

    function zoomIn(): string {
      if (root.sessionLocked) return "locked"
      root.zoomIn(undefined, undefined)
      return Model.formatZoomValue(root.effectiveZoom)
    }

    function zoomOut(): string {
      if (root.sessionLocked) return "locked"
      root.zoomOut(undefined, undefined)
      return Model.formatZoomValue(root.effectiveZoom)
    }

    function zoomReset(): string {
      if (root.sessionLocked) return "locked"
      root.zoomReset()
      return Model.formatZoomValue(root.effectiveZoom)
    }

    function clear(): string {
      if (root.sessionLocked) return "locked"
      root.clearActive()
      return "ok"
    }

    function status(): string {
      if (root.sessionLocked) return JSON.stringify({ locked: true })
      return root.statusJson()
    }
  }
}
