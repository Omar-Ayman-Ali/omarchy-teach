import assert from "node:assert/strict"
import fs from "node:fs"
import path from "node:path"
import url from "node:url"
import vm from "node:vm"

const here = path.dirname(url.fileURLToPath(import.meta.url))
const modelPath = path.join(here, "..", "WhiteboardModel.js")
const raw = fs.readFileSync(modelPath, "utf8").replace(/^\s*\.pragma\s+library\s*$/m, "")

const ctx = {}
vm.createContext(ctx)
vm.runInContext(raw, ctx, { filename: "WhiteboardModel.js" })

// Tool, shape & theme normalization
assert.equal(ctx.normalizeTool("LASER"), "laser")
assert.equal(ctx.normalizeTool("sticky"), "sticky")
assert.equal(ctx.normalizeTool("shape"), "shape")
assert.equal(ctx.normalizeTool("text"), "text")
assert.equal(ctx.normalizeTool("unknown"), "pen")
// All 30 Miro shapes, connectors, fill modes, normalization & default click sizes
assert.equal(ctx.CLOSED_SHAPES.length, 24)
assert.equal(ctx.CONNECTOR_SHAPES.length, 6)
assert.equal(ctx.SHAPES.length, 30)
assert.equal(ctx.normalizeShape("rect"), "rect")
assert.equal(ctx.normalizeShape("roundrect"), "roundRect")
assert.equal(ctx.normalizeShape("blockarrow"), "blockArrow")
assert.equal(ctx.normalizeShape("AXES"), "axes")
assert.equal(ctx.normalizeShape("DOUBLEARROW"), "doubleArrow")
assert.equal(ctx.normalizeShape("elbowArrow"), "elbowArrow")
assert.equal(ctx.normalizeShape("curvedArrow"), "curvedArrow")
assert.equal(ctx.normalizeShape("dashedArrow"), "dashedArrow")
assert.equal(ctx.normalizeShape("invalid"), "arrow")
assert.equal(ctx.isConnectorShape("frame"), false)
assert.equal(ctx.isConnectorShape("diamond"), false)
assert.equal(ctx.isConnectorShape("axes"), false)
assert.equal(ctx.isConnectorShape("brace"), false)
assert.equal(ctx.isConnectorShape("elbowArrow"), true)
assert.equal(ctx.isConnectorShape("dashedArrow"), true)
assert.equal(ctx.defaultShapeSize("frame").w, 420)
assert.equal(ctx.defaultShapeSize("axes").w, 280)
assert.equal(ctx.defaultShapeSize("table").h, 180)
assert.equal(ctx.defaultShapeSize("arrow").h, 0)
assert.equal(ctx.normalizeFillMode("SOLID"), "solid")
assert.equal(ctx.normalizeFillMode("outline"), "outline")
assert.equal(ctx.normalizeFillMode("unknown"), "tint")
assert.equal(ctx.normalizeBoardTheme("dark"), "dark")
assert.equal(ctx.normalizeBoardTheme("sepia"), "light")
assert.equal(ctx.normalizeColorId("blue"), "blue")
assert.equal(ctx.normalizeColorId("purple"), "purple")
assert.equal(ctx.normalizeColorId("#ff55aa"), "#FF55AA")
assert.equal(ctx.normalizeColorId("nope"), "red")
assert.equal(ctx.COLORS.length, 12)
assert.equal(ctx.QUICK_COLOR_ITEMS.length, 5)
assert.equal(ctx.isHexColor("#12ABef"), true)
assert.equal(ctx.isHexColor("#12345"), false)
assert.equal(ctx.isQuickColor("red"), true)
assert.equal(ctx.isQuickColor("purple"), false)
assert.equal(ctx.isQuickColor("#FF55AA"), false)

// Color resolution on light vs dark surfaces, vivid highlighter, sticky pastels & custom hex
assert.equal(ctx.resolveColorHex("ink", true), "#181B22")
assert.equal(ctx.resolveColorHex("ink", false), "#F8FAFC")
assert.equal(ctx.resolveColorHex("yellow", true, true), "#FFEE00")
assert.equal(ctx.resolveColorHex("green", false, true), "#00E676")
assert.equal(ctx.resolveColorHex("#33ccff", false, true), "#33CCFF")
assert.equal(ctx.pastelStickyHex("yellow"), "#FEF08A")
assert.equal(ctx.pastelStickyHex("blue"), "#BFDBFE")
assert.ok(ctx.isHexColor(ctx.pastelStickyHex("#FF0000")))
assert.equal(ctx.HIGHLIGHTER_ALPHA, 0.50)

// Per-tool stroke width helpers
assert.equal(ctx.clampStrokeWidth("pen", 1), 2)
assert.equal(ctx.clampStrokeWidth("pen", 99), 24)
assert.equal(ctx.clampStrokeWidth("highlighter", 4), 10)
assert.equal(ctx.clampStrokeWidth("highlighter", 100), 64)
assert.equal(ctx.stepStrokeWidth("pen", 5, 1), 7)
assert.equal(ctx.stepStrokeWidth("highlighter", 26, 1), 30)
assert.equal(ctx.cycleStrokeWidth("pen", 3), 6)
assert.equal(ctx.cycleStrokeWidth("pen", 12), 3)
assert.equal(ctx.cycleStrokeWidth("highlighter", 18), 28)
assert.equal(ctx.cycleStrokeWidth("highlighter", 44), 18)
assert.equal(ctx.sizeDotForWidth("pen", 2), 4)
assert.equal(ctx.sizeDotForWidth("pen", 24), 12)

// Spotlight clamping
assert.equal(ctx.clampSpotlightRadius(10), ctx.SPOTLIGHT_MIN_RADIUS)
assert.equal(ctx.clampSpotlightRadius(999), ctx.SPOTLIGHT_MAX_RADIUS)
assert.equal(ctx.SPOTLIGHT_DEFAULT_DIM, 0.82)
assert.equal(ctx.clampSpotlightDim(0.95), 0.95)
assert.equal(ctx.clampSpotlightDim(0.99), 0.96)

// Desktop & infinite whiteboard zoom math
assert.equal(ctx.clampZoom(0.2), 1.0)
assert.equal(ctx.clampZoom(9.0), 5.0)
assert.equal(ctx.nextZoomIn(1.0), 1.5)
assert.equal(ctx.nextZoomIn(2.0), 3.0)
assert.equal(ctx.nextZoomOut(2.0), 1.5)
assert.equal(ctx.isIntegerZoom(1.5), false)
assert.equal(ctx.isIntegerZoom(2.0), true)

assert.equal(ctx.clampBoardZoom(0.05), 0.20)
assert.equal(ctx.clampBoardZoom(12.0), 8.0)
assert.equal(ctx.nextBoardZoomIn(1.0), 1.5)
assert.equal(ctx.nextBoardZoomOut(1.0), 0.75)
assert.equal(ctx.nextBoardZoomOut(0.25), 0.20)
assert.equal(ctx.parseZoomOptionJson('{"option":"cursor:zoom_factor","float":2.5}'), 2.5)
assert.equal(ctx.parseZoomOptionJson("not json"), 1.0)

const worldPt = ctx.screenToWorld(200, 100, 2.0, -100, -50)
assert.equal(worldPt.x, 150)
assert.equal(worldPt.y, 75)

// Unbounded infinite pan (no wall clamping)
const freePan = ctx.clampBoardPan(350, -2400)
assert.equal(freePan.x, 350)
assert.equal(freePan.y, -2400)
const zPan = ctx.computeZoomedPan(1.0, 0, 0, 2.0, 400, 300)
assert.equal(zPan.x, -400)
assert.equal(zPan.y, -300)
const zOutPan = ctx.computeZoomedPan(2.0, -400, -300, 0.5, 400, 300)
assert.equal(zOutPan.x, 200)
assert.equal(zOutPan.y, 150)

// Adaptive grid step
assert.ok(ctx.adaptiveGridStep(28, 0.25) * 0.25 >= 18)
assert.ok(ctx.adaptiveGridStep(28, 8.0) * 8.0 <= 64 || ctx.adaptiveGridStep(28, 8.0) === 14)

// RDP stroke simplification
const straightLine = []
for (let i = 0; i <= 50; i++) straightLine.push({ x: i * 10, y: i * 5 })
const simplified = ctx.simplifyPoints(straightLine, 0.6)
assert.equal(simplified.length, 2)
assert.equal(simplified[0].x, 0)
assert.equal(simplified[1].x, 500)

// Image validation & initial sizing
assert.equal(ctx.isSafeImagePath("/home/user/.local/state/omarchy-teach/assets/a.png"), true)
assert.equal(ctx.isSafeImagePath("/tmp/diagram.svg"), true)
assert.equal(ctx.isSafeImagePath("/tmp/../etc/passwd.png"), false)
assert.equal(ctx.isSafeImagePath("/tmp/bad\nname.png"), false)
assert.equal(ctx.isSafeImagePath("relative/pic.png"), false)
assert.equal(ctx.isSafeImagePath("/tmp/script.sh"), false)
assert.equal(ctx.isSafeAssetPath("/home/u/.local/state/omarchy-teach/assets/a.png", "/home/u/.local/state/omarchy-teach/assets"), true)
assert.equal(ctx.isSafeAssetPath("/tmp/outside.png", "/home/u/.local/state/omarchy-teach/assets"), false)
assert.equal(ctx.encodeFileUrl("/tmp/it's.png"), "file:///tmp/it%27s.png")
assert.equal(ctx.isColorLight("#FFFFFF"), true)
assert.equal(ctx.isColorLight("#111318"), false)
assert.equal(ctx.isValidBoardId("constructor"), false)
assert.equal(ctx.isValidBoardId("__proto__"), false)
assert.equal(ctx.sanitizeBoardId("constructor"), "board-constructor")
const initSz = ctx.computeInitialImageSize(1040, 520, 520)
assert.equal(initSz.w, 520)
assert.equal(initSz.h, 260)
const smallSz = ctx.computeInitialImageSize(200, 100, 520)
assert.equal(smallSz.w, 200)
assert.equal(smallSz.h, 100)

// Clone / bounds / culling / hit-test / translate / resize
const stroke = { id: "i1", kind: "stroke", tool: "pen", colorId: "ink", width: 5, points: [{ x: 1, y: 2 }, { x: 10, y: 20 }] }
const shape = { id: "i2", kind: "shape", shape: "arrow", colorId: "blue", fillMode: "tint", width: 4, x1: 100, y1: 100, x2: 200, y2: 100, text: "" }
const frameItem = { id: "i5", kind: "shape", shape: "frame", colorId: "teal", fillMode: "tint", width: 3, x1: 40, y1: 60, x2: 500, y2: 360, text: "Section <1>" }
const elbowItem = { id: "i6", kind: "shape", shape: "elbowArrow", colorId: "purple", fillMode: "tint", width: 4, x1: 100, y1: 200, x2: 300, y2: 300, text: "" }
const curvedItem = { id: "i7", kind: "shape", shape: "curvedArrow", colorId: "orange", fillMode: "tint", width: 4, x1: 100, y1: 100, x2: 300, y2: 100, text: "" }
const sticky = { id: "i3", kind: "sticky", colorId: "yellow", x: 300, y: 120, w: 190, h: 160, text: "Lecture 4\nTrees" }
const textItem = { id: "i4", kind: "text", colorId: "red", x: -200, y: -150, fontSize: 22, text: "AVL & Graphs" }
const imgItem = { id: "i8", kind: "image", path: "/home/user/.local/state/omarchy-teach/assets/sample.png", x: 50, y: 80, w: 400, h: 200, naturalW: 1600, naturalH: 800 }
assert.equal(ctx.cloneItem({ kind: "image", path: "/tmp/../bad.png", x: 0, y: 0, w: 100, h: 100 }), null)

const copy = ctx.cloneStrokes([stroke])
copy[0].points[0].x = 999
assert.equal(stroke.points[0].x, 1)
assert.equal(ctx.itemHitTest(stroke, 5, 10, 8), true)
assert.equal(ctx.itemHitTest(shape, 150, 102, 8), true)
assert.equal(ctx.itemHitTest(shape, 150, 160, 8), false)
assert.equal(ctx.itemHitTest(elbowItem, 200, 250, 8), true)
assert.equal(ctx.itemHitTest(curvedItem, 200, 124, 8), true)
assert.equal(ctx.itemHitTest(frameItem, 80, 48, 4), true)
const emptyFrame = { ...frameItem, text: "" }
assert.equal(ctx.itemHitTest(emptyFrame, 80, 48, 4), true)
assert.equal(ctx.itemBounds(emptyFrame).minY < 60 - 20, true)
assert.equal(ctx.itemHitTest(sticky, 350, 200, 6), true)
assert.equal(ctx.itemHitTest(sticky, 900, 900, 6), false)
assert.equal(ctx.itemHitTest(textItem, -180, -140, 8), true)
assert.equal(ctx.itemHitTest(imgItem, 200, 150, 4), true)
assert.equal(ctx.itemHitTest(imgItem, 900, 900, 4), false)

assert.equal(ctx.rectIntersects(ctx.itemBounds(sticky), { minX: 250, minY: 100, maxX: 320, maxY: 150 }), true)
assert.equal(ctx.rectIntersects(ctx.itemBounds(sticky), { minX: -50, minY: -50, maxX: 50, maxY: 50 }), false)
assert.equal(ctx.itemBounds(frameItem).minY < 60 - 20, true)

const movedSticky = ctx.translateItem(sticky, 20, -10)
assert.equal(movedSticky.x, 320)
assert.equal(movedSticky.y, 110)
const resizedSticky = ctx.resizeItem(sticky, 50, 40) // clamps to min 110x90
assert.equal(resizedSticky.w, 110)
assert.equal(resizedSticky.h, 90)
const resizedImgLocked = ctx.resizeItem(imgItem, 600, 100, true) // preserves 2:1 ratio
assert.equal(resizedImgLocked.w, 600)
assert.equal(resizedImgLocked.h, 300)
const resizedImgFree = ctx.resizeItem(imgItem, 600, 100, false)
assert.equal(resizedImgFree.w, 600)
assert.equal(resizedImgFree.h, 100)

// 4-corner anchor resize (image aspect-locked + free, sticky, closed shape)
const imgTL = ctx.resizeItemFromCorner(imgItem, "tl", -50, 30, true) // anchors BR (450, 280), newW=500 -> h=250
assert.equal(imgTL.w, 500)
assert.equal(imgTL.h, 250)
assert.equal(imgTL.x, -50)
assert.equal(imgTL.y, 30)
const imgTRFree = ctx.resizeItemFromCorner(imgItem, "tr", 650, 20, false) // anchors BL (50, 280)
assert.equal(imgTRFree.x, 50)
assert.equal(imgTRFree.w, 600)
assert.equal(imgTRFree.h, 260)
const stickyBL = ctx.resizeItemFromCorner(sticky, "bl", 250, 350, false) // anchors TR (490, 120)
assert.equal(stickyBL.x, 250)
assert.equal(stickyBL.w, 240)
assert.equal(stickyBL.h, 230)
const boxShape = { id: "i9", kind: "shape", shape: "rect", colorId: "blue", fillMode: "tint", width: 4, x1: 100, y1: 100, x2: 200, y2: 200, text: "Box", fontSize: 28 }
const boxTL = ctx.resizeItemFromCorner(boxShape, "tl", 60, 80, false) // anchors BR (200, 200)
assert.equal(boxTL.x1, 60)
assert.equal(boxTL.y1, 80)
assert.equal(boxTL.x2, 200)
assert.equal(boxTL.y2, 200)
const boxSquare = ctx.resizeItemFromCorner(boxShape, "br", 300, 240, true)
assert.equal(boxSquare.x2 - boxSquare.x1, boxSquare.y2 - boxSquare.y1)
const boxNan = ctx.resizeItemFromCorner(boxShape, "br", NaN, Infinity, false)
assert.equal(boxNan.x1, 100)
assert.equal(boxNan.y1, 100)
assert.equal(boxNan.x2, 200)
assert.equal(boxNan.y2, 200)

// Multi-select bounds & marquee intersection (excludes frame interior!)
const grpBounds = ctx.selectionBounds([sticky, imgItem], ["i3", "i8"])
assert.equal(grpBounds.minX, 50)
assert.equal(grpBounds.maxX, 490)
assert.equal(ctx.itemIntersectsRect(frameItem, { minX: 120, minY: 120, maxX: 250, maxY: 250 }), false)
assert.equal(ctx.itemIntersectsRect(frameItem, { minX: 10, minY: 10, maxX: 120, maxY: 120 }), true)

// Magnetic anchors & alignment snap guides
const anchors = ctx.objectAnchorPoints(imgItem)
assert.equal(anchors.length, 4)
const snappedAnchor = ctx.findNearestAnchor([imgItem], "", 254, 83, 12)
assert.equal(snappedAnchor.x, 250)
assert.equal(snappedAnchor.y, 80)
assert.equal(ctx.findNearestAnchor([imgItem], "i8", 254, 83, 12), null)
const guideRes = ctx.computeSnapGuides([imgItem], ["i3"], { minX: 52, minY: 300, maxX: 242, maxY: 460 }, 6)
assert.equal(guideRes.dx, -2)
assert.equal(guideRes.guides.length, 1)
assert.equal(guideRes.guides[0].axis, "x")
assert.equal(guideRes.guides[0].pos, 50)

// Optional fontSize on sticky & shape
const sizedSticky = ctx.cloneItem({ ...sticky, fontSize: 24 })
assert.equal(sizedSticky.fontSize, 24)
assert.equal(ctx.cloneItem(boxShape).fontSize, 28)

// Fit camera
const fit = ctx.computeFitCamera([sticky, textItem], 1200, 750, 80)
assert.ok(fit.zoom >= 0.25 && fit.zoom <= 2.0)

// Delta undo / redo
let items = []
const addEntry = { op: "add", item: sticky }
items = ctx.applyHistoryEntry(items, addEntry, false)
assert.equal(items.length, 1)
const moveEntry = { op: "move", id: "i3", dx: 50, dy: 25 }
items = ctx.applyHistoryEntry(items, moveEntry, false)
assert.equal(items[0].x, 350)
items = ctx.applyHistoryEntry(items, moveEntry, true)
assert.equal(items[0].x, 300)
const updNext = { ...sticky, text: "Updated" }
const updEntry = { op: "update", id: "i3", prev: sticky, next: updNext }
items = ctx.applyHistoryEntry(items, updEntry, false)
assert.equal(items[0].text, "Updated")
items = ctx.applyHistoryEntry(items, updEntry, true)
assert.equal(items[0].text, "Lecture 4\nTrees")
const remEntry = { op: "remove", entries: [{ index: 0, item: sticky }] }
items = ctx.applyHistoryEntry(items, remEntry, false)
assert.equal(items.length, 0)
items = ctx.applyHistoryEntry(items, remEntry, true)
assert.equal(items.length, 1)
const clearEntry = { op: "clear", items: [sticky] }
items = ctx.applyHistoryEntry(items, clearEntry, false)
assert.equal(items.length, 0)
items = ctx.applyHistoryEntry(items, clearEntry, true)
assert.equal(items.length, 1)
// Reorder delta op
items = ctx.applyHistoryEntry([stroke, sticky, textItem], { op: "reorder", id: "i1", fromIndex: 0, toIndex: 2 }, false)
assert.equal(items[2].id, "i1")
items = ctx.applyHistoryEntry(items, { op: "reorder", id: "i1", fromIndex: 0, toIndex: 2 }, true)
assert.equal(items[0].id, "i1")
// Batch multi-select delta ops (addMany / moveMany / updateMany)
let batch = ctx.applyHistoryEntry([sticky], { op: "addMany", items: [textItem, boxShape] }, false)
assert.equal(batch.length, 3)
batch = ctx.applyHistoryEntry(batch, { op: "moveMany", ids: ["i3", "i9"], dx: 15, dy: -10 }, false)
assert.equal(batch[0].x, 315)
assert.equal(batch[2].x1, 115)
batch = ctx.applyHistoryEntry(batch, { op: "moveMany", ids: ["i3", "i9"], dx: 15, dy: -10 }, true)
assert.equal(batch[0].x, 300)
assert.equal(batch[2].x1, 100)
batch = ctx.applyHistoryEntry(batch, {
  op: "updateMany",
  prevs: [sticky, boxShape],
  nexts: [{ ...sticky, colorId: "blue" }, { ...boxShape, colorId: "red" }]
}, false)
assert.equal(batch[0].colorId, "blue")
assert.equal(batch[2].colorId, "red")
batch = ctx.applyHistoryEntry(batch, {
  op: "updateMany",
  prevs: [sticky, boxShape],
  nexts: [{ ...sticky, colorId: "blue" }, { ...boxShape, colorId: "red" }]
}, true)
assert.equal(batch[0].colorId, "yellow")
assert.equal(batch[2].colorId, "blue")
batch = ctx.applyHistoryEntry(batch, { op: "addMany", items: [textItem, boxShape] }, true)
assert.equal(batch.length, 1)
// ReorderMany undo/redo preserves all items and exact order
const reordStart = [stroke, sticky, textItem]
const reordEntry = { op: "reorderMany", prevOrderIds: ["i1", "i3", "i4"], nextOrderIds: ["i3", "i4", "i1"] }
const reordDone = ctx.applyHistoryEntry(reordStart, reordEntry, false)
assert.equal(reordDone.map((x) => x.id).join(","), "i3,i4,i1")
const reordUndone = ctx.applyHistoryEntry(reordDone, reordEntry, true)
assert.equal(reordUndone.map((x) => x.id).join(","), "i1,i3,i4")
// Malformed history entries never insert nulls or crash
assert.equal(ctx.applyHistoryEntry([sticky], { op: "add", item: null }, true).length, 1)
assert.equal(ctx.applyHistoryEntry([sticky], { op: "remove", entries: [{ index: NaN, item: null }] }, true).length, 1)
assert.equal(ctx.applyHistoryEntry([sticky], { op: "move", id: "i3", dx: Infinity, dy: 0 }, false)[0].x, 300)
// Deduplicating missing/duplicate item IDs
const deduped = ctx.cloneItems([{ ...sticky, id: "dup" }, { ...textItem, id: "dup" }, { ...boxShape, id: undefined }])
assert.equal(new Set(deduped.map((x) => x.id)).size, 3)

// Board index round-trip & malformed input safety
const idxRaw = ctx.serializeBoardIndex({
  activeBoardId: "lecture-5",
  boards: [
    { id: "default", name: "Board 1", updatedAt: 100, itemCount: 2 },
    { id: "lecture-5", name: "Lecture 5", updatedAt: 200, itemCount: 9 },
    { id: "../bad", name: "Bad", updatedAt: 1, itemCount: 1 }
  ]
})
const idxParsed = ctx.parseBoardIndex(idxRaw)
assert.equal(idxParsed.ok, true)
assert.equal(idxParsed.activeBoardId, "lecture-5")
assert.equal(idxParsed.boards.length, 2)
assert.equal(ctx.parseBoardIndex("nope").ok, false)
assert.equal(ctx.parseBoardIndex('{"version":1,"activeBoardId":"default","boards":[]}').ok, false)
assert.equal(ctx.parseBoardIndex('{"version":1,"activeBoardId":"bad","boards":[{"id":"../bad","name":"Bad"}]}').ok, false)

// Board persistence round-trip & malformed input safety
const serialized = ctx.serializeBoardState({
  boardTheme: "dark",
  boardGrid: false,
  camera: { zoom: 0.75, panX: -120.5, panY: 88.2 },
  items: [stroke, shape, frameItem, sticky, textItem, imgItem]
})
const loaded = ctx.parseBoardState(serialized)
assert.equal(loaded.ok, true)
assert.equal(loaded.boardTheme, "dark")
assert.equal(loaded.boardGrid, false)
assert.equal(loaded.camera.zoom, 0.75)
assert.equal(loaded.camera.panX, -120.5)
assert.equal(loaded.items.length, 6)
assert.equal(ctx.parseBoardState("{broken json").ok, false)
assert.equal(ctx.parseBoardState('{"version":1}').ok, false)
assert.equal(ctx.parseBoardState('{"version":1,"items":"not-an-array"}').ok, false)
assert.equal(ctx.parseBoardState('{"version":1,"camera":{"zoom":null},"items":[]}').camera.zoom, 1.0)
assert.equal(ctx.parseBoardIndex('{"version":1,"activeBoardId":"constructor","boards":[{"id":"constructor","name":"Bad"}]}').ok, false)

// Lossless SVG export verification + early maxBytes abort
const svg = ctx.exportBoardSvg({
  boardTheme: "light",
  boardGrid: true,
  backgroundHex: "#F8F9FA",
  items: [frameItem, imgItem, { ...stroke, tool: "highlighter" }, stroke, { ...shape, shape: "diamond", fillMode: "solid", text: "A & B" }, sticky, textItem]
})
assert.equal(ctx.exportBoardSvg({
  boardTheme: "light",
  boardGrid: true,
  backgroundHex: "#F8F9FA",
  items: [frameItem, sticky, textItem],
  maxBytes: 100
}), "")
assert.ok(svg.includes("<svg "))
assert.ok(svg.includes("<image "))
assert.ok(svg.includes("<path "))
assert.ok(svg.includes("<text "))
assert.ok(svg.includes("Section &lt;1&gt;"))
assert.ok(svg.includes("A &amp; B"))
assert.ok(svg.includes("AVL &amp; Graphs"))

// Canvas smoke tests (all 18 shapes + 3 fill modes + text)
const calls = []
const mockCtx = {
  save() { calls.push("save") },
  restore() { calls.push("restore") },
  beginPath() { calls.push("beginPath") },
  closePath() { calls.push("closePath") },
  rect(...a) { calls.push(["rect", ...a]) },
  arc(...a) { calls.push(["arc", ...a]) },
  translate(...a) { calls.push(["translate", ...a]) },
  scale(...a) { calls.push(["scale", ...a]) },
  fill() { calls.push("fill") },
  fillText(...a) { calls.push(["fillText", ...a]) },
  measureText(t) { return { width: String(t).length * 8 } },
  moveTo(...a) { calls.push(["moveTo", ...a]) },
  lineTo(...a) { calls.push(["lineTo", ...a]) },
  fillRect(...a) { calls.push(["fillRect", ...a]) },
  quadraticCurveTo(...a) { calls.push(["quad", ...a]) },
  bezierCurveTo(...a) { calls.push(["bezier", ...a]) },
  setLineDash(...a) { calls.push(["dash", ...a]) },
  stroke() { calls.push("stroke") },
  createRadialGradient() { return { addColorStop() {} } }
}

ctx.drawStroke(mockCtx, { tool: "highlighter", colorId: "yellow", width: 26, points: [{ x: 0, y: 0 }, { x: 10, y: 10 }, { x: 20, y: 0 }] }, true)
assert.equal(mockCtx.globalAlpha, ctx.HIGHLIGHTER_ALPHA)
assert.equal(mockCtx.strokeStyle, "#FFEE00")

calls.length = 0
for (const shapeName of ctx.SHAPES) {
  for (const fillMode of ctx.FILL_MODES) {
    ctx.drawItem(mockCtx, { ...shape, shape: shapeName, fillMode, text: "Hi" }, true)
  }
}
ctx.drawItem(mockCtx, imgItem, true)
ctx.drawItem(mockCtx, sticky, true)
ctx.drawItem(mockCtx, textItem, false)
ctx.drawSelectionBox(mockCtx, elbowItem, 1.5)
ctx.drawSelectionBox(mockCtx, imgItem, 1.5)
ctx.drawHoverBox(mockCtx, sticky, 1.5)
ctx.drawMultiSelectionBox(mockCtx, grpBounds, 1.5)
ctx.drawMarqueeBox(mockCtx, 0, 0, 120, 80, 1.5)
ctx.drawSnapGuides(mockCtx, guideRes.guides, 1.5)
ctx.drawAnchorDot(mockCtx, snappedAnchor, 1.5)
// SVG export coverage for new structured & diagram shapes
const multiSvg = ctx.exportBoardSvg({
  boardTheme: "light",
  boardGrid: false,
  backgroundHex: "#F8F9FA",
  items: [
    { ...boxShape, shape: "axes", text: "f(x)" },
    { ...boxShape, shape: "table", text: "Header" },
    { ...boxShape, shape: "window", text: "App" },
    { ...boxShape, shape: "cube", text: "Node" },
    { ...boxShape, shape: "actor", text: "User" },
    { ...boxShape, shape: "server", text: "API" },
    { ...boxShape, shape: "document", text: "Doc" },
    { ...boxShape, shape: "brace", text: "Group" },
    { ...boxShape, shape: "pill", text: "Start" },
    { ...boxShape, shape: "trapezoid", text: "Input" },
    { ...boxShape, shape: "blockArrow", text: "Next" },
    { ...boxShape, shape: "chevron", text: "Step" }
  ]
})
for (const label of ["f(x)", "Header", "App", "Node", "User", "API", "Doc", "Group", "Start", "Input", "Next", "Step"]) {
  assert.ok(multiSvg.includes(label), `Missing SVG label: ${label}`)
}
assert.ok(multiSvg.includes("<circle "))
assert.ok(multiSvg.includes("<polygon "))
assert.ok(multiSvg.includes("<path "))
assert.ok(svg.includes('font-size="22"') || svg.includes('font-size="15"'))
const sizedSvg = ctx.exportBoardSvg({
  boardTheme: "light",
  boardGrid: false,
  backgroundHex: "#F8F9FA",
  items: [sizedSticky, boxShape]
})
assert.ok(sizedSvg.includes('font-size="24"'))
assert.ok(sizedSvg.includes('font-size="28"'))
assert.ok(calls.some((c) => Array.isArray(c) && c[0] === "fillText"))
assert.ok(calls.some((c) => Array.isArray(c) && c[0] === "scale"))
assert.ok(calls.some((c) => Array.isArray(c) && c[0] === "bezier"))
assert.ok(calls.some((c) => Array.isArray(c) && c[0] === "dash"))

calls.length = 0
ctx.drawSpotlight(mockCtx, 1200, 750, 400, 300, 135, 1.0, 0.82)
assert.ok(calls.some((c) => Array.isArray(c) && c[0] === "rect"))

console.log("whiteboard-model.test.mjs: all assertions passed")
