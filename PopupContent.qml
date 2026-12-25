pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons
import qs.Ui as Ui
import "TeachModel.js" as Model

Ui.PopupCard {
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
  readonly property color fg: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent

  readonly property string zoomLabel: {
    var decimals = Math.abs(popup.zoomFactor - Math.round(popup.zoomFactor)) < 0.01 ? 1 : 2
    return Commons.I18n.formatNumber(popup.zoomFactor, decimals) + "×"
  }

  anchorItem: popup.widget
  bar: popup.widget.bar
  owner: popup.widget
  open: popup.widget.popupOpen
  contentWidth: popup.fittedContentWidth(Commons.Style.space(236))
  contentHeight: popup.fittedContentHeight(contentColumn.implicitHeight)

  Column {
    id: contentColumn
    width: parent.width
    spacing: Commons.Style.space(10)

    // Minimal header with live status dot
    Item {
      width: parent.width
      implicitHeight: headerTitle.implicitHeight

      Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Commons.Style.space(6)

        Rectangle {
          width: Commons.Style.space(7)
          height: width
          radius: width / 2
          anchors.verticalCenter: parent.verticalCenter
          color: popup.overlayOpen ? popup.accent : Commons.Util.alpha(popup.fg, 0.30)
        }

        Text {
          id: headerTitle
          textFormat: Text.PlainText
          text: popup.catalog.t("popup.title")
          color: popup.fg
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.subtitle
          font.bold: true
        }
      }

      Ui.Button {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: popup.overlayOpen
        iconText: "\u{F0156}"
        horizontalPadding: Commons.Style.space(6)
        verticalPadding: Commons.Style.space(3)
        tooltipText: popup.catalog.t("popup.close")
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.closeOverlay()
        }
      }
    }

    // 5 clean icon buttons (Pen, Highlighter, Laser, Whiteboard, Spotlight)
    Row {
      width: parent.width
      spacing: Commons.Style.space(6)
      readonly property real cellWidth: Math.floor((width - spacing * 4) / 5)

      Ui.Button {
        width: parent.cellWidth
        iconText: "\u{F03EB}"
        iconSize: Commons.Style.font.iconLarge
        tooltipText: popup.catalog.t("tool.pen")
        selected: popup.overlayOpen && !popup.whiteboardActive && popup.activeTool === "pen"
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.openOverlay("pen", false)
        }
      }

      Ui.Button {
        width: parent.cellWidth
        iconText: "\u{F0652}"
        iconSize: Commons.Style.font.iconLarge
        tooltipText: popup.catalog.t("tool.highlighter")
        selected: popup.overlayOpen && !popup.whiteboardActive && popup.activeTool === "highlighter"
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.openOverlay("highlighter", false)
        }
      }

      Ui.Button {
        width: parent.cellWidth
        iconText: "\u{F1484}"
        iconSize: Commons.Style.font.iconLarge
        tooltipText: popup.catalog.t("tool.laser")
        selected: popup.overlayOpen && !popup.whiteboardActive && popup.activeTool === "laser"
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.openOverlay("laser", false)
        }
      }

      Ui.Button {
        width: parent.cellWidth
        iconText: "\u{F0428}"
        iconSize: Commons.Style.font.iconLarge
        tooltipText: popup.catalog.t("popup.whiteboard")
        selected: popup.overlayOpen && popup.whiteboardActive
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.openOverlay("pen", true)
        }
      }

      Ui.Button {
        width: parent.cellWidth
        iconText: "\u{F04AD}"
        iconSize: Commons.Style.font.iconLarge
        tooltipText: popup.catalog.t("popup.spotlight")
        selected: popup.overlayOpen && popup.spotlightLocked
        onClicked: {
          popup.widget.close()
          if (popup.service) popup.service.toggleSpotlight()
        }
      }
    }

    Ui.PanelSeparator {
      foreground: popup.fg
    }

    // Compact icon zoom bar
    Row {
      width: parent.width
      spacing: Commons.Style.space(6)

      Ui.Button {
        width: Commons.Style.space(38)
        iconText: "\u{F06EC}"
        tooltipText: popup.catalog.t("popup.zoomOut")
        enabled: popup.zoomFactor > popup.minZoomFactor + 0.01
        opacity: enabled ? 1.0 : 0.35
        onClicked: if (popup.service) popup.service.zoomOut()
      }

      Ui.Button {
        width: parent.width - Commons.Style.space(38) * 2 - parent.spacing * 2
        text: popup.zoomLabel
        selected: popup.isZoomed
        tooltipText: popup.catalog.t("action.zoomReset")
        onClicked: if (popup.service) popup.service.zoomReset()
      }

      Ui.Button {
        width: Commons.Style.space(38)
        iconText: "\u{F06ED}"
        tooltipText: popup.catalog.t("popup.zoomIn")
        enabled: popup.zoomFactor < popup.maxZoomFactor - 0.01
        opacity: enabled ? 1.0 : 0.35
        onClicked: if (popup.service) popup.service.zoomIn()
      }
    }

    // Clear button shown only when strokes exist
    Ui.Button {
      visible: popup.strokeCount > 0
      width: parent.width
      iconText: "\u{F0A7A}"
      text: popup.catalog.t("popup.clear")
      onClicked: if (popup.service) popup.service.clearActive()
    }
  }
}
