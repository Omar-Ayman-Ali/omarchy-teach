.pragma library

var ZOOM_STEPS = [1.0, 1.5, 2.0, 3.0, 4.0, 5.0]
var MIN_ZOOM = 1.0
var MAX_ZOOM = 5.0

var BOARD_ZOOM_STEPS = [0.25, 0.35, 0.5, 0.75, 1.0, 1.5, 2.0, 3.0, 4.0, 6.0, 8.0]
var BOARD_MIN_ZOOM = 0.20
var BOARD_MAX_ZOOM = 8.0

var TOOLS = ["pen", "highlighter", "laser", "eraser", "cursor", "sticky", "shape", "text"]
var CLOSED_SHAPES = [
  "rect", "roundRect", "pill", "ellipse", "diamond", "triangle",
  "parallelogram", "trapezoid", "hexagon", "star", "blockArrow", "chevron",
  "frame", "callout", "cloud", "cylinder", "document", "actor",
  "server", "window", "cube", "table", "axes", "brace"
]
var CONNECTOR_SHAPES = [
  "arrow", "doubleArrow", "elbowArrow", "curvedArrow", "dashedArrow", "line"
]
var SHAPES = CLOSED_SHAPES.concat(CONNECTOR_SHAPES)
var SHAPE_LOOKUP = {
  rect: "rect",
  roundrect: "roundRect",
  pill: "pill",
  ellipse: "ellipse",
  diamond: "diamond",
  triangle: "triangle",
  parallelogram: "parallelogram",
  trapezoid: "trapezoid",
  hexagon: "hexagon",
  star: "star",
  blockarrow: "blockArrow",
  chevron: "chevron",
  frame: "frame",
  callout: "callout",
  cloud: "cloud",
  cylinder: "cylinder",
  document: "document",
  actor: "actor",
  server: "server",
  window: "window",
  cube: "cube",
  table: "table",
  axes: "axes",
  brace: "brace",
  arrow: "arrow",
  doublearrow: "doubleArrow",
  elbowarrow: "elbowArrow",
  curvedarrow: "curvedArrow",
  dashedarrow: "dashedArrow",
  line: "line"
}
var FILL_MODES = ["outline", "tint", "solid"]
var BOARD_THEMES = ["light", "dark"]
var QUICK_COLORS = ["ink", "red", "yellow", "green", "blue"]

var COLORS = [
  { id: "ink", lightHex: "#181B22", darkHex: "#F8FAFC", hlHex: "", stickyHex: "#FEF08A" },
  { id: "slate", lightHex: "#475569", darkHex: "#94A3B8", hlHex: "#94A3B8", stickyHex: "#E2E8F0" },
  { id: "red", lightHex: "#DC2626", darkHex: "#EF4444", hlHex: "#FF2A4B", stickyHex: "#FECACA" },
  { id: "orange", lightHex: "#EA580C", darkHex: "#F97316", hlHex: "#FF7A00", stickyHex: "#FED7AA" },
  { id: "yellow", lightHex: "#CA8A04", darkHex: "#FACC15", hlHex: "#FFEE00", stickyHex: "#FEF08A" },
  { id: "lime", lightHex: "#65A30D", darkHex: "#84CC16", hlHex: "#A3FF12", stickyHex: "#D9F99D" },
  { id: "green", lightHex: "#16A34A", darkHex: "#22C55E", hlHex: "#00E676", stickyHex: "#BBF7D0" },
  { id: "teal", lightHex: "#0D9488", darkHex: "#14B8A6", hlHex: "#00E5B0", stickyHex: "#99F6E4" },
  { id: "cyan", lightHex: "#0891B2", darkHex: "#06B6D4", hlHex: "#00E5FF", stickyHex: "#A5F3FC" },
  { id: "blue", lightHex: "#2563EB", darkHex: "#3B82F6", hlHex: "#2979FF", stickyHex: "#BFDBFE" },
  { id: "purple", lightHex: "#9333EA", darkHex: "#A855F7", hlHex: "#B84DFF", stickyHex: "#E9D5FF" },
  { id: "pink", lightHex: "#DB2777", darkHex: "#EC4899", hlHex: "#FF2EA6", stickyHex: "#FBCFE8" }
]

var QUICK_COLOR_ITEMS = COLORS.filter(function(item) {
  return QUICK_COLORS.indexOf(item.id) !== -1
})

var SPOTLIGHT_MIN_RADIUS = 45
var SPOTLIGHT_MAX_RADIUS = 450
var SPOTLIGHT_DEFAULT_RADIUS = 135
var SPOTLIGHT_DEFAULT_DIM = 0.82

var PEN_MIN_WIDTH = 2
var PEN_MAX_WIDTH = 24
var PEN_DEFAULT_WIDTH = 5
var PEN_PRESET_WIDTHS = [3, 6, 12]

var HIGHLIGHTER_MIN_WIDTH = 10
var HIGHLIGHTER_MAX_WIDTH = 64
var HIGHLIGHTER_DEFAULT_WIDTH = 26
var HIGHLIGHTER_PRESET_WIDTHS = [18, 28, 44]

var ERASER_MIN_RADIUS = 10
var ERASER_MAX_RADIUS = 56
var ERASER_DEFAULT_RADIUS = 22
var ERASER_PRESET_RADII = [14, 22, 34]

var PEN_WIDTHS = [3, 5, 9]
var HIGHLIGHTER_WIDTHS = [18, 26, 36]
var ERASER_RADII = [14, 22, 32]
var SIZE_DOT_PX = [5, 8, 11]

var HIGHLIGHTER_ALPHA = 0.50
var MAX_HISTORY = 80
var MAX_ITEMS = 2000
var MAX_POINTS_PER_STROKE = 2000
var MAX_BOARD_TOTAL_POINTS = 200000
var MAX_WORLD_COORD = 100000
var MAX_STROKE_WIDTH = 128
var MAX_OBJECT_DIM = 16384
var MAX_EXPORT_SVG_DIM = 16384
var MAX_TEXT_LEN = 2000
var LASER_TTL_MS = 750

var STICKY_DEFAULT_W = 196
var STICKY_DEFAULT_H = 160
var STICKY_MIN_W = 110
var STICKY_MIN_H = 90
var SHAPE_MIN_DIM = 24
var FRAME_TITLE_H = 26
var IMAGE_MIN_SIZE = 48
var IMAGE_MAX_INIT_DIM = 520
var ALLOWED_IMAGE_RE = /\.(png|jpe?g|webp|svg|gif|bmp)$/i
var BOARD_ID_RE = /^[a-z0-9_-]{1,48}$/
var RESERVED_ID_KEYS = ["constructor", "prototype", "__proto__", "tostring", "valueof", "hasownproperty"]
var TEXT_DEFAULT_SIZE = 22

function isReservedId(id) {
  return RESERVED_ID_KEYS.indexOf(String(id || "").toLowerCase()) !== -1
}

function isValidBoardId(id) {
  var s = String(id || "")
  return BOARD_ID_RE.test(s) && !isReservedId(s)
}

function newIdSet() {
  return Object.create(null)
}

function clampCoord(n) {
  var v = Number(n)
  if (!isFinite(v)) return 0
  return round1(Math.max(-MAX_WORLD_COORD, Math.min(MAX_WORLD_COORD, v)))
}

function isColorLight(hex) {
  var raw = String(hex || "").trim()
  if (!isHexColor(raw)) return false
  var r = parseInt(raw.slice(1, 3), 16)
  var g = parseInt(raw.slice(3, 5), 16)
  var b = parseInt(raw.slice(5, 7), 16)
  var lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
  return lum > 0.62
}

function round1(n) {
  var v = Number(n)
  if (!isFinite(v)) return 0
  return Math.round(v * 10) / 10
}

function normalizeTool(tool) {
  var value = String(tool || "").toLowerCase()
  return TOOLS.indexOf(value) !== -1 ? value : "pen"
}

function normalizeShape(shape) {
  var key = String(shape || "").trim().toLowerCase()
  return SHAPE_LOOKUP[key] ? SHAPE_LOOKUP[key] : "arrow"
}

function isConnectorShape(shape) {
  return CONNECTOR_SHAPES.indexOf(normalizeShape(shape)) !== -1
}

function defaultShapeSize(shape) {
  var name = normalizeShape(shape)
  if (isConnectorShape(name)) return { w: 160, h: 0 }
  if (name === "frame") return { w: 420, h: 280 }
  if (name === "axes") return { w: 280, h: 220 }
  if (name === "table" || name === "window") return { w: 260, h: 180 }
  if (name === "brace") return { w: 36, h: 140 }
  if (name === "actor") return { w: 96, h: 124 }
  if (name === "cube" || name === "star" || name === "diamond" || name === "ellipse") return { w: 136, h: 136 }
  if (name === "cylinder" || name === "server") return { w: 130, h: 148 }
  if (name === "blockArrow" || name === "chevron" || name === "pill") return { w: 180, h: 76 }
  return { w: 168, h: 112 }
}

function normalizeFillMode(mode) {
  var value = String(mode || "").trim().toLowerCase()
  return FILL_MODES.indexOf(value) !== -1 ? value : "tint"
}

function isSafeImagePath(path) {
  var p = String(path || "")
  if (!p || p.charAt(0) !== "/") return false
  if (/[\x00-\x1f\x7f]/.test(p)) return false
  if (p.indexOf("/../") !== -1 || p.slice(-3) === "/..") return false
  return ALLOWED_IMAGE_RE.test(p)
}

function isSafeAssetPath(path, assetsDir) {
  if (!isSafeImagePath(path)) return false
  var dir = String(assetsDir || "").replace(/\/+$/, "")
  if (!dir || dir.charAt(0) !== "/") return false
  return String(path).indexOf(dir + "/") === 0
}

function computeInitialImageSize(natW, natH, maxDim) {
  var nw = Math.max(1, Number(natW) || 480)
  var nh = Math.max(1, Number(natH) || 320)
  var cap = Math.max(IMAGE_MIN_SIZE, Number(maxDim) || IMAGE_MAX_INIT_DIM)
  var largest = Math.max(nw, nh)
  var scale = largest > cap ? (cap / largest) : 1.0
  var w = Math.max(IMAGE_MIN_SIZE, round1(nw * scale))
  var h = Math.max(IMAGE_MIN_SIZE, round1(nh * scale))
  return { w: w, h: h }
}

function sanitizeBoardId(raw) {
  var s = String(raw || "").trim().toLowerCase().replace(/[^a-z0-9_-]+/g, "-").replace(/^-+|-+$/g, "")
  if (s.length > 48) s = s.slice(0, 48).replace(/-+$/, "")
  if (isReservedId(s)) s = "board-" + s.slice(0, 40)
  return isValidBoardId(s) ? s : ""
}

function sanitizeBoardName(raw, fallback) {
  var s = sanitizeText(raw, 40)
  return s ? s : String(fallback || "Board")
}

function normalizeBoardTheme(theme) {
  var value = String(theme || "").toLowerCase()
  return BOARD_THEMES.indexOf(value) !== -1 ? value : "light"
}

function isHexColor(value) {
  return /^#[0-9A-Fa-f]{6}$/.test(String(value || "").trim())
}

function isQuickColor(colorId) {
  var value = String(colorId || "").toLowerCase()
  return QUICK_COLORS.indexOf(value) !== -1
}

function normalizeColorId(colorId) {
  var raw = String(colorId || "").trim()
  if (isHexColor(raw)) return raw.toUpperCase()
  var value = raw.toLowerCase()
  for (var i = 0; i < COLORS.length; i++) {
    if (COLORS[i].id === value) return value
  }
  return "red"
}

function normalizeSizeIndex(idx) {
  var n = Math.floor(Number(idx))
  if (!isFinite(n)) return 1
  if (n < 0) return 0
  if (n >= PEN_WIDTHS.length) return PEN_WIDTHS.length - 1
  return n
}

function resolveColorHex(colorId, onLightSurface, isHighlighter) {
  var id = normalizeColorId(colorId)
  if (isHexColor(id)) return id
  for (var i = 0; i < COLORS.length; i++) {
    if (COLORS[i].id === id) {
      if (isHighlighter && COLORS[i].hlHex) return COLORS[i].hlHex
      return onLightSurface ? COLORS[i].lightHex : COLORS[i].darkHex
    }
  }
  if (isHighlighter) return "#FF2A4B"
  return onLightSurface ? "#DC2626" : "#EF4444"
}

function byteToHex(value) {
  var n = Math.max(0, Math.min(255, Math.round(Number(value) || 0)))
  var h = n.toString(16).toUpperCase()
  return h.length < 2 ? "0" + h : h
}

function pastelStickyHex(colorId) {
  var id = normalizeColorId(colorId)
  if (isHexColor(id)) {
    var r = parseInt(id.slice(1, 3), 16)
    var g = parseInt(id.slice(3, 5), 16)
    var b = parseInt(id.slice(5, 7), 16)
    return "#" + byteToHex(r * 0.28 + 255 * 0.72) + byteToHex(g * 0.28 + 255 * 0.72) + byteToHex(b * 0.28 + 255 * 0.72)
  }
  for (var i = 0; i < COLORS.length; i++) {
    if (COLORS[i].id === id && COLORS[i].stickyHex) return COLORS[i].stickyHex
  }
  return "#FEF08A"
}

function minWidthFor(tool) {
  return normalizeTool(tool) === "highlighter" ? HIGHLIGHTER_MIN_WIDTH : PEN_MIN_WIDTH
}

function maxWidthFor(tool) {
  return normalizeTool(tool) === "highlighter" ? HIGHLIGHTER_MAX_WIDTH : PEN_MAX_WIDTH
}

function clampStrokeWidth(tool, value) {
  var isHl = normalizeTool(tool) === "highlighter"
  var minW = isHl ? HIGHLIGHTER_MIN_WIDTH : PEN_MIN_WIDTH
  var maxW = isHl ? HIGHLIGHTER_MAX_WIDTH : PEN_MAX_WIDTH
  var fallback = isHl ? HIGHLIGHTER_DEFAULT_WIDTH : PEN_DEFAULT_WIDTH
  var n = Number(value)
  if (!isFinite(n)) return fallback
  if (n < minW) return minW
  if (n > maxW) return maxW
  return Math.round(n)
}

function stepStrokeWidth(tool, current, delta) {
  var isHl = normalizeTool(tool) === "highlighter"
  var step = isHl ? 4 : 2
  var d = Math.floor(Number(delta) || 0)
  return clampStrokeWidth(tool, Number(current) + d * step)
}

function cycleStrokeWidth(tool, current) {
  var isHl = normalizeTool(tool) === "highlighter"
  var presets = isHl ? HIGHLIGHTER_PRESET_WIDTHS : PEN_PRESET_WIDTHS
  var cur = clampStrokeWidth(tool, current)
  for (var i = 0; i < presets.length; i++) {
    if (presets[i] > cur + 1) return presets[i]
  }
  return presets[0]
}

function clampEraserRadius(value) {
  var n = Number(value)
  if (!isFinite(n)) return ERASER_DEFAULT_RADIUS
  if (n < ERASER_MIN_RADIUS) return ERASER_MIN_RADIUS
  if (n > ERASER_MAX_RADIUS) return ERASER_MAX_RADIUS
  return Math.round(n)
}

function cycleEraserRadius(current) {
  var cur = clampEraserRadius(current)
  for (var i = 0; i < ERASER_PRESET_RADII.length; i++) {
    if (ERASER_PRESET_RADII[i] > cur + 1) return ERASER_PRESET_RADII[i]
  }
  return ERASER_PRESET_RADII[0]
}

function sizeDotForWidth(tool, width) {
  var minW = minWidthFor(tool)
  var maxW = maxWidthFor(tool)
  var w = clampStrokeWidth(tool, width)
  var t = (w - minW) / Math.max(1, maxW - minW)
  return Math.round(4 + t * 8)
}

function hsvToHex(h, s, v) {
  var hue = Number(h)
  if (!isFinite(hue)) hue = 0
  hue = ((hue % 360) + 360) % 360
  var sat = Math.max(0, Math.min(1, Number(s) || 0))
  var val = Math.max(0, Math.min(1, Number(v) || 0))

  var c = val * sat
  var x = c * (1 - Math.abs(((hue / 60) % 2) - 1))
  var m = val - c
  var r = 0
  var g = 0
  var b = 0

  if (hue < 60) { r = c; g = x; b = 0 }
  else if (hue < 120) { r = x; g = c; b = 0 }
  else if (hue < 180) { r = 0; g = c; b = x }
  else if (hue < 240) { r = 0; g = x; b = c }
  else if (hue < 300) { r = x; g = 0; b = c }
  else { r = c; g = 0; b = x }

  return "#" + byteToHex((r + m) * 255) + byteToHex((g + m) * 255) + byteToHex((b + m) * 255)
}

function hexToHsv(hex) {
  var raw = String(hex || "").trim()
  if (!isHexColor(raw)) return { h: 0, s: 0.85, v: 0.94 }
  var r = parseInt(raw.slice(1, 3), 16) / 255
  var g = parseInt(raw.slice(3, 5), 16) / 255
  var b = parseInt(raw.slice(5, 7), 16) / 255

  var max = Math.max(r, g, b)
  var min = Math.min(r, g, b)
  var delta = max - min
  var h = 0

  if (delta > 0.00001) {
    if (max === r) h = 60 * (((g - b) / delta) % 6)
    else if (max === g) h = 60 * ((b - r) / delta + 2)
    else h = 60 * ((r - g) / delta + 4)
  }
  if (h < 0) h += 360

  var s = max <= 0.00001 ? 0 : delta / max
  return { h: h, s: s, v: max }
}

function clampSpotlightRadius(value) {
  var n = Number(value)
  if (!isFinite(n)) return SPOTLIGHT_DEFAULT_RADIUS
  if (n < SPOTLIGHT_MIN_RADIUS) return SPOTLIGHT_MIN_RADIUS
  if (n > SPOTLIGHT_MAX_RADIUS) return SPOTLIGHT_MAX_RADIUS
  return Math.round(n)
}

function clampSpotlightDim(value) {
  var n = Number(value)
  if (!isFinite(n)) return SPOTLIGHT_DEFAULT_DIM
  if (n < 0.25) return 0.25
  if (n > 0.96) return 0.96
  return Math.round(n * 100) / 100
}

function drawSpotlight(ctx, width, height, cx, cy, radius, opacity, dimAlpha) {
  if (!ctx || opacity <= 0.005 || width <= 0 || height <= 0) return
  var r = clampSpotlightRadius(radius)
  var alpha = Math.max(0, Math.min(1, Number(opacity) || 0))
  var dim = clampSpotlightDim(dimAlpha)
  var x = Number(cx)
  var y = Number(cy)
  if (!isFinite(x)) x = width * 0.5
  if (!isFinite(y)) y = height * 0.5

  ctx.save()
  ctx.beginPath()
  ctx.rect(0, 0, width, height)
  ctx.moveTo(x + r, y)
  ctx.arc(x, y, r, 0, Math.PI * 2, true)
  ctx.fillStyle = "rgba(6, 8, 12, " + (dim * alpha).toFixed(3) + ")"
  ctx.fill()

  var innerR = Math.max(0, r - 18)
  if (typeof ctx.createRadialGradient === "function" && r > innerR) {
    var grad = ctx.createRadialGradient(x, y, innerR, x, y, r)
    grad.addColorStop(0, "rgba(6, 8, 12, 0)")
    grad.addColorStop(1, "rgba(6, 8, 12, " + (dim * 0.48 * alpha).toFixed(3) + ")")
    ctx.beginPath()
    ctx.arc(x, y, r, 0, Math.PI * 2)
    ctx.fillStyle = grad
    ctx.fill()
  }

  ctx.beginPath()
  ctx.arc(x, y, r, 0, Math.PI * 2)
  ctx.lineWidth = 1.75
  ctx.strokeStyle = "rgba(255, 255, 255, " + (0.34 * alpha).toFixed(3) + ")"
  ctx.stroke()
  ctx.restore()
}

function strokeWidthFor(tool, sizeIndex) {
  var idx = normalizeSizeIndex(sizeIndex)
  if (normalizeTool(tool) === "highlighter") return HIGHLIGHTER_WIDTHS[idx]
  return PEN_WIDTHS[idx]
}

function eraserRadiusFor(sizeIndex) {
  return ERASER_RADII[normalizeSizeIndex(sizeIndex)]
}

function sizeDotFor(sizeIndex) {
  return SIZE_DOT_PX[normalizeSizeIndex(sizeIndex)]
}

function clampZoom(value) {
  var n = Number(value)
  if (!isFinite(n)) return MIN_ZOOM
  if (n < MIN_ZOOM) return MIN_ZOOM
  if (n > MAX_ZOOM) return MAX_ZOOM
  return Math.round(n * 100) / 100
}

function formatZoomValue(value) {
  var n = Number(value)
  if (!isFinite(n) || n <= 0) return "1.00"
  return (Math.round(n * 100) / 100).toFixed(2)
}

function nextZoomIn(current) {
  var z = clampZoom(current)
  for (var i = 0; i < ZOOM_STEPS.length; i++) {
    if (ZOOM_STEPS[i] > z + 0.01) return ZOOM_STEPS[i]
  }
  return MAX_ZOOM
}

function nextZoomOut(current) {
  var z = clampZoom(current)
  for (var i = ZOOM_STEPS.length - 1; i >= 0; i--) {
    if (ZOOM_STEPS[i] < z - 0.01) return ZOOM_STEPS[i]
  }
  return MIN_ZOOM
}

function isIntegerZoom(value) {
  var z = clampZoom(value)
  return z >= 2.0 - 0.01 && Math.abs(z - Math.round(z)) < 0.01
}

function clampBoardZoom(value) {
  var n = Number(value)
  if (!isFinite(n)) return 1.0
  if (n < BOARD_MIN_ZOOM) return BOARD_MIN_ZOOM
  if (n > BOARD_MAX_ZOOM) return BOARD_MAX_ZOOM
  return Math.round(n * 100) / 100
}

function nextBoardZoomIn(current) {
  var z = clampBoardZoom(current)
  for (var i = 0; i < BOARD_ZOOM_STEPS.length; i++) {
    if (BOARD_ZOOM_STEPS[i] > z + 0.01) return BOARD_ZOOM_STEPS[i]
  }
  return BOARD_MAX_ZOOM
}

function nextBoardZoomOut(current) {
  var z = clampBoardZoom(current)
  for (var i = BOARD_ZOOM_STEPS.length - 1; i >= 0; i--) {
    if (BOARD_ZOOM_STEPS[i] < z - 0.01) return BOARD_ZOOM_STEPS[i]
  }
  return BOARD_MIN_ZOOM
}

function screenToWorld(sx, sy, zoom, panX, panY) {
  var z = clampBoardZoom(zoom)
  var px = Number(panX) || 0
  var py = Number(panY) || 0
  return {
    x: (Number(sx) - px) / z,
    y: (Number(sy) - py) / z
  }
}

// Infinite Miro-style canvas: allow unbounded panning in all 4 quadrants.
function clampBoardPan(panX, panY) {
  var px = Number(panX)
  var py = Number(panY)
  return {
    x: isFinite(px) ? round1(px) : 0,
    y: isFinite(py) ? round1(py) : 0
  }
}

function computeZoomedPan(oldZoom, oldPanX, oldPanY, newZoom, pivotX, pivotY) {
  var oldZ = clampBoardZoom(oldZoom)
  var newZ = clampBoardZoom(newZoom)
  var ox = Number(oldPanX) || 0
  var oy = Number(oldPanY) || 0
  var px = Number(pivotX)
  var py = Number(pivotY)
  if (!isFinite(px)) px = 0
  if (!isFinite(py)) py = 0
  var wx = (px - ox) / oldZ
  var wy = (py - oy) / oldZ
  return clampBoardPan(px - wx * newZ, py - wy * newZ)
}

function adaptiveGridStep(baseStep, zoom) {
  var step = Math.max(14, Number(baseStep) || 28)
  var z = clampBoardZoom(zoom)
  while (step * z < 18) step *= 2
  while (step * z > 64 && step > 14) step /= 2
  return step
}

function parseZoomOptionJson(raw) {
  try {
    var parsed = JSON.parse(String(raw || "{}"))
    if (parsed && parsed.float !== undefined) return clampZoom(parsed.float)
    if (parsed && parsed.value !== undefined) return clampZoom(parsed.value)
  } catch (e) {
    // Fall back to default zoom when hyprctl output is empty or invalid.
  }
  return MIN_ZOOM
}

function distPointToSegmentSq(px, py, ax, ay, bx, by) {
  var dx = bx - ax
  var dy = by - ay
  var lenSq = dx * dx + dy * dy
  if (lenSq <= 0.0001) {
    var sx = px - ax
    var sy = py - ay
    return sx * sx + sy * sy
  }
  var t = ((px - ax) * dx + (py - ay) * dy) / lenSq
  if (t < 0) t = 0
  else if (t > 1) t = 1
  var cx = ax + t * dx
  var cy = ay + t * dy
  var rx = px - cx
  var ry = py - cy
  return rx * rx + ry * ry
}

// Iterative Ramer-Douglas-Peucker simplification for low-memory smooth strokes
function simplifyPoints(points, epsilon) {
  if (!Array.isArray(points) || points.length <= 2) {
    return Array.isArray(points) ? points.slice() : []
  }
  var eps = Math.max(0, Number(epsilon) || 0.6)
  var epsSq = eps * eps
  var keep = new Array(points.length)
  for (var k = 0; k < points.length; k++) keep[k] = false
  keep[0] = true
  keep[points.length - 1] = true

  var stack = [[0, points.length - 1]]
  while (stack.length > 0) {
    var range = stack.pop()
    var start = range[0]
    var end = range[1]
    if (end - start <= 1) continue
    var a = points[start]
    var b = points[end]
    var maxDistSq = -1
    var splitIdx = -1
    for (var i = start + 1; i < end; i++) {
      var dSq = distPointToSegmentSq(points[i].x, points[i].y, a.x, a.y, b.x, b.y)
      if (dSq > maxDistSq) {
        maxDistSq = dSq
        splitIdx = i
      }
    }
    if (maxDistSq > epsSq && splitIdx !== -1) {
      keep[splitIdx] = true
      stack.push([start, splitIdx])
      stack.push([splitIdx, end])
    }
  }

  var out = []
  for (var m = 0; m < points.length; m++) {
    if (keep[m]) out.push({ x: round1(points[m].x), y: round1(points[m].y) })
  }
  return out
}

function sanitizeTextPreservingNewlines(value, maxLen) {
  var s = String(value === undefined || value === null ? "" : value)
  s = s.replace(/\r\n?/g, "\n").replace(/[\x00-\x09\x0b-\x1f\x7f]/g, "")
  var limit = Math.floor(Number(maxLen))
  if (isFinite(limit) && limit > 0 && s.length > limit) s = s.slice(0, limit)
  return s
}

function cloneStroke(stroke) {
  if (!stroke || !Array.isArray(stroke.points)) return null
  var pts = []
  var count = Math.min(stroke.points.length, MAX_POINTS_PER_STROKE)
  for (var i = 0; i < count; i++) {
    var p = stroke.points[i]
    if (!p) continue
    var x = Number(p.x)
    var y = Number(p.y)
    if (!isFinite(x) || !isFinite(y)) continue
    pts.push({ x: clampCoord(x), y: clampCoord(y) })
  }
  if (pts.length === 0) return null
  var out = {
    kind: "stroke",
    tool: stroke.tool === "highlighter" ? "highlighter" : "pen",
    colorId: normalizeColorId(stroke.colorId),
    width: Math.max(0.75, Math.min(MAX_STROKE_WIDTH, round1(Number(stroke.width) || 3))),
    points: pts
  }
  if (stroke.id !== undefined && stroke.id !== null) {
    var sid = String(stroke.id)
    if (sid !== "" && !isReservedId(sid)) out.id = sid
  }
  return out
}

function cloneStrokes(strokes) {
  if (!Array.isArray(strokes)) return []
  var out = []
  for (var i = 0; i < strokes.length; i++) {
    var copy = cloneStroke(strokes[i])
    if (copy) out.push(copy)
  }
  return out
}

function cloneItem(item) {
  if (!item || typeof item !== "object") return null
  var kind = String(item.kind || "stroke")
  if (kind === "stroke") return cloneStroke(item)

  var rawId = item.id !== undefined && item.id !== null ? String(item.id) : ""
  var id = (rawId !== "" && !isReservedId(rawId)) ? rawId : ""
  if (kind === "shape") {
    var x1 = Number(item.x1)
    var y1 = Number(item.y1)
    var x2 = Number(item.x2)
    var y2 = Number(item.y2)
    if (!isFinite(x1) || !isFinite(y1) || !isFinite(x2) || !isFinite(y2)) return null
    var sh = {
      kind: "shape",
      shape: normalizeShape(item.shape),
      colorId: normalizeColorId(item.colorId),
      fillMode: normalizeFillMode(item.fillMode),
      width: Math.max(1, Math.min(MAX_STROKE_WIDTH, round1(Number(item.width) || 4))),
      x1: clampCoord(x1),
      y1: clampCoord(y1),
      x2: clampCoord(x2),
      y2: clampCoord(y2),
      text: sanitizeTextPreservingNewlines(item.text, MAX_TEXT_LEN)
    }
    var shFs = Number(item.fontSize)
    if (isFinite(shFs) && shFs > 0) sh.fontSize = Math.max(10, Math.min(48, round1(shFs)))
    if (id) sh.id = id
    return sh
  }

  if (kind === "image") {
    if (!isSafeImagePath(item.path)) return null
    var ix = Number(item.x)
    var iy = Number(item.y)
    var iw = Number(item.w)
    var ih = Number(item.h)
    if (!isFinite(ix) || !isFinite(iy)) return null
    var natW = Math.max(1, Math.min(MAX_OBJECT_DIM, round1(Number(item.naturalW) || iw || 480)))
    var natH = Math.max(1, Math.min(MAX_OBJECT_DIM, round1(Number(item.naturalH) || ih || 320)))
    var img = {
      kind: "image",
      path: String(item.path),
      x: clampCoord(ix),
      y: clampCoord(iy),
      w: Math.max(IMAGE_MIN_SIZE, Math.min(MAX_OBJECT_DIM, round1(isFinite(iw) && iw > 0 ? iw : natW))),
      h: Math.max(IMAGE_MIN_SIZE, Math.min(MAX_OBJECT_DIM, round1(isFinite(ih) && ih > 0 ? ih : natH))),
      naturalW: natW,
      naturalH: natH
    }
    if (id) img.id = id
    return img
  }

  if (kind === "sticky") {
    var sx = Number(item.x)
    var sy = Number(item.y)
    if (!isFinite(sx) || !isFinite(sy)) return null
    var st = {
      kind: "sticky",
      colorId: normalizeColorId(item.colorId || "yellow"),
      x: clampCoord(sx),
      y: clampCoord(sy),
      w: Math.max(STICKY_MIN_W, Math.min(MAX_OBJECT_DIM, round1(Number(item.w) || STICKY_DEFAULT_W))),
      h: Math.max(STICKY_MIN_H, Math.min(MAX_OBJECT_DIM, round1(Number(item.h) || STICKY_DEFAULT_H))),
      text: sanitizeTextPreservingNewlines(item.text, MAX_TEXT_LEN)
    }
    var stFs = Number(item.fontSize)
    if (isFinite(stFs) && stFs > 0) st.fontSize = Math.max(10, Math.min(48, round1(stFs)))
    if (id) st.id = id
    return st
  }

  if (kind === "text") {
    var tx = Number(item.x)
    var ty = Number(item.y)
    if (!isFinite(tx) || !isFinite(ty)) return null
    var te = {
      kind: "text",
      colorId: normalizeColorId(item.colorId || "ink"),
      x: clampCoord(tx),
      y: clampCoord(ty),
      fontSize: Math.max(10, Math.min(96, round1(Number(item.fontSize) || TEXT_DEFAULT_SIZE))),
      text: sanitizeTextPreservingNewlines(item.text, MAX_TEXT_LEN)
    }
    if (id) te.id = id
    return te
  }

  return null
}

function cloneItems(items) {
  if (!Array.isArray(items)) return []
  var out = []
  var seenIds = newIdSet()
  var autoSeq = 1
  var limit = Math.min(items.length, MAX_ITEMS)
  for (var i = 0; i < limit; i++) {
    var copy = cloneItem(items[i])
    if (!copy) continue
    if (!copy.id || seenIds[copy.id]) {
      while (seenIds["item-" + autoSeq]) autoSeq++
      copy.id = "item-" + autoSeq
      autoSeq++
    }
    seenIds[copy.id] = true
    out.push(copy)
  }
  return out
}

function textMetricsBounds(item) {
  var text = String(item.text || "")
  var lines = text.length > 0 ? text.split("\n") : [" "]
  var fontSize = Math.max(10, Number(item.fontSize) || TEXT_DEFAULT_SIZE)
  var maxLen = 4
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].length > maxLen) maxLen = lines[i].length
  }
  var estW = Math.max(fontSize * 3, maxLen * fontSize * 0.62)
  var estH = Math.max(fontSize * 1.4, lines.length * fontSize * 1.32)
  return {
    minX: item.x,
    minY: item.y,
    maxX: item.x + estW,
    maxY: item.y + estH
  }
}

function itemBounds(item) {
  if (!item) return { minX: 0, minY: 0, maxX: 0, maxY: 0 }
  var kind = item.kind || "stroke"
  if (kind === "sticky" || kind === "image") {
    return { minX: item.x, minY: item.y, maxX: item.x + item.w, maxY: item.y + item.h }
  }
  if (kind === "text") {
    return textMetricsBounds(item)
  }
  if (kind === "shape") {
    var pad = Math.max(4, (Number(item.width) || 4) * 0.6)
    var bMinX = Math.min(item.x1, item.x2) - pad
    var bMinY = Math.min(item.y1, item.y2) - pad
    var bMaxX = Math.max(item.x1, item.x2) + pad
    var bMaxY = Math.max(item.y1, item.y2) + pad
    if (item.shape === "curvedArrow") {
      var cp = curvedControlPoint(item.x1, item.y1, item.x2, item.y2)
      bMinX = Math.min(bMinX, cp.x - pad)
      bMinY = Math.min(bMinY, cp.y - pad)
      bMaxX = Math.max(bMaxX, cp.x + pad)
      bMaxY = Math.max(bMaxY, cp.y + pad)
    } else if (item.shape === "frame") {
      bMinY -= FRAME_TITLE_H + 2
    }
    return { minX: bMinX, minY: bMinY, maxX: bMaxX, maxY: bMaxY }
  }
  // stroke
  var pts = item.points
  if (!Array.isArray(pts) || pts.length === 0) return { minX: 0, minY: 0, maxX: 0, maxY: 0 }
  var minX = pts[0].x
  var maxX = pts[0].x
  var minY = pts[0].y
  var maxY = pts[0].y
  for (var i = 1; i < pts.length; i++) {
    if (pts[i].x < minX) minX = pts[i].x
    if (pts[i].x > maxX) maxX = pts[i].x
    if (pts[i].y < minY) minY = pts[i].y
    if (pts[i].y > maxY) maxY = pts[i].y
  }
  var r = Math.max(2, (Number(item.width) || 3) * 0.5)
  return { minX: minX - r, minY: minY - r, maxX: maxX + r, maxY: maxY + r }
}

function rectIntersects(a, b) {
  return !(a.maxX < b.minX || a.minX > b.maxX || a.maxY < b.minY || a.minY > b.maxY)
}

function selectionBounds(items, ids) {
  if (!Array.isArray(items) || !Array.isArray(ids) || ids.length === 0) return null
  var wanted = newIdSet()
  for (var k = 0; k < ids.length; k++) wanted[String(ids[k])] = true
  var minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity
  var found = 0
  for (var i = 0; i < items.length; i++) {
    var it = items[i]
    if (!it || !wanted[it.id]) continue
    var b = itemBounds(it)
    if (b.minX < minX) minX = b.minX
    if (b.minY < minY) minY = b.minY
    if (b.maxX > maxX) maxX = b.maxX
    if (b.maxY > maxY) maxY = b.maxY
    found++
  }
  if (found === 0 || !isFinite(minX)) return null
  return { minX: minX, minY: minY, maxX: maxX, maxY: maxY }
}

function itemIntersectsRect(item, rect) {
  if (!item || !rect) return false
  var r = {
    minX: Math.min(rect.minX, rect.maxX),
    minY: Math.min(rect.minY, rect.maxY),
    maxX: Math.max(rect.minX, rect.maxX),
    maxY: Math.max(rect.minY, rect.maxY)
  }
  var b = itemBounds(item)
  if (!rectIntersects(b, r)) return false
  // Avoid grabbing a frame when marquee-selecting items completely inside it
  if (item.kind === "shape" && item.shape === "frame") {
    var inside = r.minX > b.minX + 12 && r.maxX < b.maxX - 12
      && r.minY > Math.min(item.y1, item.y2) + 12 && r.maxY < b.maxY - 12
    if (inside) return false
  }
  return true
}

function objectAnchorPoints(item) {
  if (!item) return []
  if (item.kind === "sticky" || item.kind === "image") {
    return [
      { x: round1(item.x + item.w * 0.5), y: round1(item.y) },
      { x: round1(item.x + item.w), y: round1(item.y + item.h * 0.5) },
      { x: round1(item.x + item.w * 0.5), y: round1(item.y + item.h) },
      { x: round1(item.x), y: round1(item.y + item.h * 0.5) }
    ]
  }
  if (item.kind === "shape" && !isConnectorShape(item.shape) && item.shape !== "frame") {
    var rx = Math.min(item.x1, item.x2)
    var ry = Math.min(item.y1, item.y2)
    var rw = Math.abs(item.x2 - item.x1)
    var rh = Math.abs(item.y2 - item.y1)
    return [
      { x: round1(rx + rw * 0.5), y: round1(ry) },
      { x: round1(rx + rw), y: round1(ry + rh * 0.5) },
      { x: round1(rx + rw * 0.5), y: round1(ry + rh) },
      { x: round1(rx), y: round1(ry + rh * 0.5) }
    ]
  }
  return []
}

function findNearestAnchor(items, excludeId, wx, wy, maxDist) {
  if (!Array.isArray(items) || items.length === 0) return null
  var limit = Math.max(4, Number(maxDist) || 14)
  var bestDistSq = limit * limit
  var best = null
  for (var i = 0; i < items.length; i++) {
    var it = items[i]
    if (!it || (excludeId && it.id === excludeId)) continue
    var anchors = objectAnchorPoints(it)
    for (var a = 0; a < anchors.length; a++) {
      var dx = wx - anchors[a].x
      var dy = wy - anchors[a].y
      var dSq = dx * dx + dy * dy
      if (dSq <= bestDistSq) {
        bestDistSq = dSq
        best = { x: anchors[a].x, y: anchors[a].y, itemId: it.id }
      }
    }
  }
  return best
}

function computeSnapGuides(items, movingIds, movingBounds, threshold) {
  var result = { dx: 0, dy: 0, guides: [] }
  if (!Array.isArray(items) || !movingBounds) return result
  var thr = Math.max(2, Number(threshold) || 6)
  var skip = newIdSet()
  if (Array.isArray(movingIds)) {
    for (var k = 0; k < movingIds.length; k++) skip[String(movingIds[k])] = true
  }
  var mxPts = [movingBounds.minX, (movingBounds.minX + movingBounds.maxX) * 0.5, movingBounds.maxX]
  var myPts = [movingBounds.minY, (movingBounds.minY + movingBounds.maxY) * 0.5, movingBounds.maxY]

  var bestAbsX = thr + 0.001
  var bestDx = 0
  var bestGuideX = null
  var bestAbsY = thr + 0.001
  var bestDy = 0
  var bestGuideY = null

  for (var i = 0; i < items.length; i++) {
    var it = items[i]
    if (!it || skip[it.id] || it.kind === "stroke") continue
    var b = itemBounds(it)
    var txPts = [b.minX, (b.minX + b.maxX) * 0.5, b.maxX]
    var tyPts = [b.minY, (b.minY + b.maxY) * 0.5, b.maxY]

    for (var mx = 0; mx < 3; mx++) {
      for (var tx = 0; tx < 3; tx++) {
        var ddx = txPts[tx] - mxPts[mx]
        var adx = Math.abs(ddx)
        if (adx < bestAbsX) {
          bestAbsX = adx
          bestDx = ddx
          bestGuideX = {
            axis: "x",
            pos: txPts[tx],
            from: Math.min(movingBounds.minY, b.minY) - 24,
            to: Math.max(movingBounds.maxY, b.maxY) + 24
          }
        }
      }
    }
    for (var my = 0; my < 3; my++) {
      for (var ty = 0; ty < 3; ty++) {
        var ddy = tyPts[ty] - myPts[my]
        var ady = Math.abs(ddy)
        if (ady < bestAbsY) {
          bestAbsY = ady
          bestDy = ddy
          bestGuideY = {
            axis: "y",
            pos: tyPts[ty],
            from: Math.min(movingBounds.minX, b.minX) - 24,
            to: Math.max(movingBounds.maxX, b.maxX) + 24
          }
        }
      }
    }
  }

  if (bestGuideX) {
    result.dx = round1(bestDx)
    result.guides.push(bestGuideX)
  }
  if (bestGuideY) {
    result.dy = round1(bestDy)
    result.guides.push(bestGuideY)
  }
  return result
}

function computeFitCamera(items, viewW, viewH, padding) {
  if (!Array.isArray(items) || items.length === 0 || viewW <= 0 || viewH <= 0) {
    return { zoom: 1.0, panX: 0, panY: 0 }
  }
  var pad = Math.max(20, Number(padding) || 80)
  var minX = Infinity
  var minY = Infinity
  var maxX = -Infinity
  var maxY = -Infinity
  for (var i = 0; i < items.length; i++) {
    var b = itemBounds(items[i])
    if (b.minX < minX) minX = b.minX
    if (b.minY < minY) minY = b.minY
    if (b.maxX > maxX) maxX = b.maxX
    if (b.maxY > maxY) maxY = b.maxY
  }
  if (!isFinite(minX) || !isFinite(minY)) return { zoom: 1.0, panX: 0, panY: 0 }
  var contentW = Math.max(40, maxX - minX)
  var contentH = Math.max(40, maxY - minY)
  var availW = Math.max(40, viewW - pad * 2)
  var availH = Math.max(40, viewH - pad * 2)
  var zoom = Math.min(2.0, Math.max(0.25, Math.min(availW / contentW, availH / contentH)))
  zoom = Math.round(zoom * 100) / 100
  var cx = (minX + maxX) * 0.5
  var cy = (minY + maxY) * 0.5
  return {
    zoom: zoom,
    panX: round1(viewW * 0.5 - cx * zoom),
    panY: round1(viewH * 0.5 - cy * zoom)
  }
}

function strokeHitTest(stroke, x, y, eraserRadius) {
  if (!stroke || !Array.isArray(stroke.points) || stroke.points.length === 0) return false
  var threshold = Math.max(1, Number(eraserRadius) || 14) + Math.max(0, Number(stroke.width) || 0) * 0.5
  var thresholdSq = threshold * threshold
  var pts = stroke.points
  if (pts.length === 1) {
    var dx = x - pts[0].x
    var dy = y - pts[0].y
    return dx * dx + dy * dy <= thresholdSq
  }
  for (var i = 1; i < pts.length; i++) {
    if (distPointToSegmentSq(x, y, pts[i - 1].x, pts[i - 1].y, pts[i].x, pts[i].y) <= thresholdSq) {
      return true
    }
  }
  return false
}

function elbowPoints(x1, y1, x2, y2) {
  var dx = x2 - x1
  var dy = y2 - y1
  if (Math.abs(dx) >= Math.abs(dy)) {
    var midX = (x1 + x2) * 0.5
    return [{ x: x1, y: y1 }, { x: midX, y: y1 }, { x: midX, y: y2 }, { x: x2, y: y2 }]
  }
  var midY = (y1 + y2) * 0.5
  return [{ x: x1, y: y1 }, { x: x1, y: midY }, { x: x2, y: midY }, { x: x2, y: y2 }]
}

function curvedControlPoint(x1, y1, x2, y2) {
  var mx = (x1 + x2) * 0.5
  var my = (y1 + y2) * 0.5
  var dx = x2 - x1
  var dy = y2 - y1
  var len = Math.sqrt(dx * dx + dy * dy)
  if (len < 1) return { x: mx, y: my }
  var offset = Math.min(90, len * 0.24)
  return { x: mx - (dy / len) * offset, y: my + (dx / len) * offset }
}

function quadraticPoint(p0x, p0y, cpx, cpy, p1x, p1y, t) {
  var u = 1 - t
  return {
    x: u * u * p0x + 2 * u * t * cpx + t * t * p1x,
    y: u * u * p0y + 2 * u * t * cpy + t * t * p1y
  }
}

function itemHitTest(item, wx, wy, tolerance) {
  if (!item) return false
  var tol = Math.max(2, Number(tolerance) || 8)
  var kind = item.kind || "stroke"
  if (kind === "stroke") return strokeHitTest(item, wx, wy, tol)
  if (kind === "sticky" || kind === "image") {
    return wx >= item.x - tol * 0.5 && wx <= item.x + item.w + tol * 0.5
      && wy >= item.y - tol * 0.5 && wy <= item.y + item.h + tol * 0.5
  }
  if (kind === "text") {
    var tb = textMetricsBounds(item)
    return wx >= tb.minX - tol && wx <= tb.maxX + tol && wy >= tb.minY - tol && wy <= tb.maxY + tol
  }
  if (kind === "shape") {
    var thr = tol + (Number(item.width) || 4) * 0.5
    var thrSq = thr * thr
    if (item.shape === "elbowArrow") {
      var epts = elbowPoints(item.x1, item.y1, item.x2, item.y2)
      for (var ei = 1; ei < epts.length; ei++) {
        if (distPointToSegmentSq(wx, wy, epts[ei - 1].x, epts[ei - 1].y, epts[ei].x, epts[ei].y) <= thrSq) {
          return true
        }
      }
      return false
    }
    if (item.shape === "curvedArrow") {
      var cp = curvedControlPoint(item.x1, item.y1, item.x2, item.y2)
      var prevPt = { x: item.x1, y: item.y1 }
      for (var ci = 1; ci <= 12; ci++) {
        var curPt = quadraticPoint(item.x1, item.y1, cp.x, cp.y, item.x2, item.y2, ci / 12)
        if (distPointToSegmentSq(wx, wy, prevPt.x, prevPt.y, curPt.x, curPt.y) <= thrSq) return true
        prevPt = curPt
      }
      return false
    }
    if (isConnectorShape(item.shape)) {
      return distPointToSegmentSq(wx, wy, item.x1, item.y1, item.x2, item.y2) <= thrSq
    }
    var minX = Math.min(item.x1, item.x2) - tol * 0.5
    var maxX = Math.max(item.x1, item.x2) + tol * 0.5
    var minY = Math.min(item.y1, item.y2) - tol * 0.5 - (item.shape === "frame" ? FRAME_TITLE_H : 0)
    var maxY = Math.max(item.y1, item.y2) + tol * 0.5
    return wx >= minX && wx <= maxX && wy >= minY && wy <= maxY
  }
  return false
}

function translateItem(item, dx, dy) {
  var copy = cloneItem(item)
  if (!copy) return null
  var ox = Number(dx) || 0
  var oy = Number(dy) || 0
  if (copy.kind === "stroke") {
    var pts = []
    for (var i = 0; i < copy.points.length; i++) {
      pts.push({ x: round1(copy.points[i].x + ox), y: round1(copy.points[i].y + oy) })
    }
    copy.points = pts
  } else if (copy.kind === "shape") {
    copy.x1 = round1(copy.x1 + ox)
    copy.y1 = round1(copy.y1 + oy)
    copy.x2 = round1(copy.x2 + ox)
    copy.y2 = round1(copy.y2 + oy)
  } else {
    copy.x = round1(copy.x + ox)
    copy.y = round1(copy.y + oy)
  }
  return copy
}

function resizeItem(item, newW, newH, keepAspect) {
  var copy = cloneItem(item)
  if (!copy) return null
  if (copy.kind === "sticky") {
    copy.w = Math.max(STICKY_MIN_W, round1(Number(newW) || copy.w))
    copy.h = Math.max(STICKY_MIN_H, round1(Number(newH) || copy.h))
    return copy
  }
  if (copy.kind === "image") {
    var rawW = Number(newW)
    var rawH = Number(newH)
    if (!isFinite(rawW) || rawW <= 0) rawW = copy.w
    if (!isFinite(rawH) || rawH <= 0) rawH = copy.h
    if (keepAspect !== false) {
      var ratio = (copy.naturalW > 0 && copy.naturalH > 0)
        ? (copy.naturalW / copy.naturalH)
        : (copy.w / Math.max(1, copy.h))
      if (Math.abs(rawW - copy.w) >= Math.abs(rawH - copy.h) * ratio) {
        rawW = Math.max(IMAGE_MIN_SIZE, rawW)
        rawH = rawW / ratio
        if (rawH < IMAGE_MIN_SIZE) {
          rawH = IMAGE_MIN_SIZE
          rawW = rawH * ratio
        }
      } else {
        rawH = Math.max(IMAGE_MIN_SIZE, rawH)
        rawW = rawH * ratio
        if (rawW < IMAGE_MIN_SIZE) {
          rawW = IMAGE_MIN_SIZE
          rawH = rawW / ratio
        }
      }
    } else {
      rawW = Math.max(IMAGE_MIN_SIZE, rawW)
      rawH = Math.max(IMAGE_MIN_SIZE, rawH)
    }
    copy.w = round1(rawW)
    copy.h = round1(rawH)
    return copy
  }
  if (copy.kind === "shape") {
    if (isConnectorShape(copy.shape)) {
      copy.x2 = round1(copy.x1 + (Number(newW) || 0))
      copy.y2 = round1(copy.y1 + (Number(newH) || 0))
      return copy
    }
    var sw = Number(newW)
    var sh = Number(newH)
    if (!isFinite(sw)) sw = copy.x2 - copy.x1
    if (!isFinite(sh)) sh = copy.y2 - copy.y1
    if (Math.abs(sw) < SHAPE_MIN_DIM) sw = sw < 0 ? -SHAPE_MIN_DIM : SHAPE_MIN_DIM
    if (Math.abs(sh) < SHAPE_MIN_DIM) sh = sh < 0 ? -SHAPE_MIN_DIM : SHAPE_MIN_DIM
    if (keepAspect === true) {
      var side = Math.max(Math.abs(sw), Math.abs(sh))
      sw = sw < 0 ? -side : side
      sh = sh < 0 ? -side : side
    }
    copy.x2 = round1(copy.x1 + sw)
    copy.y2 = round1(copy.y1 + sh)
    return copy
  }
  return copy
}

function resizeItemFromCorner(item, corner, wx, wy, keepAspect) {
  var copy = cloneItem(item)
  if (!copy) return null
  var c = String(corner || "br")
  var isLeft = (c === "tl" || c === "bl")
  var isTop = (c === "tl" || c === "tr")

  if (copy.kind === "sticky" || copy.kind === "image") {
    var right = copy.x + copy.w
    var bottom = copy.y + copy.h
    var anchorX = isLeft ? right : copy.x
    var anchorY = isTop ? bottom : copy.y
    var rawW = isLeft ? (anchorX - wx) : (wx - anchorX)
    var rawH = isTop ? (anchorY - wy) : (wy - anchorY)
    var minW = copy.kind === "image" ? IMAGE_MIN_SIZE : STICKY_MIN_W
    var minH = copy.kind === "image" ? IMAGE_MIN_SIZE : STICKY_MIN_H
    rawW = Math.max(minW, isFinite(rawW) ? rawW : copy.w)
    rawH = Math.max(minH, isFinite(rawH) ? rawH : copy.h)

    if (copy.kind === "image" && keepAspect !== false) {
      var ratio = (copy.naturalW > 0 && copy.naturalH > 0)
        ? (copy.naturalW / copy.naturalH)
        : (copy.w / Math.max(1, copy.h))
      if (Math.abs(rawW - copy.w) >= Math.abs(rawH - copy.h) * ratio) {
        rawH = rawW / ratio
        if (rawH < IMAGE_MIN_SIZE) {
          rawH = IMAGE_MIN_SIZE
          rawW = rawH * ratio
        }
      } else {
        rawW = rawH * ratio
        if (rawW < IMAGE_MIN_SIZE) {
          rawW = IMAGE_MIN_SIZE
          rawH = rawW / ratio
        }
      }
    }

    copy.w = round1(rawW)
    copy.h = round1(rawH)
    copy.x = round1(isLeft ? (anchorX - copy.w) : anchorX)
    copy.y = round1(isTop ? (anchorY - copy.h) : anchorY)
    return copy
  }

  if (copy.kind === "shape" && !isConnectorShape(copy.shape)) {
    var rx1 = Math.min(copy.x1, copy.x2)
    var ry1 = Math.min(copy.y1, copy.y2)
    var rx2 = Math.max(copy.x1, copy.x2)
    var ry2 = Math.max(copy.y1, copy.y2)
    var ax = isLeft ? rx2 : rx1
    var ay = isTop ? ry2 : ry1
    var rawW = isLeft ? (ax - wx) : (wx - ax)
    var rawH = isTop ? (ay - wy) : (wy - ay)
    var nw = Math.max(SHAPE_MIN_DIM, Math.min(MAX_OBJECT_DIM, isFinite(rawW) ? rawW : (rx2 - rx1)))
    var nh = Math.max(SHAPE_MIN_DIM, Math.min(MAX_OBJECT_DIM, isFinite(rawH) ? rawH : (ry2 - ry1)))
    if (keepAspect === true) {
      var sq = Math.min(MAX_OBJECT_DIM, Math.max(nw, nh))
      nw = sq
      nh = sq
    }
    copy.x1 = clampCoord(isLeft ? (ax - nw) : ax)
    copy.y1 = clampCoord(isTop ? (ay - nh) : ay)
    copy.x2 = clampCoord(copy.x1 + nw)
    copy.y2 = clampCoord(copy.y1 + nh)
    return copy
  }

  return copy
}

// Lightweight delta command undo/redo
function applyHistoryEntry(items, entry, isUndo) {
  var next = Array.isArray(items) ? items.slice() : []
  if (!entry || !entry.op) return next

  if (entry.op === "add") {
    if (isUndo) {
      if (entry.item && entry.item.id) {
        for (var i = next.length - 1; i >= 0; i--) {
          if (next[i] && next[i].id === entry.item.id) {
            next.splice(i, 1)
            break
          }
        }
      }
    } else if (entry.item && next.length < MAX_ITEMS) {
      var addedItem = cloneItem(entry.item)
      if (addedItem) next.push(addedItem)
    }
    return next
  }

  if (entry.op === "remove") {
    var list = Array.isArray(entry.entries) ? entry.entries : []
    if (isUndo) {
      var sortedAsc = list.filter(function(e) { return e && e.item }).slice().sort(function(a, b) {
        var ia = isFinite(Number(a.index)) ? Number(a.index) : next.length
        var ib = isFinite(Number(b.index)) ? Number(b.index) : next.length
        return ia - ib
      })
      for (var r = 0; r < sortedAsc.length; r++) {
        if (next.length >= MAX_ITEMS) break
        var clonedRem = cloneItem(sortedAsc[r].item)
        if (!clonedRem) continue
        var rawIdx = Number(sortedAsc[r].index)
        var idx = isFinite(rawIdx) ? Math.max(0, Math.min(next.length, Math.floor(rawIdx))) : next.length
        next.splice(idx, 0, clonedRem)
      }
    } else {
      var ids = newIdSet()
      for (var d = 0; d < list.length; d++) {
        if (list[d] && list[d].item && list[d].item.id) ids[list[d].item.id] = true
      }
      next = next.filter(function(it) { return !it || !ids[it.id] })
    }
    return next
  }

  if (entry.op === "move") {
    var dx = Number(entry.dx)
    var dy = Number(entry.dy)
    if (!isFinite(dx) || !isFinite(dy)) return next
    var sign = isUndo ? -1 : 1
    for (var m = 0; m < next.length; m++) {
      if (next[m] && next[m].id === entry.id) {
        var movedItem = translateItem(next[m], dx * sign, dy * sign)
        if (movedItem) next[m] = movedItem
        break
      }
    }
    return next
  }

  if (entry.op === "update") {
    var target = isUndo ? entry.prev : entry.next
    var clonedTarget = target ? cloneItem(target) : null
    if (clonedTarget) {
      for (var u = 0; u < next.length; u++) {
        if (next[u] && next[u].id === entry.id) {
          next[u] = clonedTarget
          break
        }
      }
    }
    return next
  }

  if (entry.op === "reorder") {
    var srcIdx = -1
    for (var ri = 0; ri < next.length; ri++) {
      if (next[ri] && next[ri].id === entry.id) {
        srcIdx = ri
        break
      }
    }
    if (srcIdx !== -1) {
      var moved = next.splice(srcIdx, 1)[0]
      var rawDst = Number(isUndo ? entry.fromIndex : entry.toIndex)
      var dstIdx = isFinite(rawDst) ? Math.max(0, Math.min(next.length, Math.floor(rawDst))) : srcIdx
      next.splice(dstIdx, 0, moved)
    }
    return next
  }

  if (entry.op === "reorderMany") {
    var orderIds = isUndo ? entry.prevOrderIds : entry.nextOrderIds
    if (Array.isArray(orderIds) && orderIds.length > 0) {
      var byId = newIdSet()
      for (var oi = 0; oi < next.length; oi++) {
        if (next[oi] && next[oi].id) byId[next[oi].id] = next[oi]
      }
      var reordered = []
      var placed = newIdSet()
      for (var ok = 0; ok < orderIds.length; ok++) {
        var oid = String(orderIds[ok] || "")
        if (oid && byId[oid] && !placed[oid]) {
          reordered.push(byId[oid])
          placed[oid] = true
        }
      }
      for (var rem = 0; rem < next.length; rem++) {
        if (next[rem] && !placed[next[rem].id]) reordered.push(next[rem])
      }
      return reordered
    }
    return next
  }

  if (entry.op === "addMany") {
    var addList = Array.isArray(entry.items) ? entry.items : []
    if (isUndo) {
      var remIds = newIdSet()
      for (var ai = 0; ai < addList.length; ai++) {
        if (addList[ai] && addList[ai].id) remIds[addList[ai].id] = true
      }
      next = next.filter(function(it) { return !it || !remIds[it.id] })
    } else {
      for (var aj = 0; aj < addList.length; aj++) {
        if (next.length >= MAX_ITEMS) break
        var ac = cloneItem(addList[aj])
        if (ac) next.push(ac)
      }
    }
    return next
  }

  if (entry.op === "moveMany") {
    var mdx = Number(entry.dx)
    var mdy = Number(entry.dy)
    if (!isFinite(mdx) || !isFinite(mdy)) return next
    var mSign = isUndo ? -1 : 1
    var mSet = newIdSet()
    var mIds = Array.isArray(entry.ids) ? entry.ids : []
    for (var mk = 0; mk < mIds.length; mk++) mSet[String(mIds[mk])] = true
    for (var mm = 0; mm < next.length; mm++) {
      if (next[mm] && mSet[next[mm].id]) {
        var mmMoved = translateItem(next[mm], mdx * mSign, mdy * mSign)
        if (mmMoved) next[mm] = mmMoved
      }
    }
    return next
  }

  if (entry.op === "updateMany") {
    var arr = isUndo ? entry.prevs : entry.nexts
    if (Array.isArray(arr)) {
      var map = newIdSet()
      for (var uk = 0; uk < arr.length; uk++) {
        if (arr[uk] && arr[uk].id) map[arr[uk].id] = arr[uk]
      }
      for (var um = 0; um < next.length; um++) {
        if (next[um] && map[next[um].id]) {
          var uc = cloneItem(map[next[um].id])
          if (uc) next[um] = uc
        }
      }
    }
    return next
  }

  if (entry.op === "clear") {
    return isUndo ? cloneItems(entry.items) : []
  }

  return next
}

function roundedRectPath(ctx, x, y, w, h, r) {
  var rad = Math.max(0, Math.min(r, Math.abs(w) * 0.5, Math.abs(h) * 0.5))
  var rx = w >= 0 ? x : x + w
  var ry = h >= 0 ? y : y + h
  var rw = Math.abs(w)
  var rh = Math.abs(h)
  ctx.beginPath()
  ctx.moveTo(rx + rad, ry)
  ctx.lineTo(rx + rw - rad, ry)
  ctx.quadraticCurveTo(rx + rw, ry, rx + rw, ry + rad)
  ctx.lineTo(rx + rw, ry + rh - rad)
  ctx.quadraticCurveTo(rx + rw, ry + rh, rx + rw - rad, ry + rh)
  ctx.lineTo(rx + rad, ry + rh)
  ctx.quadraticCurveTo(rx, ry + rh, rx, ry + rh - rad)
  ctx.lineTo(rx, ry + rad)
  ctx.quadraticCurveTo(rx, ry, rx + rad, ry)
  ctx.closePath()
}

function wrapTextLines(ctx, text, maxWidth) {
  var raw = String(text || "")
  if (!raw) return []
  var paragraphs = raw.split("\n")
  var lines = []
  var hasMeasure = ctx && typeof ctx.measureText === "function"
  for (var p = 0; p < paragraphs.length; p++) {
    var para = paragraphs[p]
    if (!para) {
      lines.push("")
      continue
    }
    if (!hasMeasure || !maxWidth || maxWidth <= 0) {
      lines.push(para)
      continue
    }
    var words = para.split(" ")
    var line = ""
    for (var i = 0; i < words.length; i++) {
      var candidate = line ? (line + " " + words[i]) : words[i]
      if (ctx.measureText(candidate).width <= maxWidth || !line) {
        line = candidate
      } else {
        lines.push(line)
        line = words[i]
      }
    }
    if (line) lines.push(line)
  }
  return lines
}

function drawStroke(ctx, stroke, onLightSurface) {
  if (!ctx || !stroke || !Array.isArray(stroke.points) || stroke.points.length === 0) return
  var pts = stroke.points
  var isHighlighter = stroke.tool === "highlighter"
  var hex = resolveColorHex(stroke.colorId, onLightSurface, isHighlighter)
  var width = Math.max(0.75, Number(stroke.width) || 3)

  ctx.save()
  ctx.lineCap = "round"
  ctx.lineJoin = "round"
  ctx.globalAlpha = isHighlighter ? HIGHLIGHTER_ALPHA : 1.0
  ctx.strokeStyle = hex
  ctx.fillStyle = hex
  ctx.lineWidth = width

  if (pts.length === 1) {
    ctx.beginPath()
    ctx.arc(pts[0].x, pts[0].y, width * 0.5, 0, Math.PI * 2)
    ctx.fill()
  } else if (pts.length === 2) {
    ctx.beginPath()
    ctx.moveTo(pts[0].x, pts[0].y)
    ctx.lineTo(pts[1].x, pts[1].y)
    ctx.stroke()
  } else {
    ctx.beginPath()
    ctx.moveTo(pts[0].x, pts[0].y)
    for (var i = 1; i < pts.length - 1; i++) {
      var midX = (pts[i].x + pts[i + 1].x) * 0.5
      var midY = (pts[i].y + pts[i + 1].y) * 0.5
      ctx.quadraticCurveTo(pts[i].x, pts[i].y, midX, midY)
    }
    var last = pts[pts.length - 1]
    ctx.lineTo(last.x, last.y)
    ctx.stroke()
  }

  ctx.restore()
}

function traceStarPoints(rx, ry, rw, rh) {
  var cx = rx + rw * 0.5
  var cy = ry + rh * 0.5
  var outerX = rw * 0.5
  var outerY = rh * 0.5
  var innerX = outerX * 0.42
  var innerY = outerY * 0.42
  var pts = []
  for (var i = 0; i < 10; i++) {
    var ang = -Math.PI * 0.5 + (i * Math.PI) / 5
    var useOuter = (i % 2 === 0)
    pts.push({
      x: cx + Math.cos(ang) * (useOuter ? outerX : innerX),
      y: cy + Math.sin(ang) * (useOuter ? outerY : innerY)
    })
  }
  return pts
}

function buildClosedShapePath(ctx, shapeName, rx, ry, rw, rh) {
  if (shapeName === "rect") {
    roundedRectPath(ctx, rx, ry, rw, rh, 4)
    return
  }
  if (shapeName === "roundRect") {
    roundedRectPath(ctx, rx, ry, rw, rh, Math.min(22, Math.min(rw, rh) * 0.28))
    return
  }
  if (shapeName === "pill") {
    roundedRectPath(ctx, rx, ry, rw, rh, Math.min(rw, rh) * 0.5)
    return
  }
  if (shapeName === "trapezoid") {
    var tInset = rw * 0.18
    ctx.beginPath()
    ctx.moveTo(rx + tInset, ry)
    ctx.lineTo(rx + rw - tInset, ry)
    ctx.lineTo(rx + rw, ry + rh)
    ctx.lineTo(rx, ry + rh)
    ctx.closePath()
    return
  }
  if (shapeName === "blockArrow") {
    var headX = rx + rw * 0.64
    var shTop = ry + rh * 0.26
    var shBot = ry + rh * 0.74
    ctx.beginPath()
    ctx.moveTo(rx, shTop)
    ctx.lineTo(headX, shTop)
    ctx.lineTo(headX, ry)
    ctx.lineTo(rx + rw, ry + rh * 0.5)
    ctx.lineTo(headX, ry + rh)
    ctx.lineTo(headX, shBot)
    ctx.lineTo(rx, shBot)
    ctx.closePath()
    return
  }
  if (shapeName === "chevron") {
    var notch = Math.min(rw * 0.24, rh * 0.45)
    ctx.beginPath()
    ctx.moveTo(rx, ry)
    ctx.lineTo(rx + rw - notch, ry)
    ctx.lineTo(rx + rw, ry + rh * 0.5)
    ctx.lineTo(rx + rw - notch, ry + rh)
    ctx.lineTo(rx, ry + rh)
    ctx.lineTo(rx + notch, ry + rh * 0.5)
    ctx.closePath()
    return
  }
  if (shapeName === "document") {
    var waveY = ry + rh * 0.86
    var amp = rh * 0.14
    ctx.beginPath()
    ctx.moveTo(rx, ry)
    ctx.lineTo(rx + rw, ry)
    ctx.lineTo(rx + rw, waveY)
    ctx.bezierCurveTo(rx + rw * 0.75, waveY - amp, rx + rw * 0.25, waveY + amp, rx, waveY)
    ctx.closePath()
    return
  }
  if (shapeName === "ellipse") {
    var cx = rx + rw * 0.5
    var cy = ry + rh * 0.5
    ctx.save()
    ctx.translate(cx, cy)
    ctx.scale(Math.max(1, rw * 0.5), Math.max(1, rh * 0.5))
    ctx.beginPath()
    ctx.arc(0, 0, 1, 0, Math.PI * 2)
    ctx.restore()
    return
  }
  if (shapeName === "diamond") {
    ctx.beginPath()
    ctx.moveTo(rx + rw * 0.5, ry)
    ctx.lineTo(rx + rw, ry + rh * 0.5)
    ctx.lineTo(rx + rw * 0.5, ry + rh)
    ctx.lineTo(rx, ry + rh * 0.5)
    ctx.closePath()
    return
  }
  if (shapeName === "triangle") {
    ctx.beginPath()
    ctx.moveTo(rx + rw * 0.5, ry)
    ctx.lineTo(rx + rw, ry + rh)
    ctx.lineTo(rx, ry + rh)
    ctx.closePath()
    return
  }
  if (shapeName === "parallelogram") {
    var skew = rw * 0.18
    ctx.beginPath()
    ctx.moveTo(rx + skew, ry)
    ctx.lineTo(rx + rw, ry)
    ctx.lineTo(rx + rw - skew, ry + rh)
    ctx.lineTo(rx, ry + rh)
    ctx.closePath()
    return
  }
  if (shapeName === "hexagon") {
    var inset = rw * 0.22
    ctx.beginPath()
    ctx.moveTo(rx + inset, ry)
    ctx.lineTo(rx + rw - inset, ry)
    ctx.lineTo(rx + rw, ry + rh * 0.5)
    ctx.lineTo(rx + rw - inset, ry + rh)
    ctx.lineTo(rx + inset, ry + rh)
    ctx.lineTo(rx, ry + rh * 0.5)
    ctx.closePath()
    return
  }
  if (shapeName === "star") {
    var sp = traceStarPoints(rx, ry, rw, rh)
    ctx.beginPath()
    ctx.moveTo(sp[0].x, sp[0].y)
    for (var si = 1; si < sp.length; si++) ctx.lineTo(sp[si].x, sp[si].y)
    ctx.closePath()
    return
  }
  if (shapeName === "cloud") {
    ctx.beginPath()
    ctx.moveTo(rx + rw * 0.22, ry + rh * 0.84)
    ctx.bezierCurveTo(rx - rw * 0.02, ry + rh * 0.84, rx - rw * 0.02, ry + rh * 0.44, rx + rw * 0.18, ry + rh * 0.42)
    ctx.bezierCurveTo(rx + rw * 0.20, ry + rh * 0.12, rx + rw * 0.46, ry + rh * 0.06, rx + rw * 0.56, ry + rh * 0.22)
    ctx.bezierCurveTo(rx + rw * 0.72, ry + rh * 0.06, rx + rw * 0.90, ry + rh * 0.22, rx + rw * 0.86, ry + rh * 0.42)
    ctx.bezierCurveTo(rx + rw * 1.03, ry + rh * 0.48, rx + rw * 1.02, ry + rh * 0.84, rx + rw * 0.78, ry + rh * 0.84)
    ctx.closePath()
    return
  }
  if (shapeName === "cylinder") {
    var capH = Math.max(8, Math.min(26, rh * 0.18))
    ctx.beginPath()
    ctx.moveTo(rx, ry + capH)
    ctx.quadraticCurveTo(rx, ry, rx + rw * 0.5, ry)
    ctx.quadraticCurveTo(rx + rw, ry, rx + rw, ry + capH)
    ctx.lineTo(rx + rw, ry + rh - capH)
    ctx.quadraticCurveTo(rx + rw, ry + rh, rx + rw * 0.5, ry + rh)
    ctx.quadraticCurveTo(rx, ry + rh, rx, ry + rh - capH)
    ctx.closePath()
    return
  }
  if (shapeName === "callout") {
    var bodyH = rh * 0.78
    var r = Math.max(4, Math.min(16, rw * 0.12, bodyH * 0.25))
    ctx.beginPath()
    ctx.moveTo(rx + r, ry)
    ctx.lineTo(rx + rw - r, ry)
    ctx.quadraticCurveTo(rx + rw, ry, rx + rw, ry + r)
    ctx.lineTo(rx + rw, ry + bodyH - r)
    ctx.quadraticCurveTo(rx + rw, ry + bodyH, rx + rw - r, ry + bodyH)
    ctx.lineTo(rx + rw * 0.36, ry + bodyH)
    ctx.lineTo(rx + rw * 0.18, ry + rh)
    ctx.lineTo(rx + rw * 0.20, ry + bodyH)
    ctx.lineTo(rx + r, ry + bodyH)
    ctx.quadraticCurveTo(rx, ry + bodyH, rx, ry + bodyH - r)
    ctx.lineTo(rx, ry + r)
    ctx.quadraticCurveTo(rx, ry, rx + r, ry)
    ctx.closePath()
    return
  }
  roundedRectPath(ctx, rx, ry, rw, rh, 6)
}

function drawArrowHead(ctx, tipX, tipY, fromX, fromY, headLen) {
  var dx = tipX - fromX
  var dy = tipY - fromY
  var len = Math.sqrt(dx * dx + dy * dy)
  if (len < 2) return
  var angle = Math.atan2(dy, dx)
  ctx.beginPath()
  ctx.moveTo(tipX, tipY)
  ctx.lineTo(tipX - headLen * Math.cos(angle - Math.PI / 6), tipY - headLen * Math.sin(angle - Math.PI / 6))
  ctx.lineTo(tipX - headLen * Math.cos(angle + Math.PI / 6), tipY - headLen * Math.sin(angle + Math.PI / 6))
  ctx.closePath()
  ctx.fill()
}

function drawFrameLabel(ctx, rx, ry, title, hex, onLightSurface) {
  var label = String(title || "Frame")
  ctx.save()
  ctx.font = "bold 13px sans-serif"
  var estW = (typeof ctx.measureText === "function" ? ctx.measureText(label).width : label.length * 8) + 18
  var tabH = FRAME_TITLE_H - 4
  var tabY = ry - tabH - 4
  roundedRectPath(ctx, rx, tabY, Math.max(54, estW), tabH, 6)
  ctx.fillStyle = hex
  ctx.fill()
  ctx.fillStyle = isColorLight(hex) ? "#111318" : "#FFFFFF"
  ctx.textBaseline = "middle"
  ctx.fillText(label, rx + 9, tabY + tabH * 0.5)
  ctx.restore()
}

function drawShapeText(ctx, text, rx, ry, rw, rh, fillMode, onLightSurface, customFontSize) {
  if (!text) return
  ctx.save()
  var explicit = Number(customFontSize)
  var fontSize = (isFinite(explicit) && explicit >= 10)
    ? Math.min(48, Math.round(explicit))
    : Math.max(12, Math.min(20, Math.round(Math.min(rw, rh) * 0.16)))
  var lineH = fontSize * 1.28
  ctx.font = fontSize + "px sans-serif"
  ctx.fillStyle = fillMode === "solid" ? "#181B22" : (onLightSurface ? "#181B22" : "#F8FAFC")
  ctx.textBaseline = "top"
  ctx.textAlign = "center"
  var boxW = Math.max(24, rw * 0.74)
  var boxH = Math.max(lineH, rh * 0.74)
  var lines = wrapTextLines(ctx, text, boxW)
  var maxLines = Math.max(1, Math.floor(boxH / lineH))
  var shown = Math.min(lines.length, maxLines)
  var startY = ry + (rh - shown * lineH) * 0.5
  var cx = rx + rw * 0.5
  for (var i = 0; i < shown; i++) {
    ctx.fillText(lines[i], cx, startY + i * lineH)
  }
  ctx.restore()
}

function drawShape(ctx, shapeItem, onLightSurface) {
  if (!ctx || !shapeItem) return
  var shapeName = normalizeShape(shapeItem.shape)
  var hex = resolveColorHex(shapeItem.colorId, onLightSurface, false)
  var fillMode = normalizeFillMode(shapeItem.fillMode)
  var w = Math.max(1.5, Number(shapeItem.width) || 4)
  var x1 = shapeItem.x1
  var y1 = shapeItem.y1
  var x2 = shapeItem.x2
  var y2 = shapeItem.y2
  var rx = Math.min(x1, x2)
  var ry = Math.min(y1, y2)
  var rw = Math.max(1, Math.abs(x2 - x1))
  var rh = Math.max(1, Math.abs(y2 - y1))
  var headLen = Math.max(12, w * 3.4)

  ctx.save()
  ctx.strokeStyle = hex
  ctx.fillStyle = hex
  ctx.lineWidth = w
  ctx.lineCap = "round"
  ctx.lineJoin = "round"

  if (shapeName === "frame") {
    roundedRectPath(ctx, rx, ry, rw, rh, 10)
    ctx.fillStyle = onLightSurface ? "rgba(255, 255, 255, 0.72)" : "rgba(24, 28, 36, 0.55)"
    ctx.fill()
    ctx.lineWidth = Math.max(1.5, Math.min(3, w * 0.5))
    ctx.strokeStyle = hex
    ctx.globalAlpha = 0.62
    ctx.stroke()
    ctx.globalAlpha = 1.0
    drawFrameLabel(ctx, rx, ry, shapeItem.text, hex, onLightSurface)
    ctx.restore()
    return
  }

  if (isConnectorShape(shapeName)) {
    if (shapeName === "dashedArrow" && typeof ctx.setLineDash === "function") {
      ctx.setLineDash([w * 3.2, w * 2.2])
    }
    if (shapeName === "elbowArrow") {
      var epts = elbowPoints(x1, y1, x2, y2)
      ctx.beginPath()
      ctx.moveTo(epts[0].x, epts[0].y)
      for (var ei = 1; ei < epts.length; ei++) ctx.lineTo(epts[ei].x, epts[ei].y)
      ctx.stroke()
      if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
      drawArrowHead(ctx, epts[3].x, epts[3].y, epts[2].x, epts[2].y, headLen)
    } else if (shapeName === "curvedArrow") {
      var cp = curvedControlPoint(x1, y1, x2, y2)
      ctx.beginPath()
      ctx.moveTo(x1, y1)
      ctx.quadraticCurveTo(cp.x, cp.y, x2, y2)
      ctx.stroke()
      if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
      drawArrowHead(ctx, x2, y2, cp.x, cp.y, headLen)
    } else {
      ctx.beginPath()
      ctx.moveTo(x1, y1)
      ctx.lineTo(x2, y2)
      ctx.stroke()
      if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
      if (shapeName === "arrow" || shapeName === "doubleArrow" || shapeName === "dashedArrow") {
        drawArrowHead(ctx, x2, y2, x1, y1, headLen)
      }
      if (shapeName === "doubleArrow") {
        drawArrowHead(ctx, x1, y1, x2, y2, headLen)
      }
    }
    ctx.restore()
    return
  }

  // Multi-part structured shapes
  if (shapeName === "actor") {
    var acx = rx + rw * 0.5
    var headR = Math.max(6, Math.min(rw * 0.22, rh * 0.14))
    var headCy = ry + headR + 2
    var neckY = headCy + headR
    var bodyBottom = ry + rh * 0.64
    var legBottom = ry + rh * (shapeItem.text ? 0.84 : 0.98)
    var armY = neckY + (bodyBottom - neckY) * 0.34
    var armSpan = rw * 0.36
    ctx.beginPath()
    ctx.arc(acx, headCy, headR, 0, Math.PI * 2)
    if (fillMode === "tint") {
      ctx.save()
      ctx.globalAlpha = 0.18
      ctx.fillStyle = hex
      ctx.fill()
      ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId)
      ctx.fill()
    }
    ctx.stroke()
    ctx.beginPath()
    ctx.moveTo(acx, neckY)
    ctx.lineTo(acx, bodyBottom)
    ctx.moveTo(acx - armSpan, armY)
    ctx.lineTo(acx + armSpan, armY)
    ctx.moveTo(acx, bodyBottom)
    ctx.lineTo(acx - armSpan * 0.85, legBottom)
    ctx.moveTo(acx, bodyBottom)
    ctx.lineTo(acx + armSpan * 0.85, legBottom)
    ctx.stroke()
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx, ry + rh * 0.82, rw, rh * 0.20, "outline", onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  if (shapeName === "server") {
    roundedRectPath(ctx, rx, ry, rw, rh, 8)
    if (fillMode === "tint") {
      ctx.save()
      ctx.globalAlpha = 0.14
      ctx.fillStyle = hex
      ctx.fill()
      ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId)
      ctx.fill()
    }
    ctx.stroke()
    var slotH = rh / 3
    ctx.beginPath()
    ctx.moveTo(rx, ry + slotH)
    ctx.lineTo(rx + rw, ry + slotH)
    ctx.moveTo(rx, ry + slotH * 2)
    ctx.lineTo(rx + rw, ry + slotH * 2)
    ctx.stroke()
    var ledR = Math.max(2.2, Math.min(4.2, Math.min(rw, rh) * 0.032))
    ctx.fillStyle = hex
    for (var sr = 0; sr < 3; sr++) {
      var ledY = ry + slotH * (sr + 0.5)
      for (var sc = 0; sc < 3; sc++) {
        ctx.beginPath()
        ctx.arc(rx + rw - ledR * (2.6 + sc * 3.0), ledY, ledR, 0, Math.PI * 2)
        ctx.fill()
      }
    }
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx, ry, rw * 0.72, rh, fillMode, onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  if (shapeName === "window") {
    var hdrH = Math.max(18, Math.min(28, rh * 0.20))
    roundedRectPath(ctx, rx, ry, rw, rh, 8)
    if (fillMode === "tint") {
      ctx.save()
      ctx.globalAlpha = 0.10
      ctx.fillStyle = hex
      ctx.fill()
      ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId)
      ctx.fill()
    }
    ctx.stroke()
    ctx.save()
    ctx.globalAlpha = fillMode === "solid" ? 0.16 : 0.12
    ctx.fillStyle = hex
    ctx.fillRect(rx, ry, rw, hdrH)
    ctx.restore()
    ctx.beginPath()
    ctx.moveTo(rx, ry + hdrH)
    ctx.lineTo(rx + rw, ry + hdrH)
    ctx.stroke()
    var wDotR = Math.max(2.4, Math.min(4, hdrH * 0.18))
    ctx.fillStyle = hex
    for (var wd = 0; wd < 3; wd++) {
      ctx.beginPath()
      ctx.arc(rx + 12 + wd * (wDotR * 3.1), ry + hdrH * 0.5, wDotR, 0, Math.PI * 2)
      ctx.fill()
    }
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx, ry + hdrH, rw, Math.max(16, rh - hdrH), fillMode, onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  if (shapeName === "cube") {
    var cd = Math.min(rw * 0.24, rh * 0.24)
    var fw = Math.max(1, rw - cd)
    var fh = Math.max(1, rh - cd)
    // Top face
    ctx.beginPath()
    ctx.moveTo(rx, ry + cd)
    ctx.lineTo(rx + cd, ry)
    ctx.lineTo(rx + rw, ry)
    ctx.lineTo(rx + fw, ry + cd)
    ctx.closePath()
    if (fillMode === "tint") {
      ctx.save(); ctx.globalAlpha = 0.22; ctx.fillStyle = hex; ctx.fill(); ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId); ctx.fill()
    }
    ctx.stroke()
    // Right face
    ctx.beginPath()
    ctx.moveTo(rx + fw, ry + cd)
    ctx.lineTo(rx + rw, ry)
    ctx.lineTo(rx + rw, ry + fh)
    ctx.lineTo(rx + fw, ry + rh)
    ctx.closePath()
    if (fillMode === "tint") {
      ctx.save(); ctx.globalAlpha = 0.08; ctx.fillStyle = hex; ctx.fill(); ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId); ctx.fill()
    }
    ctx.stroke()
    // Front face
    ctx.beginPath()
    ctx.rect(rx, ry + cd, fw, fh)
    if (fillMode === "tint") {
      ctx.save(); ctx.globalAlpha = 0.14; ctx.fillStyle = hex; ctx.fill(); ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId); ctx.fill()
    }
    ctx.stroke()
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx, ry + cd, fw, fh, fillMode, onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  if (shapeName === "table") {
    roundedRectPath(ctx, rx, ry, rw, rh, 6)
    if (fillMode === "tint") {
      ctx.save(); ctx.globalAlpha = 0.08; ctx.fillStyle = hex; ctx.fill(); ctx.restore()
    } else if (fillMode === "solid") {
      ctx.fillStyle = pastelStickyHex(shapeItem.colorId); ctx.fill()
    }
    var rowH = rh / 3
    var colW = rw / 3
    ctx.save()
    ctx.globalAlpha = fillMode === "solid" ? 0.16 : 0.14
    ctx.fillStyle = hex
    ctx.fillRect(rx, ry, rw, rowH)
    ctx.restore()
    ctx.beginPath()
    ctx.moveTo(rx, ry + rowH)
    ctx.lineTo(rx + rw, ry + rowH)
    ctx.moveTo(rx, ry + rowH * 2)
    ctx.lineTo(rx + rw, ry + rowH * 2)
    ctx.moveTo(rx + colW, ry)
    ctx.lineTo(rx + colW, ry + rh)
    ctx.moveTo(rx + colW * 2, ry)
    ctx.lineTo(rx + colW * 2, ry + rh)
    ctx.stroke()
    roundedRectPath(ctx, rx, ry, rw, rh, 6)
    ctx.stroke()
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx, ry, rw, rowH, fillMode, onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  if (shapeName === "axes") {
    var ox = rx + rw * 0.14
    var oy = ry + rh * 0.86
    var axHead = Math.max(9, Math.min(16, w * 3.0))
    ctx.beginPath()
    ctx.moveTo(ox, ry + rh)
    ctx.lineTo(ox, ry + 2)
    ctx.moveTo(rx, oy)
    ctx.lineTo(rx + rw - 2, oy)
    ctx.stroke()
    var tickLen = Math.max(4, Math.min(8, Math.min(rw, rh) * 0.035))
    ctx.beginPath()
    for (var ti = 1; ti <= 4; ti++) {
      var tx = ox + ((rx + rw - ox - 18) * ti) / 4
      ctx.moveTo(tx, oy - tickLen)
      ctx.lineTo(tx, oy + tickLen)
      var ty = oy - ((oy - ry - 18) * ti) / 4
      ctx.moveTo(ox - tickLen, ty)
      ctx.lineTo(ox + tickLen, ty)
    }
    ctx.stroke()
    drawArrowHead(ctx, ox, ry, ox, ry + 18, axHead)
    drawArrowHead(ctx, rx + rw, oy, rx + rw - 18, oy, axHead)
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx + rw * 0.45, ry, rw * 0.52, rh * 0.28, "outline", onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  if (shapeName === "brace") {
    var midY = ry + rh * 0.5
    var bx = rx + rw
    var curveR = Math.min(rw * 0.55, rh * 0.14)
    ctx.beginPath()
    ctx.moveTo(bx, ry)
    ctx.quadraticCurveTo(bx - curveR * 1.4, ry, bx - curveR * 1.4, ry + curveR * 1.2)
    ctx.lineTo(bx - curveR * 1.4, midY - curveR)
    ctx.quadraticCurveTo(bx - curveR * 1.4, midY, rx, midY)
    ctx.quadraticCurveTo(bx - curveR * 1.4, midY, bx - curveR * 1.4, midY + curveR)
    ctx.lineTo(bx - curveR * 1.4, ry + rh - curveR * 1.2)
    ctx.quadraticCurveTo(bx - curveR * 1.4, ry + rh, bx, ry + rh)
    ctx.stroke()
    if (shapeItem.text) {
      drawShapeText(ctx, shapeItem.text, rx, ry, rw, rh, "outline", onLightSurface, shapeItem.fontSize)
    }
    ctx.restore()
    return
  }

  // Closed shapes with fillMode (outline | tint | solid)
  buildClosedShapePath(ctx, shapeName, rx, ry, rw, rh)
  if (fillMode === "tint") {
    ctx.save()
    ctx.globalAlpha = 0.14
    ctx.fillStyle = hex
    ctx.fill()
    ctx.restore()
  } else if (fillMode === "solid") {
    ctx.fillStyle = pastelStickyHex(shapeItem.colorId)
    ctx.fill()
  }
  ctx.strokeStyle = hex
  ctx.stroke()

  if (shapeName === "cylinder") {
    var capH = Math.max(8, Math.min(26, rh * 0.18))
    ctx.beginPath()
    ctx.moveTo(rx, ry + capH)
    ctx.quadraticCurveTo(rx + rw * 0.5, ry + capH * 2, rx + rw, ry + capH)
    ctx.stroke()
  }

  if (shapeItem.text) {
    var textH = shapeName === "callout" ? rh * 0.78 : rh
    drawShapeText(ctx, shapeItem.text, rx, ry, rw, textH, fillMode, onLightSurface, shapeItem.fontSize)
  }

  ctx.restore()
}

function drawSticky(ctx, sticky) {
  if (!ctx || !sticky) return
  var bg = pastelStickyHex(sticky.colorId)
  var x = sticky.x
  var y = sticky.y
  var w = sticky.w
  var h = sticky.h

  ctx.save()
  // Soft drop shadow
  roundedRectPath(ctx, x, y + 4, w, h, 8)
  ctx.fillStyle = "rgba(0, 0, 0, 0.16)"
  ctx.fill()

  // Pastel note body
  roundedRectPath(ctx, x, y, w, h, 8)
  ctx.fillStyle = bg
  ctx.fill()
  ctx.lineWidth = 1
  ctx.strokeStyle = "rgba(24, 27, 34, 0.14)"
  ctx.stroke()

  if (sticky.text) {
    var sfs = (isFinite(Number(sticky.fontSize)) && Number(sticky.fontSize) >= 10)
      ? Math.min(48, Math.round(Number(sticky.fontSize)))
      : 15
    ctx.font = sfs + "px sans-serif"
    ctx.fillStyle = "#181B22"
    ctx.textBaseline = "top"
    var pad = 14
    var lines = wrapTextLines(ctx, sticky.text, Math.max(24, w - pad * 2))
    var lineH = Math.round(sfs * 1.38)
    var maxLines = Math.max(1, Math.floor((h - pad * 2) / lineH))
    for (var i = 0; i < Math.min(lines.length, maxLines); i++) {
      ctx.fillText(lines[i], x + pad, y + pad + i * lineH)
    }
  }
  ctx.restore()
}

function drawTextItem(ctx, item, onLightSurface) {
  if (!ctx || !item || !item.text) return
  var hex = resolveColorHex(item.colorId, onLightSurface, false)
  var fontSize = Math.max(10, Number(item.fontSize) || TEXT_DEFAULT_SIZE)
  ctx.save()
  ctx.font = fontSize + "px sans-serif"
  ctx.fillStyle = hex
  ctx.textBaseline = "top"
  var lines = String(item.text).split("\n")
  var lineH = fontSize * 1.32
  for (var i = 0; i < lines.length; i++) {
    ctx.fillText(lines[i], item.x, item.y + i * lineH)
  }
  ctx.restore()
}

function drawItem(ctx, item, onLightSurface) {
  if (!item) return
  var kind = item.kind || "stroke"
  if (kind === "image") return
  if (kind === "shape") drawShape(ctx, item, onLightSurface)
  else if (kind === "sticky") drawSticky(ctx, item)
  else if (kind === "text") drawTextItem(ctx, item, onLightSurface)
  else drawStroke(ctx, item, onLightSurface)
}

function drawHoverBox(ctx, item, zoom) {
  if (!ctx || !item) return
  var z = clampBoardZoom(zoom)
  ctx.save()
  ctx.strokeStyle = "rgba(59, 130, 246, 0.55)"
  ctx.lineWidth = 1.25 / z
  if (item.kind === "shape" && isConnectorShape(item.shape)) {
    if (typeof ctx.setLineDash === "function") ctx.setLineDash([4 / z, 4 / z])
    ctx.beginPath()
    ctx.moveTo(item.x1, item.y1)
    ctx.lineTo(item.x2, item.y2)
    ctx.stroke()
    if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
    ctx.restore()
    return
  }
  var b = itemBounds(item)
  var pad = 3 / z
  ctx.beginPath()
  ctx.rect(b.minX - pad, b.minY - pad, (b.maxX - b.minX) + pad * 2, (b.maxY - b.minY) + pad * 2)
  ctx.stroke()
  ctx.restore()
}

function drawSelectionBox(ctx, item, zoom) {
  if (!ctx || !item) return
  var z = clampBoardZoom(zoom)
  var handleR = 4.5 / z

  ctx.save()
  ctx.strokeStyle = "#3B82F6"
  ctx.lineWidth = 1.75 / z

  if (item.kind === "shape" && isConnectorShape(item.shape)) {
    if (typeof ctx.setLineDash === "function") ctx.setLineDash([4 / z, 4 / z])
    ctx.beginPath()
    ctx.moveTo(item.x1, item.y1)
    ctx.lineTo(item.x2, item.y2)
    ctx.stroke()
    if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
    var ends = [[item.x1, item.y1], [item.x2, item.y2]]
    for (var ei = 0; ei < ends.length; ei++) {
      ctx.beginPath()
      ctx.arc(ends[ei][0], ends[ei][1], handleR * 1.25, 0, Math.PI * 2)
      ctx.fillStyle = ei === 1 ? "#3B82F6" : "#FFFFFF"
      ctx.fill()
      ctx.stroke()
    }
    ctx.restore()
    return
  }

  var b = itemBounds(item)
  var pad = 4 / z
  var x = b.minX - pad
  var y = b.minY - pad
  var w = (b.maxX - b.minX) + pad * 2
  var h = (b.maxY - b.minY) + pad * 2

  ctx.beginPath()
  ctx.rect(x, y, w, h)
  ctx.stroke()

  var canResize = (item.kind === "sticky" || item.kind === "shape" || item.kind === "image")
  var corners = [[x, y], [x + w, y], [x, y + h], [x + w, y + h]]
  for (var i = 0; i < corners.length; i++) {
    ctx.beginPath()
    ctx.arc(corners[i][0], corners[i][1], canResize ? handleR * 1.15 : handleR * 0.85, 0, Math.PI * 2)
    ctx.fillStyle = "#FFFFFF"
    ctx.fill()
    ctx.stroke()
  }
  ctx.restore()
}

function drawMultiSelectionBox(ctx, bounds, zoom) {
  if (!ctx || !bounds) return
  var z = clampBoardZoom(zoom)
  var pad = 6 / z
  ctx.save()
  ctx.strokeStyle = "#3B82F6"
  ctx.lineWidth = 1.5 / z
  if (typeof ctx.setLineDash === "function") ctx.setLineDash([6 / z, 4 / z])
  ctx.beginPath()
  ctx.rect(bounds.minX - pad, bounds.minY - pad, (bounds.maxX - bounds.minX) + pad * 2, (bounds.maxY - bounds.minY) + pad * 2)
  ctx.stroke()
  if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
  ctx.restore()
}

function drawMarqueeBox(ctx, x1, y1, x2, y2, zoom) {
  if (!ctx) return
  var z = clampBoardZoom(zoom)
  var rx = Math.min(x1, x2)
  var ry = Math.min(y1, y2)
  var rw = Math.abs(x2 - x1)
  var rh = Math.abs(y2 - y1)
  ctx.save()
  ctx.fillStyle = "rgba(59, 130, 246, 0.12)"
  ctx.strokeStyle = "rgba(59, 130, 246, 0.85)"
  ctx.lineWidth = 1.25 / z
  ctx.beginPath()
  ctx.rect(rx, ry, rw, rh)
  ctx.fill()
  ctx.stroke()
  ctx.restore()
}

function drawSnapGuides(ctx, guides, zoom) {
  if (!ctx || !Array.isArray(guides) || guides.length === 0) return
  var z = clampBoardZoom(zoom)
  ctx.save()
  ctx.strokeStyle = "#EC4899"
  ctx.lineWidth = 1.15 / z
  if (typeof ctx.setLineDash === "function") ctx.setLineDash([4 / z, 3 / z])
  for (var i = 0; i < guides.length; i++) {
    var g = guides[i]
    if (!g) continue
    ctx.beginPath()
    if (g.axis === "x") {
      ctx.moveTo(g.pos, g.from)
      ctx.lineTo(g.pos, g.to)
    } else {
      ctx.moveTo(g.from, g.pos)
      ctx.lineTo(g.to, g.pos)
    }
    ctx.stroke()
  }
  if (typeof ctx.setLineDash === "function") ctx.setLineDash([])
  ctx.restore()
}

function drawAnchorDot(ctx, anchor, zoom) {
  if (!ctx || !anchor) return
  var z = clampBoardZoom(zoom)
  ctx.save()
  ctx.fillStyle = "rgba(59, 130, 246, 0.25)"
  ctx.beginPath()
  ctx.arc(anchor.x, anchor.y, 10 / z, 0, Math.PI * 2)
  ctx.fill()
  ctx.fillStyle = "#FFFFFF"
  ctx.strokeStyle = "#3B82F6"
  ctx.lineWidth = 2 / z
  ctx.beginPath()
  ctx.arc(anchor.x, anchor.y, 5 / z, 0, Math.PI * 2)
  ctx.fill()
  ctx.stroke()
  ctx.restore()
}

function serializeBoardIndex(indexState) {
  var src = indexState || {}
  var list = Array.isArray(src.boards) ? src.boards : []
  var cleaned = []
  var seen = newIdSet()
  for (var i = 0; i < list.length; i++) {
    var b = list[i]
    if (!b || typeof b !== "object") continue
    var rawId = String(b.id || "")
    if (!isValidBoardId(rawId) || seen[rawId]) continue
    var bid = rawId
    seen[bid] = true
    var rawUpdated = Number(b.updatedAt)
    var rawCount = Number(b.itemCount)
    cleaned.push({
      id: bid,
      name: sanitizeBoardName(b.name, "Board " + (cleaned.length + 1)),
      updatedAt: (isFinite(rawUpdated) && rawUpdated > 0) ? Math.floor(rawUpdated) : 0,
      itemCount: (isFinite(rawCount) && rawCount > 0) ? Math.floor(rawCount) : 0
    })
  }
  if (cleaned.length === 0) {
    cleaned.push({ id: "default", name: "Board 1", updatedAt: 0, itemCount: 0 })
  }
  var activeId = sanitizeBoardId(src.activeBoardId)
  if (!activeId || !seen[activeId]) activeId = cleaned[0].id
  return JSON.stringify({
    version: 1,
    activeBoardId: activeId,
    boards: cleaned
  })
}

function parseBoardIndex(raw) {
  var fallback = {
    ok: false,
    activeBoardId: "default",
    boards: [{ id: "default", name: "Board 1", updatedAt: 0, itemCount: 0 }]
  }
  var text = String(raw || "").trim()
  if (!text) return fallback
  try {
    var parsed = JSON.parse(text)
    if (!parsed || typeof parsed !== "object" || parsed.version !== 1 || !Array.isArray(parsed.boards) || parsed.boards.length === 0) return fallback
    var validCount = 0
    for (var bi = 0; bi < parsed.boards.length; bi++) {
      var entry = parsed.boards[bi]
      if (entry && typeof entry === "object" && isValidBoardId(entry.id)) {
        validCount++
      }
    }
    if (validCount === 0) return fallback
    var cleaned = JSON.parse(serializeBoardIndex(parsed))
    return {
      ok: true,
      activeBoardId: cleaned.activeBoardId,
      boards: cleaned.boards
    }
  } catch (e) {
    return fallback
  }
}

function xmlEscape(str) {
  return String(str === undefined || str === null ? "" : str)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;")
}

function encodeFileUrl(path) {
  var p = String(path || "")
  if (!p) return ""
  return "file://" + p.split("/").map(function(seg) {
    return encodeURIComponent(seg).replace(/'/g, "%27")
  }).join("/")
}

function svgRoundedRectPath(rx, ry, rw, rh, r) {
  var rad = Math.max(0, Math.min(r, rw * 0.5, rh * 0.5))
  return "M " + round1(rx + rad) + " " + round1(ry)
    + " H " + round1(rx + rw - rad)
    + " Q " + round1(rx + rw) + " " + round1(ry) + " " + round1(rx + rw) + " " + round1(ry + rad)
    + " V " + round1(ry + rh - rad)
    + " Q " + round1(rx + rw) + " " + round1(ry + rh) + " " + round1(rx + rw - rad) + " " + round1(ry + rh)
    + " H " + round1(rx + rad)
    + " Q " + round1(rx) + " " + round1(ry + rh) + " " + round1(rx) + " " + round1(ry + rh - rad)
    + " V " + round1(ry + rad)
    + " Q " + round1(rx) + " " + round1(ry) + " " + round1(rx + rad) + " " + round1(ry) + " Z"
}

function svgArrowHeadPolygon(tipX, tipY, fromX, fromY, headLen, fillHex) {
  var dx = tipX - fromX
  var dy = tipY - fromY
  var len = Math.sqrt(dx * dx + dy * dy)
  if (len < 2) return ""
  var ang = Math.atan2(dy, dx)
  var lx = round1(tipX - headLen * Math.cos(ang - Math.PI / 6))
  var ly = round1(tipY - headLen * Math.sin(ang - Math.PI / 6))
  var rx = round1(tipX - headLen * Math.cos(ang + Math.PI / 6))
  var ry = round1(tipY - headLen * Math.sin(ang + Math.PI / 6))
  return '<polygon points="' + round1(tipX) + ',' + round1(tipY) + ' ' + lx + ',' + ly + ' ' + rx + ',' + ry + '" fill="' + fillHex + '"/>'
}

function svgStrokePathData(points) {
  if (!Array.isArray(points) || points.length === 0) return ""
  if (points.length === 2) {
    return "M " + round1(points[0].x) + " " + round1(points[0].y) + " L " + round1(points[1].x) + " " + round1(points[1].y)
  }
  var d = "M " + round1(points[0].x) + " " + round1(points[0].y)
  for (var i = 1; i < points.length - 1; i++) {
    var midX = round1((points[i].x + points[i + 1].x) * 0.5)
    var midY = round1((points[i].y + points[i + 1].y) * 0.5)
    d += " Q " + round1(points[i].x) + " " + round1(points[i].y) + " " + midX + " " + midY
  }
  var last = points[points.length - 1]
  d += " L " + round1(last.x) + " " + round1(last.y)
  return d
}

function svgWrappedLines(text, maxChars) {
  var raw = String(text || "")
  if (!raw) return []
  var cap = Math.max(8, Math.floor(maxChars || 24))
  var paras = raw.split("\n")
  var out = []
  for (var p = 0; p < paras.length; p++) {
    var para = paras[p]
    if (!para) { out.push(""); continue }
    var words = para.split(" ")
    var line = ""
    for (var i = 0; i < words.length; i++) {
      var cand = line ? (line + " " + words[i]) : words[i]
      if (cand.length <= cap || !line) line = cand
      else { out.push(line); line = words[i] }
    }
    if (line) out.push(line)
  }
  return out
}

function svgClosedShapeElement(shapeName, rx, ry, rw, rh, attrs) {
  if (shapeName === "rect") {
    return '<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="4" ' + attrs + '/>'
  }
  if (shapeName === "roundRect") {
    var rr = round1(Math.min(22, Math.min(rw, rh) * 0.28))
    return '<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="' + rr + '" ' + attrs + '/>'
  }
  if (shapeName === "pill") {
    var pr = round1(Math.min(rw, rh) * 0.5)
    return '<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="' + pr + '" ' + attrs + '/>'
  }
  if (shapeName === "trapezoid") {
    var tInset = rw * 0.18
    return '<polygon points="' + round1(rx + tInset) + ',' + round1(ry) + ' ' + round1(rx + rw - tInset) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry + rh) + ' ' + round1(rx) + ',' + round1(ry + rh) + '" ' + attrs + '/>'
  }
  if (shapeName === "blockArrow") {
    var headX = rx + rw * 0.64
    var shTop = ry + rh * 0.26
    var shBot = ry + rh * 0.74
    var baPts = [
      round1(rx) + "," + round1(shTop),
      round1(headX) + "," + round1(shTop),
      round1(headX) + "," + round1(ry),
      round1(rx + rw) + "," + round1(ry + rh * 0.5),
      round1(headX) + "," + round1(ry + rh),
      round1(headX) + "," + round1(shBot),
      round1(rx) + "," + round1(shBot)
    ].join(" ")
    return '<polygon points="' + baPts + '" ' + attrs + '/>'
  }
  if (shapeName === "chevron") {
    var notch = Math.min(rw * 0.24, rh * 0.45)
    var chPts = [
      round1(rx) + "," + round1(ry),
      round1(rx + rw - notch) + "," + round1(ry),
      round1(rx + rw) + "," + round1(ry + rh * 0.5),
      round1(rx + rw - notch) + "," + round1(ry + rh),
      round1(rx) + "," + round1(ry + rh),
      round1(rx + notch) + "," + round1(ry + rh * 0.5)
    ].join(" ")
    return '<polygon points="' + chPts + '" ' + attrs + '/>'
  }
  if (shapeName === "document") {
    var waveY = ry + rh * 0.86
    var amp = rh * 0.14
    var docD = "M " + round1(rx) + " " + round1(ry)
      + " L " + round1(rx + rw) + " " + round1(ry)
      + " L " + round1(rx + rw) + " " + round1(waveY)
      + " C " + round1(rx + rw * 0.75) + " " + round1(waveY - amp) + " " + round1(rx + rw * 0.25) + " " + round1(waveY + amp) + " " + round1(rx) + " " + round1(waveY) + " Z"
    return '<path d="' + docD + '" ' + attrs + '/>'
  }
  if (shapeName === "ellipse") {
    return '<ellipse cx="' + round1(rx + rw * 0.5) + '" cy="' + round1(ry + rh * 0.5) + '" rx="' + round1(Math.max(1, rw * 0.5)) + '" ry="' + round1(Math.max(1, rh * 0.5)) + '" ' + attrs + '/>'
  }
  if (shapeName === "diamond") {
    return '<polygon points="' + round1(rx + rw * 0.5) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry + rh * 0.5) + ' ' + round1(rx + rw * 0.5) + ',' + round1(ry + rh) + ' ' + round1(rx) + ',' + round1(ry + rh * 0.5) + '" ' + attrs + '/>'
  }
  if (shapeName === "triangle") {
    return '<polygon points="' + round1(rx + rw * 0.5) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry + rh) + ' ' + round1(rx) + ',' + round1(ry + rh) + '" ' + attrs + '/>'
  }
  if (shapeName === "parallelogram") {
    var skew = rw * 0.18
    return '<polygon points="' + round1(rx + skew) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry) + ' ' + round1(rx + rw - skew) + ',' + round1(ry + rh) + ' ' + round1(rx) + ',' + round1(ry + rh) + '" ' + attrs + '/>'
  }
  if (shapeName === "hexagon") {
    var inset = rw * 0.22
    return '<polygon points="' + round1(rx + inset) + ',' + round1(ry) + ' ' + round1(rx + rw - inset) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry + rh * 0.5) + ' ' + round1(rx + rw - inset) + ',' + round1(ry + rh) + ' ' + round1(rx + inset) + ',' + round1(ry + rh) + ' ' + round1(rx) + ',' + round1(ry + rh * 0.5) + '" ' + attrs + '/>'
  }
  if (shapeName === "star") {
    var sp = traceStarPoints(rx, ry, rw, rh)
    var ptsStr = sp.map(function(p) { return round1(p.x) + "," + round1(p.y) }).join(" ")
    return '<polygon points="' + ptsStr + '" ' + attrs + '/>'
  }
  if (shapeName === "cloud") {
    var cd = "M " + round1(rx + rw * 0.22) + " " + round1(ry + rh * 0.84)
      + " C " + round1(rx - rw * 0.02) + " " + round1(ry + rh * 0.84) + " " + round1(rx - rw * 0.02) + " " + round1(ry + rh * 0.44) + " " + round1(rx + rw * 0.18) + " " + round1(ry + rh * 0.42)
      + " C " + round1(rx + rw * 0.20) + " " + round1(ry + rh * 0.12) + " " + round1(rx + rw * 0.46) + " " + round1(ry + rh * 0.06) + " " + round1(rx + rw * 0.56) + " " + round1(ry + rh * 0.22)
      + " C " + round1(rx + rw * 0.72) + " " + round1(ry + rh * 0.06) + " " + round1(rx + rw * 0.90) + " " + round1(ry + rh * 0.22) + " " + round1(rx + rw * 0.86) + " " + round1(ry + rh * 0.42)
      + " C " + round1(rx + rw * 1.03) + " " + round1(ry + rh * 0.48) + " " + round1(rx + rw * 1.02) + " " + round1(ry + rh * 0.84) + " " + round1(rx + rw * 0.78) + " " + round1(ry + rh * 0.84) + " Z"
    return '<path d="' + cd + '" ' + attrs + '/>'
  }
  if (shapeName === "cylinder") {
    var capH = Math.max(8, Math.min(26, rh * 0.18))
    var cyl = "M " + round1(rx) + " " + round1(ry + capH)
      + " Q " + round1(rx) + " " + round1(ry) + " " + round1(rx + rw * 0.5) + " " + round1(ry)
      + " Q " + round1(rx + rw) + " " + round1(ry) + " " + round1(rx + rw) + " " + round1(ry + capH)
      + " L " + round1(rx + rw) + " " + round1(ry + rh - capH)
      + " Q " + round1(rx + rw) + " " + round1(ry + rh) + " " + round1(rx + rw * 0.5) + " " + round1(ry + rh)
      + " Q " + round1(rx) + " " + round1(ry + rh) + " " + round1(rx) + " " + round1(ry + rh - capH) + " Z"
    var capLine = "M " + round1(rx) + " " + round1(ry + capH)
      + " Q " + round1(rx + rw * 0.5) + " " + round1(ry + capH * 2) + " " + round1(rx + rw) + " " + round1(ry + capH)
    return '<path d="' + cyl + '" ' + attrs + '/><path d="' + capLine + '" fill="none" ' + attrs.replace(/fill="[^"]*"/g, "").replace(/fill-opacity="[^"]*"/g, "").replace(/\s{2,}/g, " ").trim() + '/>'
  }
  if (shapeName === "callout") {
    var bodyH = rh * 0.78
    var cr = Math.min(16, rw * 0.25, bodyH * 0.25)
    var cal = "M " + round1(rx + cr) + " " + round1(ry)
      + " L " + round1(rx + rw - cr) + " " + round1(ry)
      + " Q " + round1(rx + rw) + " " + round1(ry) + " " + round1(rx + rw) + " " + round1(ry + cr)
      + " L " + round1(rx + rw) + " " + round1(ry + bodyH - cr)
      + " Q " + round1(rx + rw) + " " + round1(ry + bodyH) + " " + round1(rx + rw - cr) + " " + round1(ry + bodyH)
      + " L " + round1(rx + rw * 0.36) + " " + round1(ry + bodyH)
      + " L " + round1(rx + rw * 0.18) + " " + round1(ry + rh)
      + " L " + round1(rx + rw * 0.20) + " " + round1(ry + bodyH)
      + " L " + round1(rx + cr) + " " + round1(ry + bodyH)
      + " Q " + round1(rx) + " " + round1(ry + bodyH) + " " + round1(rx) + " " + round1(ry + bodyH - cr)
      + " L " + round1(rx) + " " + round1(ry + cr)
      + " Q " + round1(rx) + " " + round1(ry) + " " + round1(rx + cr) + " " + round1(ry) + " Z"
    return '<path d="' + cal + '" ' + attrs + '/>'
  }
  return '<path d="' + svgRoundedRectPath(rx, ry, rw, rh, 6) + '" ' + attrs + '/>'
}

function svgMultilineText(text, cx, cy, maxW, maxH, baseFs, customFs, color) {
  if (!text) return []
  var explicitFs = Number(customFs)
  var fs = (isFinite(explicitFs) && explicitFs >= 10)
    ? Math.min(48, Math.round(explicitFs))
    : Math.max(10, Math.min(48, Math.round(baseFs)))
  var lh = fs * 1.28
  var lines = svgWrappedLines(text, Math.max(1, Math.floor(maxW / (fs * 0.56))))
  var maxL = Math.max(1, Math.floor(maxH / lh))
  var shown = Math.min(lines.length, maxL)
  var startY = cy - (shown * lh) * 0.5 + fs * 0.85
  var out = []
  for (var li = 0; li < shown; li++) {
    out.push('<text x="' + round1(cx) + '" y="' + round1(startY + li * lh) + '" text-anchor="middle" font-family="sans-serif" font-size="' + fs + '" fill="' + color + '">' + xmlEscape(lines[li]) + '</text>')
  }
  return out
}

function svgShapeMarkup(shapeItem, onLightSurface) {
  var shapeName = normalizeShape(shapeItem.shape)
  var hex = resolveColorHex(shapeItem.colorId, onLightSurface, false)
  var fillMode = normalizeFillMode(shapeItem.fillMode)
  var w = Math.max(1.5, Number(shapeItem.width) || 4)
  var x1 = shapeItem.x1, y1 = shapeItem.y1, x2 = shapeItem.x2, y2 = shapeItem.y2
  var rx = Math.min(x1, x2), ry = Math.min(y1, y2)
  var rw = Math.max(1, Math.abs(x2 - x1)), rh = Math.max(1, Math.abs(y2 - y1))
  var headLen = Math.max(12, w * 3.4)
  var parts = []

  if (shapeName === "frame") {
    var frameBg = onLightSurface ? "#FFFFFF" : "#181C24"
    var frameOp = onLightSurface ? "0.72" : "0.55"
    var label = String(shapeItem.text || "Frame")
    var tabW = Math.max(54, label.length * 8.2 + 18)
    var tabH = FRAME_TITLE_H - 4
    var tabY = ry - tabH - 4
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="10" fill="' + frameBg + '" fill-opacity="' + frameOp + '" stroke="' + hex + '" stroke-opacity="0.62" stroke-width="' + round1(Math.max(1.5, Math.min(3, w * 0.5))) + '"/>')
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(tabY) + '" width="' + round1(tabW) + '" height="' + round1(tabH) + '" rx="6" fill="' + hex + '"/>')
    parts.push('<text x="' + round1(rx + 9) + '" y="' + round1(tabY + tabH * 0.5 + 4.5) + '" font-family="sans-serif" font-size="13" font-weight="bold" fill="' + (isColorLight(hex) ? "#111318" : "#FFFFFF") + '">' + xmlEscape(label) + '</text>')
    return parts.join("\n")
  }

  if (isConnectorShape(shapeName)) {
    var dash = shapeName === "dashedArrow" ? ' stroke-dasharray="' + round1(w * 3.2) + ' ' + round1(w * 2.2) + '"' : ''
    if (shapeName === "elbowArrow") {
      var ep = elbowPoints(x1, y1, x2, y2)
      parts.push('<polyline points="' + ep.map(function(p) { return round1(p.x) + "," + round1(p.y) }).join(" ") + '" fill="none" stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linecap="round" stroke-linejoin="round"/>')
      parts.push(svgArrowHeadPolygon(ep[3].x, ep[3].y, ep[2].x, ep[2].y, headLen, hex))
    } else if (shapeName === "curvedArrow") {
      var cp = curvedControlPoint(x1, y1, x2, y2)
      parts.push('<path d="M ' + round1(x1) + ' ' + round1(y1) + ' Q ' + round1(cp.x) + ' ' + round1(cp.y) + ' ' + round1(x2) + ' ' + round1(y2) + '" fill="none" stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linecap="round" stroke-linejoin="round"/>')
      parts.push(svgArrowHeadPolygon(x2, y2, cp.x, cp.y, headLen, hex))
    } else {
      parts.push('<line x1="' + round1(x1) + '" y1="' + round1(y1) + '" x2="' + round1(x2) + '" y2="' + round1(y2) + '" stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linecap="round"' + dash + '/>')
      if (shapeName === "arrow" || shapeName === "doubleArrow" || shapeName === "dashedArrow") {
        parts.push(svgArrowHeadPolygon(x2, y2, x1, y1, headLen, hex))
      }
      if (shapeName === "doubleArrow") {
        parts.push(svgArrowHeadPolygon(x1, y1, x2, y2, headLen, hex))
      }
    }
    return parts.join("\n")
  }

  var fillAttr = fillMode === "outline"
    ? 'fill="none"'
    : (fillMode === "solid"
      ? 'fill="' + pastelStickyHex(shapeItem.colorId) + '"'
      : 'fill="' + hex + '" fill-opacity="0.14"')
  var attrs = fillAttr + ' stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linecap="round" stroke-linejoin="round"'
  var strokeOnly = 'fill="none" stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linecap="round" stroke-linejoin="round"'
  var tColor = fillMode === "solid" ? "#181B22" : (onLightSurface ? "#181B22" : "#F8FAFC")
  var plainTextColor = onLightSurface ? "#181B22" : "#F8FAFC"

  if (shapeName === "actor") {
    var acx = rx + rw * 0.5
    var headR = Math.min(rw * 0.22, rh * 0.14)
    var headCy = ry + headR + 2
    var neckY = headCy + headR
    var bodyBottom = ry + rh * 0.64
    var legBottom = ry + rh * (shapeItem.text ? 0.84 : 0.98)
    var armY = neckY + (bodyBottom - neckY) * 0.34
    var armSpan = rw * 0.36
    parts.push('<circle cx="' + round1(acx) + '" cy="' + round1(headCy) + '" r="' + round1(headR) + '" ' + attrs + '/>')
    parts.push('<path d="M ' + round1(acx) + ' ' + round1(neckY) + ' L ' + round1(acx) + ' ' + round1(bodyBottom) + ' M ' + round1(acx - armSpan) + ' ' + round1(armY) + ' L ' + round1(acx + armSpan) + ' ' + round1(armY) + ' M ' + round1(acx) + ' ' + round1(bodyBottom) + ' L ' + round1(acx - armSpan * 0.85) + ' ' + round1(legBottom) + ' M ' + round1(acx) + ' ' + round1(bodyBottom) + ' L ' + round1(acx + armSpan * 0.85) + ' ' + round1(legBottom) + '" ' + strokeOnly + '/>')
    parts = parts.concat(svgMultilineText(shapeItem.text, acx, ry + rh * 0.92, rw * 0.95, rh * 0.22, 13, shapeItem.fontSize, plainTextColor))
    return parts.join("\n")
  }
  if (shapeName === "server") {
    var slotH = rh / 3
    var ledR = Math.max(1.5, Math.min(4.2, Math.min(rw, rh) * 0.032))
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="8" ' + attrs + '/>')
    parts.push('<line x1="' + round1(rx) + '" y1="' + round1(ry + slotH) + '" x2="' + round1(rx + rw) + '" y2="' + round1(ry + slotH) + '" ' + strokeOnly + '/>')
    parts.push('<line x1="' + round1(rx) + '" y1="' + round1(ry + slotH * 2) + '" x2="' + round1(rx + rw) + '" y2="' + round1(ry + slotH * 2) + '" ' + strokeOnly + '/>')
    for (var sr = 0; sr < 3; sr++) {
      var ledY = ry + slotH * (sr + 0.5)
      for (var sc = 0; sc < 3; sc++) {
        parts.push('<circle cx="' + round1(rx + rw - ledR * (2.6 + sc * 3.0)) + '" cy="' + round1(ledY) + '" r="' + round1(ledR) + '" fill="' + hex + '"/>')
      }
    }
    parts = parts.concat(svgMultilineText(shapeItem.text, rx + rw * 0.36, ry + rh * 0.5, rw * 0.58, rh * 0.74, 14, shapeItem.fontSize, tColor))
    return parts.join("\n")
  }
  if (shapeName === "window") {
    var hdrH = Math.min(28, rh * 0.24)
    var wDotR = Math.max(1.5, Math.min(4, hdrH * 0.18))
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="8" ' + attrs + '/>')
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(hdrH) + '" fill="' + hex + '" fill-opacity="0.13"/>')
    parts.push('<line x1="' + round1(rx) + '" y1="' + round1(ry + hdrH) + '" x2="' + round1(rx + rw) + '" y2="' + round1(ry + hdrH) + '" ' + strokeOnly + '/>')
    for (var wd = 0; wd < 3; wd++) {
      parts.push('<circle cx="' + round1(rx + 12 + wd * (wDotR * 3.1)) + '" cy="' + round1(ry + hdrH * 0.5) + '" r="' + round1(wDotR) + '" fill="' + hex + '"/>')
    }
    parts = parts.concat(svgMultilineText(shapeItem.text, rx + rw * 0.5, ry + hdrH + (rh - hdrH) * 0.5, rw * 0.78, (rh - hdrH) * 0.78, 15, shapeItem.fontSize, tColor))
    return parts.join("\n")
  }
  if (shapeName === "cube") {
    var cd = Math.min(rw * 0.24, rh * 0.24)
    var fw = Math.max(1, rw - cd)
    var fh = Math.max(1, rh - cd)
    var topFill = fillMode === "outline" ? 'fill="none"' : (fillMode === "solid" ? 'fill="' + pastelStickyHex(shapeItem.colorId) + '"' : 'fill="' + hex + '" fill-opacity="0.22"')
    var sideFill = fillMode === "outline" ? 'fill="none"' : (fillMode === "solid" ? 'fill="' + pastelStickyHex(shapeItem.colorId) + '"' : 'fill="' + hex + '" fill-opacity="0.08"')
    parts.push('<polygon points="' + round1(rx) + ',' + round1(ry + cd) + ' ' + round1(rx + cd) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry) + ' ' + round1(rx + fw) + ',' + round1(ry + cd) + '" ' + topFill + ' stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linejoin="round"/>')
    parts.push('<polygon points="' + round1(rx + fw) + ',' + round1(ry + cd) + ' ' + round1(rx + rw) + ',' + round1(ry) + ' ' + round1(rx + rw) + ',' + round1(ry + fh) + ' ' + round1(rx + fw) + ',' + round1(ry + rh) + '" ' + sideFill + ' stroke="' + hex + '" stroke-width="' + round1(w) + '" stroke-linejoin="round"/>')
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry + cd) + '" width="' + round1(fw) + '" height="' + round1(fh) + '" ' + attrs + '/>')
    parts = parts.concat(svgMultilineText(shapeItem.text, rx + fw * 0.5, ry + cd + fh * 0.5, fw * 0.78, fh * 0.74, 14, shapeItem.fontSize, tColor))
    return parts.join("\n")
  }
  if (shapeName === "table") {
    var rowH = rh / 3
    var colW = rw / 3
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rh) + '" rx="6" ' + attrs + '/>')
    parts.push('<rect x="' + round1(rx) + '" y="' + round1(ry) + '" width="' + round1(rw) + '" height="' + round1(rowH) + '" fill="' + hex + '" fill-opacity="0.14"/>')
    parts.push('<path d="M ' + round1(rx) + ' ' + round1(ry + rowH) + ' H ' + round1(rx + rw) + ' M ' + round1(rx) + ' ' + round1(ry + rowH * 2) + ' H ' + round1(rx + rw) + ' M ' + round1(rx + colW) + ' ' + round1(ry) + ' V ' + round1(ry + rh) + ' M ' + round1(rx + colW * 2) + ' ' + round1(ry) + ' V ' + round1(ry + rh) + '" ' + strokeOnly + '/>')
    parts = parts.concat(svgMultilineText(shapeItem.text, rx + rw * 0.5, ry + rowH * 0.5, rw * 0.85, rowH * 0.85, 14, shapeItem.fontSize, tColor))
    return parts.join("\n")
  }
  if (shapeName === "axes") {
    var ox = rx + rw * 0.14
    var oy = ry + rh * 0.86
    var axHead = Math.max(9, Math.min(16, w * 3.0))
    var tickLen = Math.max(4, Math.min(8, Math.min(rw, rh) * 0.035))
    var tickD = ""
    for (var ti = 1; ti <= 4; ti++) {
      var tx = ox + ((rx + rw - ox - 18) * ti) / 4
      tickD += " M " + round1(tx) + " " + round1(oy - tickLen) + " V " + round1(oy + tickLen)
      var ty = oy - ((oy - ry - 18) * ti) / 4
      tickD += " M " + round1(ox - tickLen) + " " + round1(ty) + " H " + round1(ox + tickLen)
    }
    parts.push('<path d="M ' + round1(ox) + ' ' + round1(ry + rh) + ' V ' + round1(ry + 2) + ' M ' + round1(rx) + ' ' + round1(oy) + ' H ' + round1(rx + rw - 2) + tickD + '" ' + strokeOnly + '/>')
    parts.push(svgArrowHeadPolygon(ox, ry, ox, ry + 18, axHead, hex))
    parts.push(svgArrowHeadPolygon(rx + rw, oy, rx + rw - 18, oy, axHead, hex))
    parts = parts.concat(svgMultilineText(shapeItem.text, rx + rw * 0.7, ry + rh * 0.18, rw * 0.5, rh * 0.3, 14, shapeItem.fontSize, plainTextColor))
    return parts.join("\n")
  }
  if (shapeName === "brace") {
    var midY = ry + rh * 0.5
    var bx = rx + rw
    var curveR = Math.min(rw * 0.55, rh * 0.14)
    var bD = "M " + round1(bx) + " " + round1(ry)
      + " Q " + round1(bx - curveR * 1.4) + " " + round1(ry) + " " + round1(bx - curveR * 1.4) + " " + round1(ry + curveR * 1.2)
      + " L " + round1(bx - curveR * 1.4) + " " + round1(midY - curveR)
      + " Q " + round1(bx - curveR * 1.4) + " " + round1(midY) + " " + round1(rx) + " " + round1(midY)
      + " Q " + round1(bx - curveR * 1.4) + " " + round1(midY) + " " + round1(bx - curveR * 1.4) + " " + round1(midY + curveR)
      + " L " + round1(bx - curveR * 1.4) + " " + round1(ry + rh - curveR * 1.2)
      + " Q " + round1(bx - curveR * 1.4) + " " + round1(ry + rh) + " " + round1(bx) + " " + round1(ry + rh)
    parts.push('<path d="' + bD + '" ' + strokeOnly + '/>')
    parts = parts.concat(svgMultilineText(shapeItem.text, rx + rw * 0.5, midY, Math.max(40, rw), rh * 0.6, 14, shapeItem.fontSize, plainTextColor))
    return parts.join("\n")
  }

  parts.push(svgClosedShapeElement(shapeName, rx, ry, rw, rh, attrs))

  var textH = shapeName === "callout" ? rh * 0.78 : rh
  var baseFs = Math.max(12, Math.min(20, Math.round(Math.min(rw, rh) * 0.16)))
  parts = parts.concat(svgMultilineText(shapeItem.text, rx + rw * 0.5, ry + textH * 0.5, rw * 0.74, textH * 0.74, baseFs, shapeItem.fontSize, tColor))
  return parts.join("\n")
}

function exportBoardSvg(state) {
  var src = state || {}
  var theme = normalizeBoardTheme(src.boardTheme)
  var onLight = theme === "light"
  var showGrid = src.boardGrid !== false
  var defaultBg = onLight ? "#F8F9FA" : "#111318"
  var bgHex = isHexColor(src.backgroundHex) ? String(src.backgroundHex).toUpperCase() : defaultBg
  var items = Array.isArray(src.items) ? cloneItems(src.items) : []

  var minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity
  for (var i = 0; i < items.length; i++) {
    var b = itemBounds(items[i])
    if (b.minX < minX) minX = b.minX
    if (b.minY < minY) minY = b.minY
    if (b.maxX > maxX) maxX = b.maxX
    if (b.maxY > maxY) maxY = b.maxY
  }
  var margin = 64
  if (!isFinite(minX) || items.length === 0) {
    minX = 0; minY = 0; maxX = 1200; maxY = 750
  } else {
    minX = Math.floor(minX - margin)
    minY = Math.floor(minY - margin)
    maxX = Math.ceil(maxX + margin)
    maxY = Math.ceil(maxY + margin)
  }
  var vbW = Math.max(320, Math.min(MAX_EXPORT_SVG_DIM, maxX - minX))
  var vbH = Math.max(240, Math.min(MAX_EXPORT_SVG_DIM, maxY - minY))

  var maxBytes = Number(src.maxBytes)
  var hasCap = isFinite(maxBytes) && maxBytes > 0
  var runningBytes = 0
  var lines = []
  function pushLine(line) {
    lines.push(line)
    if (hasCap) {
      runningBytes += line.length + 1
      if (runningBytes > maxBytes) return false
    }
    return true
  }

  if (!pushLine('<?xml version="1.0" encoding="UTF-8"?>')) return ""
  if (!pushLine('<svg xmlns="http://www.w3.org/2000/svg" width="' + vbW + '" height="' + vbH + '" viewBox="' + minX + ' ' + minY + ' ' + vbW + ' ' + vbH + '">')) return ""
  if (showGrid) {
    var dotColor = onLight ? "rgba(24,27,34,0.16)" : "rgba(248,250,252,0.16)"
    if (!pushLine('<defs><pattern id="whiteboard-dots" width="28" height="28" patternUnits="userSpaceOnUse"><circle cx="14" cy="14" r="1.2" fill="' + dotColor + '"/></pattern></defs>')) return ""
  }
  if (!pushLine('<rect x="' + minX + '" y="' + minY + '" width="' + vbW + '" height="' + vbH + '" fill="' + xmlEscape(bgHex) + '"/>')) return ""
  if (showGrid) {
    if (!pushLine('<rect x="' + minX + '" y="' + minY + '" width="' + vbW + '" height="' + vbH + '" fill="url(#whiteboard-dots)"/>')) return ""
  }

  // Z-order matches WhiteboardOverlay: frames -> images -> highlighters -> shapes/stickies -> pen/text
  for (var f = 0; f < items.length; f++) {
    if (items[f].kind === "shape" && items[f].shape === "frame") {
      if (!pushLine(svgShapeMarkup(items[f], onLight))) return ""
    }
  }
  for (var im = 0; im < items.length; im++) {
    var img = items[im]
    if (img.kind === "image") {
      if (!pushLine('<image href="' + xmlEscape(encodeFileUrl(img.path)) + '" x="' + round1(img.x) + '" y="' + round1(img.y) + '" width="' + round1(img.w) + '" height="' + round1(img.h) + '" preserveAspectRatio="xMidYMid meet"/>')) return ""
    }
  }
  for (var h = 0; h < items.length; h++) {
    var hs = items[h]
    if (hs.kind === "stroke" && hs.tool === "highlighter") {
      var hHex = resolveColorHex(hs.colorId, onLight, true)
      if (hs.points.length === 1) {
        if (!pushLine('<circle cx="' + round1(hs.points[0].x) + '" cy="' + round1(hs.points[0].y) + '" r="' + round1(hs.width * 0.5) + '" fill="' + hHex + '" fill-opacity="' + HIGHLIGHTER_ALPHA + '"/>')) return ""
      } else {
        if (!pushLine('<path d="' + svgStrokePathData(hs.points) + '" fill="none" stroke="' + hHex + '" stroke-opacity="' + HIGHLIGHTER_ALPHA + '" stroke-width="' + round1(hs.width) + '" stroke-linecap="round" stroke-linejoin="round"/>')) return ""
      }
    }
  }
  for (var s = 0; s < items.length; s++) {
    var sit = items[s]
    if (sit.kind === "shape" && sit.shape !== "frame") {
      if (!pushLine(svgShapeMarkup(sit, onLight))) return ""
    } else if (sit.kind === "sticky") {
      if (!pushLine('<rect x="' + round1(sit.x) + '" y="' + round1(sit.y + 4) + '" width="' + round1(sit.w) + '" height="' + round1(sit.h) + '" rx="8" fill="rgba(0,0,0,0.16)"/>')) return ""
      if (!pushLine('<rect x="' + round1(sit.x) + '" y="' + round1(sit.y) + '" width="' + round1(sit.w) + '" height="' + round1(sit.h) + '" rx="8" fill="' + pastelStickyHex(sit.colorId) + '" stroke="rgba(24,27,34,0.14)" stroke-width="1"/>')) return ""
      if (sit.text) {
        var sitFs = (isFinite(Number(sit.fontSize)) && Number(sit.fontSize) >= 10)
          ? Math.min(48, Math.round(Number(sit.fontSize)))
          : 15
        var sitLh = Math.round(sitFs * 1.38)
        var sLines = svgWrappedLines(sit.text, Math.floor((sit.w - 28) / (sitFs * 0.56)))
        var maxSL = Math.max(1, Math.floor((sit.h - 28) / sitLh))
        for (var sl = 0; sl < Math.min(sLines.length, maxSL); sl++) {
          if (!pushLine('<text x="' + round1(sit.x + 14) + '" y="' + round1(sit.y + 14 + sitFs * 0.85 + sl * sitLh) + '" font-family="sans-serif" font-size="' + sitFs + '" fill="#181B22">' + xmlEscape(sLines[sl]) + '</text>')) return ""
        }
      }
    }
  }
  for (var p = 0; p < items.length; p++) {
    var pit = items[p]
    if (pit.kind === "stroke" && pit.tool !== "highlighter") {
      var pHex = resolveColorHex(pit.colorId, onLight, false)
      if (pit.points.length === 1) {
        if (!pushLine('<circle cx="' + round1(pit.points[0].x) + '" cy="' + round1(pit.points[0].y) + '" r="' + round1(pit.width * 0.5) + '" fill="' + pHex + '"/>')) return ""
      } else {
        if (!pushLine('<path d="' + svgStrokePathData(pit.points) + '" fill="none" stroke="' + pHex + '" stroke-width="' + round1(pit.width) + '" stroke-linecap="round" stroke-linejoin="round"/>')) return ""
      }
    } else if (pit.kind === "text" && pit.text) {
      var tHex = resolveColorHex(pit.colorId, onLight, false)
      var fs = Math.max(10, Number(pit.fontSize) || TEXT_DEFAULT_SIZE)
      var tLines = String(pit.text).split("\n")
      for (var tl = 0; tl < tLines.length; tl++) {
        if (!pushLine('<text x="' + round1(pit.x) + '" y="' + round1(pit.y + fs * 0.85 + tl * fs * 1.32) + '" font-family="sans-serif" font-size="' + round1(fs) + '" fill="' + tHex + '">' + xmlEscape(tLines[tl]) + '</text>')) return ""
      }
    }
  }

  if (!pushLine("</svg>")) return ""
  return lines.join("\n")
}

function serializeBoardState(state) {
  var src = state || {}
  var cam = src.camera || {}
  return JSON.stringify({
    version: 1,
    boardTheme: normalizeBoardTheme(src.boardTheme),
    boardGrid: src.boardGrid !== false,
    camera: {
      zoom: clampBoardZoom(cam.zoom !== undefined ? cam.zoom : 1.0),
      panX: round1(cam.panX || 0),
      panY: round1(cam.panY || 0)
    },
    items: cloneItems(src.items)
  })
}

function parseBoardState(raw) {
  var fallback = {
    ok: false,
    boardTheme: "light",
    boardGrid: true,
    camera: { zoom: 1.0, panX: 0, panY: 0 },
    items: []
  }
  var text = String(raw || "").trim()
  if (!text) return fallback
  try {
    var parsed = JSON.parse(text)
    if (!parsed || typeof parsed !== "object" || parsed.version !== 1 || !Array.isArray(parsed.items)) return fallback
    var cam = parsed.camera && typeof parsed.camera === "object" ? parsed.camera : {}
    var rawZoom = cam.zoom
    var parsedZoom = (rawZoom === undefined || rawZoom === null) ? 1.0 : clampBoardZoom(rawZoom)
    var items = cloneItems(parsed.items)
    return {
      ok: true,
      boardTheme: normalizeBoardTheme(parsed.boardTheme),
      boardGrid: parsed.boardGrid !== false,
      camera: {
        zoom: parsedZoom,
        panX: round1(cam.panX || 0),
        panY: round1(cam.panY || 0)
      },
      items: items
    }
  } catch (e) {
    return fallback
  }
}

function pruneLaserPoints(points, nowMs) {
  if (!Array.isArray(points) || points.length === 0) return []
  var now = Number(nowMs) || 0
  var cutoff = now - LASER_TTL_MS
  var out = []
  for (var i = 0; i < points.length; i++) {
    var pt = points[i]
    if (!pt) continue
    if (Number(pt.t) >= cutoff) {
      out.push(pt)
    }
  }
  return out
}

function drawLaser(ctx, points, nowMs, colorHex, cursorX, cursorY, cursorInside, isDrawing) {
  if (!ctx) return
  var now = Number(nowMs) || 0
  var hex = String(colorHex || "#EF4444")

  if (Array.isArray(points) && points.length > 1) {
    ctx.save()
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    for (var i = 1; i < points.length; i++) {
      var a = points[i - 1]
      var b = points[i]
      if (!a || !b || a.breakBefore === true || b.breakBefore === true) continue
      var age = now - Number(b.t)
      var life = 1 - age / LASER_TTL_MS
      if (life <= 0) continue

      ctx.globalAlpha = life * 0.38
      ctx.strokeStyle = hex
      ctx.lineWidth = 3 + life * 11
      ctx.beginPath()
      ctx.moveTo(a.x, a.y)
      ctx.lineTo(b.x, b.y)
      ctx.stroke()

      ctx.globalAlpha = life * 0.95
      ctx.strokeStyle = "#FFFFFF"
      ctx.lineWidth = Math.max(1, life * 3.5)
      ctx.beginPath()
      ctx.moveTo(a.x, a.y)
      ctx.lineTo(b.x, b.y)
      ctx.stroke()
    }
    ctx.restore()
  }

  if (cursorInside) {
    var outerRadius = isDrawing ? 13 : 9
    var midRadius = isDrawing ? 7 : 5
    var coreRadius = isDrawing ? 3.5 : 2.5

    ctx.save()
    ctx.globalAlpha = isDrawing ? 0.32 : 0.24
    ctx.fillStyle = hex
    ctx.beginPath()
    ctx.arc(cursorX, cursorY, outerRadius, 0, Math.PI * 2)
    ctx.fill()

    ctx.globalAlpha = 0.95
    ctx.fillStyle = hex
    ctx.beginPath()
    ctx.arc(cursorX, cursorY, midRadius, 0, Math.PI * 2)
    ctx.fill()

    ctx.globalAlpha = 1.0
    ctx.fillStyle = "#FFFFFF"
    ctx.beginPath()
    ctx.arc(cursorX, cursorY, coreRadius, 0, Math.PI * 2)
    ctx.fill()
    ctx.restore()
  }
}

function sanitizeText(value, maxLen) {
  var s = String(value === undefined || value === null ? "" : value)
  s = s.replace(/[\x00-\x1f\x7f]/g, " ")
  s = s.replace(/[<>]/g, "")
  s = s.replace(/\s+/g, " ").trim()
  var limit = Math.floor(Number(maxLen))
  if (isFinite(limit) && limit > 0 && s.length > limit) {
    s = s.slice(0, limit - 1) + "…"
  }
  return s
}
