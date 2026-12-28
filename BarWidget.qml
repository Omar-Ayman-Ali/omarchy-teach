pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "WhiteboardModel.js" as Model

Ui.BarWidget {
  id: root
  moduleName: "io.github.omar-ayman-ali.teach"
  readonly property bool acceptsUnderFullscreen: true

  readonly property var service: root.bar && root.bar.shell && typeof root.bar.shell.serviceFor === "function"
    ? root.bar.shell.serviceFor(root.moduleName)
    : null

  readonly property color barForeground: root.bar ? root.bar.barForeground : Commons.Color.bar.text
  readonly property color barUrgent: root.bar ? root.bar.urgent : Commons.Color.urgent
  readonly property bool barSessionLocked: root.bar ? root.bar.sessionLocked === true : false

  readonly property string defaultBoardTheme: Model.normalizeBoardTheme(setting("defaultBoardTheme", "light"))
  readonly property bool showBoardGrid: setting("showBoardGrid", true) !== false
  readonly property bool showZoomOnBar: setting("showZoomOnBar", true) !== false
  readonly property bool resetZoomOnClose: setting("resetZoomOnClose", true) !== false
  readonly property bool crispIntegerZoom: setting("crispIntegerZoom", true) !== false
  readonly property real spotlightRadius: Model.clampSpotlightRadius(setting("spotlightRadius", Model.SPOTLIGHT_DEFAULT_RADIUS))
  readonly property real spotlightDim: Model.clampSpotlightDim(Number(setting("spotlightDimPercent", 82)) / 100.0)

  readonly property var serviceSettings: ({
    defaultBoardTheme: defaultBoardTheme,
    showBoardGrid: showBoardGrid,
    resetZoomOnClose: resetZoomOnClose,
    crispIntegerZoom: crispIntegerZoom,
    spotlightRadius: spotlightRadius,
    spotlightDim: spotlightDim
  })

  // Optional preview properties for `omarchy agent look plugin --set ...`
  property bool previewActive: false
  property string previewTool: ""
  property bool previewWhiteboard: false
  property real previewZoom: 0

  property bool popupOpen: false

  function close() {
    popupOpen = false
  }

  function configureService() {
    if (root.service && typeof root.service.configure === "function") {
      root.service.configure(root.serviceSettings)
    }
    if (root.service && typeof root.service.setSessionLocked === "function") {
      root.service.setSessionLocked(root.barSessionLocked)
    }
  }

  onServiceChanged: configureService()
  onServiceSettingsChanged: configureService()
  onBarSessionLockedChanged: {
    if (root.barSessionLocked) root.popupOpen = false
    if (root.service && typeof root.service.setSessionLocked === "function") {
      root.service.setSessionLocked(root.barSessionLocked)
    }
  }
  Component.onCompleted: configureService()

  readonly property bool effectiveActive: root.previewActive || (!!root.service && root.service.overlayOpen)
  readonly property bool effectiveWhiteboard: root.previewWhiteboard || (!!root.service && root.service.whiteboardActive)
  readonly property string effectiveTool: root.previewTool !== ""
    ? Model.normalizeTool(root.previewTool)
    : (root.service ? root.service.activeTool : "pen")
  readonly property real effectiveZoom: root.previewZoom > 0
    ? Model.clampBoardZoom(root.previewZoom)
    : (root.service ? root.service.effectiveZoom : 1.0)
  readonly property bool effectiveZoomed: root.effectiveZoom > 1.01

  readonly property string formattedZoom: {
    var decimals = Math.abs(root.effectiveZoom - Math.round(root.effectiveZoom)) < 0.01 ? 1 : 2
    return Commons.I18n.formatNumber(root.effectiveZoom, decimals) + "×"
  }

  readonly property string barGlyph: {
    if (root.effectiveActive && root.effectiveWhiteboard) return "\u{F0428}"
    if (root.effectiveActive && root.effectiveTool === "laser") return "\u{F1484}"
    if (root.effectiveActive && root.effectiveTool === "highlighter") return "\u{F0652}"
    return "\u{F03EB}"
  }

  readonly property string barZoomLabel: root.showZoomOnBar && root.effectiveZoomed
    ? root.formattedZoom
    : ""

  function toolDisplayName(toolId) {
    if (toolId === "highlighter") return strings.t("tool.highlighter")
    if (toolId === "laser") return strings.t("tool.laser")
    if (toolId === "eraser") return strings.t("tool.eraser")
    if (toolId === "cursor") return strings.t("tool.cursor")
    if (toolId === "sticky") return strings.t("tool.sticky")
    if (toolId === "shape") return strings.t("tool.shape")
    if (toolId === "text") return strings.t("tool.text")
    return strings.t("tool.pen")
  }

  readonly property string tooltipLabel: {
    if (root.popupOpen) return ""
    if (root.effectiveActive && root.effectiveWhiteboard) {
      return strings.t("tooltip.whiteboard").arg(root.toolDisplayName(root.effectiveTool))
    }
    if (root.effectiveActive) {
      return strings.t("tooltip.active").arg(root.toolDisplayName(root.effectiveTool))
    }
    if (root.effectiveZoomed) {
      return strings.t("tooltip.zoomed").arg(Commons.I18n.formatNumber(root.effectiveZoom, Math.abs(root.effectiveZoom - Math.round(root.effectiveZoom)) < 0.01 ? 1 : 2))
    }
    return strings.t("tooltip.idle")
  }

  implicitWidth: root.vertical ? root.barSize : horizontalButton.implicitWidth
  implicitHeight: root.vertical ? verticalButton.implicitHeight : root.barSize

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function handleButtonPress(mouseButton) {
    if (mouseButton === Qt.RightButton) {
      root.popupOpen = !root.popupOpen
      return
    }
    if (mouseButton === Qt.MiddleButton) {
      root.popupOpen = false
      if (root.service) root.service.toggleWhiteboard()
      return
    }
    root.popupOpen = false
    if (root.service) root.service.toggleOverlay()
  }

  Item {
    id: buttonHost
    anchors.fill: parent
    opacity: root.underFullscreen ? 0.65 : 1.0

    Ui.BarIconButton {
      id: horizontalButton
      visible: !root.vertical
      anchors.verticalCenter: parent.verticalCenter
      x: {
        var edge = root.fixedEdge
        if (root.LayoutMirroring.enabled) {
          if (edge === "start") edge = "end"
          else if (edge === "end") edge = "start"
        }
        return edge === "start" ? 0
          : (edge === "end" ? Math.max(0, parent.width - width)
          : Math.round((parent.width - width) / 2))
      }
      bar: root.bar
      text: root.barGlyph
      labelText: root.barZoomLabel
      foreground: root.barForeground
      activeColor: root.barUrgent
      active: root.effectiveActive || root.effectiveZoomed
      tooltipText: root.tooltipLabel
      onPressed: function(mouseButton) { root.handleButtonPress(mouseButton) }
    }

    Ui.WidgetButton {
      id: verticalButton
      visible: root.vertical
      anchors.fill: parent
      bar: root.bar
      text: root.barGlyph
      fontFamily: root.bar ? root.bar.fontFamily : Commons.Style.font.family
      fontSize: Commons.Style.bar.iconFont
      foreground: root.barForeground
      activeColor: root.barUrgent
      active: root.effectiveActive || root.effectiveZoomed
      tooltipText: root.tooltipLabel
      onPressed: function(mouseButton) { root.handleButtonPress(mouseButton) }
    }
  }

  Loader {
    id: popupLoader
    active: !!root.bar
    sourceComponent: Component {
      PopupContent {
        widget: root
        catalog: strings
      }
    }
  }
}
