pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "WhiteboardModel.js" as Model

Ui.KeyboardPanel {
  id: popup

  required property var widget
  required property var catalog

  readonly property var service: popup.widget ? popup.widget.service : null
  readonly property bool overlayOpen: !!popup.service && popup.service.overlayOpen
  readonly property bool whiteboardActive: !!popup.service && popup.service.whiteboardActive
  readonly property bool spotlightLocked: !!popup.service && popup.service.spotlightLocked
  readonly property string activeTool: popup.service ? popup.service.activeTool : "pen"
  readonly property real zoomFactor: popup.service ? popup.service.effectiveZoom : 1.0
  readonly property real minZoomFactor: popup.whiteboardActive ? Model.BOARD_MIN_ZOOM : Model.MIN_ZOOM
  readonly property real maxZoomFactor: popup.service ? popup.service.effectiveMaxZoom : Model.MAX_ZOOM
  readonly property bool isZoomed: !!popup.service && popup.service.isZoomed
  readonly property int strokeCount: popup.service ? popup.service.strokeCount : 0

  readonly property string zoomLabel: {
    var decimals = Math.abs(popup.zoomFactor - Math.round(popup.zoomFactor)) < 0.01 ? 1 : 2
    return Commons.I18n.formatNumber(popup.zoomFactor, decimals) + "×"
  }

  readonly property string statusLabel: {
    if (!popup.overlayOpen) return popup.catalog.t("popup.off")
    var tool = popup.widget.toolDisplayName(popup.activeTool)
    return popup.catalog.t(popup.whiteboardActive ? "popup.board" : "popup.screen").arg(tool)
  }

  function drawWith(tool) {
    popup.widget.close()
    if (popup.service) popup.service.openOverlay(tool, false)
  }

  function inUse(tool) {
    return popup.overlayOpen && !popup.whiteboardActive && popup.activeTool === tool
  }

  anchorItem: popup.widget
  bar: popup.widget.bar
  owner: popup.widget
  open: popup.widget.popupOpen
  focusTarget: keys
  contentWidth: popup.fittedContentWidth(Style.space(300))
  contentHeight: popup.fittedContentHeight(contentColumn.implicitHeight)

  Item {
    id: keys
    anchors.fill: parent

    function step(forward) {
      var next = (keys.Window.activeFocusItem || keys).nextItemInFocusChain(forward)
      if (next) next.forceActiveFocus()
    }

    // A button that hides itself (Cancel, Remove) leaves focus on its container
    // or nowhere, and the keys stop working. Take it back.
    function reclaim() {
      if (!popup.open) return
      var item = keys.Window.activeFocusItem
      if (item === keys || (item && item.activeFocusOnTab && item.visible && item.enabled)) return
      keys.forceActiveFocus()
    }
    readonly property Item focused: keys.Window.activeFocusItem
    onFocusedChanged: Qt.callLater(keys.reclaim)
    // A hidden control stays the focus item until the next key, which it would eat.
    Connections {
      target: keys.focused
      function onVisibleChanged() { Qt.callLater(keys.reclaim) }
      function onEnabledChanged() { Qt.callLater(keys.reclaim) }
    }

    Keys.onEscapePressed: popup.widget.close()
    Keys.onTabPressed: step(true)
    Keys.onBacktabPressed: step(false)
    Keys.onDownPressed: step(true)
    Keys.onUpPressed: step(false)
    Keys.onRightPressed: step(true)
    Keys.onLeftPressed: step(false)

    Column {
      id: contentColumn
      width: parent.width
      spacing: Style.space(10)

      PanelHeader {
        width: parent.width
        glyph: popup.widget.barGlyph
        glyphColor: popup.overlayOpen ? Commons.Color.accent : Commons.Color.popups.text
        title: popup.catalog.t("popup.title")
        subtitle: popup.statusLabel

        ActionButton {
          visible: popup.overlayOpen
          iconText: "\u{F0156}"
          width: Style.space(28)
          height: Style.space(28)
          horizontalPadding: 0
          tooltipText: popup.catalog.t("popup.closeOverlay")
          onClicked: {
            popup.widget.close()
            if (popup.service) popup.service.closeOverlay()
          }
        }
      }

      // Each of these opens the overlay; the filled one is what is in use.
      Grid {
        width: parent.width
        columns: 2
        rowSpacing: Style.space(6)
        columnSpacing: Style.space(6)
        readonly property real cell: Math.floor((width - columnSpacing) / 2)

        ActionButton {
          width: parent.cell
          iconText: "\u{F03EB}"
          text: popup.catalog.t("tool.pen")
          primary: popup.inUse("pen")
          onClicked: popup.drawWith("pen")
        }

        ActionButton {
          width: parent.cell
          iconText: "\u{F0652}"
          text: popup.catalog.t("tool.highlighter")
          primary: popup.inUse("highlighter")
          onClicked: popup.drawWith("highlighter")
        }

        ActionButton {
          width: parent.cell
          iconText: "\u{F1484}"
          text: popup.catalog.t("tool.laser")
          primary: popup.inUse("laser")
          onClicked: popup.drawWith("laser")
        }

        ActionButton {
          width: parent.cell
          iconText: "\u{F0244}"
          text: popup.catalog.t("popup.spotlight")
          primary: popup.overlayOpen && popup.spotlightLocked
          onClicked: {
            popup.widget.close()
            if (popup.service) popup.service.toggleSpotlight()
          }
        }
      }

      ActionButton {
        width: parent.width
        iconText: "\u{F0428}"
        text: popup.catalog.t("popup.whiteboard")
        primary: popup.overlayOpen && popup.whiteboardActive
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.openOverlay("pen", true)
        }
      }

      Ui.PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      Row {
        width: parent.width
        spacing: Style.space(6)

        ActionButton {
          width: Style.space(44)
          iconText: "\u{F06EC}"
          tooltipText: popup.catalog.t("popup.zoomOut")
          enabled: popup.zoomFactor > popup.minZoomFactor + 0.01
          onClicked: if (popup.service) popup.service.zoomOut()
        }

        ActionButton {
          width: parent.width - Style.space(44) * 2 - parent.spacing * 2
          text: popup.catalog.t("popup.zoom").arg(popup.zoomLabel)
          selected: popup.isZoomed
          tooltipText: popup.catalog.t("action.zoomReset")
          onClicked: if (popup.service) popup.service.zoomReset()
        }

        ActionButton {
          width: Style.space(44)
          iconText: "\u{F06ED}"
          tooltipText: popup.catalog.t("popup.zoomIn")
          enabled: popup.zoomFactor < popup.maxZoomFactor - 0.01
          onClicked: if (popup.service) popup.service.zoomIn()
        }
      }

      // Clear button shown only when strokes exist
      ActionButton {
        visible: popup.strokeCount > 0
        width: parent.width
        iconText: "\u{F0A7A}"
        text: popup.catalog.t("popup.clear")
        onClicked: if (popup.service) popup.service.clearActive()
      }
    }
  }
}
