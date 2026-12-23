pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.Commons as Commons
import qs.Ui as Ui

Item {
  id: quickBar

  property var service: null
  property var catalog: null
  property bool open: false
  property bool hasNonImage: false
  property bool hasClosedShape: false
  property bool hasTextCapable: false
  property bool singleEditable: false
  property string activeColorHex: "#EF4444"
  property string activeFillMode: "tint"

  signal requestColorPicker()
  signal requestEditText()

  readonly property color fg: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property color surfaceBg: Commons.Util.alpha(Commons.Color.background, 0.66)
  readonly property int btnSize: Commons.Style.space(28)

  readonly property string fillGlyph: {
    if (quickBar.activeFillMode === "outline") return "\u{F0763}"
    if (quickBar.activeFillMode === "solid") return "\u{F0764}"
    return "\u{F0835}"
  }

  function tr(key, fallback) {
    return quickBar.catalog ? quickBar.catalog.t(key) : fallback
  }

  component QBtn: Rectangle {
    id: btn
    property string glyph: ""
    property string tip: ""
    property bool danger: false
    signal triggered()

    width: quickBar.btnSize
    height: quickBar.btnSize
    radius: width / 2
    color: btnMouse.pressed
      ? Commons.Util.alpha(btn.danger ? quickBar.urgent : quickBar.fg, 0.22)
      : (btnMouse.containsMouse ? Commons.Util.alpha(btn.danger ? quickBar.urgent : quickBar.fg, 0.12) : "transparent")

    Behavior on color { ColorAnimation { duration: Commons.Style.duration(110) } }

    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: btn.glyph
      color: btn.danger && btnMouse.containsMouse ? quickBar.urgent : quickBar.fg
      font.family: Commons.Style.font.family
      font.pixelSize: Commons.Style.font.icon
    }

    ToolTip {
      visible: btn.tip !== "" && btnMouse.containsMouse && !btnMouse.pressed
      text: btn.tip
      delay: 420
      padding: 0
      background: Ui.BorderSurface {
        color: Commons.Color.tooltip.background
        borderSpec: Commons.Border.flat(Commons.Util.alpha(quickBar.fg, 0.22), 1)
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
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: btn.triggered()
    }
  }

  component QSep: Rectangle {
    width: 1
    height: Commons.Style.space(14)
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: Commons.Util.alpha(quickBar.fg, 0.14)
  }

  implicitWidth: bar.implicitWidth
  implicitHeight: bar.implicitHeight
  width: implicitWidth
  height: implicitHeight

  opacity: quickBar.open ? 1.0 : 0.0
  scale: quickBar.open ? 1.0 : 0.94
  transformOrigin: Item.Bottom

  Behavior on opacity {
    NumberAnimation {
      duration: Commons.Style.duration(quickBar.open ? 120 : 80)
      easing.type: Easing.OutCubic
    }
  }
  Behavior on scale {
    NumberAnimation {
      duration: Commons.Style.duration(quickBar.open ? 120 : 80)
      easing.type: Easing.Bezier
      easing.bezierCurve: Commons.Style.easeOut
    }
  }

  Rectangle {
    id: bar
    implicitWidth: row.implicitWidth + Commons.Style.space(10)
    implicitHeight: quickBar.btnSize + Commons.Style.space(8)
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: quickBar.surfaceBg
    border.width: 1
    border.color: Commons.Util.alpha(quickBar.fg, 0.22)

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) { mouse.accepted = true }
    }

    Row {
      id: row
      anchors.centerIn: parent
      spacing: Commons.Style.space(2)

      // Color dot
      Rectangle {
        visible: quickBar.hasNonImage
        width: quickBar.btnSize
        height: quickBar.btnSize
        radius: width / 2
        color: dotMouse.containsMouse ? Commons.Util.alpha(quickBar.fg, 0.12) : "transparent"

        Rectangle {
          anchors.centerIn: parent
          width: Commons.Style.space(14)
          height: width
          radius: width / 2
          color: quickBar.activeColorHex
          border.width: 1
          border.color: Commons.Util.alpha(quickBar.fg, 0.45)
        }

        ToolTip {
          visible: dotMouse.containsMouse && !dotMouse.pressed
          text: quickBar.tr("quick.color", "Color (P)")
          delay: 420
          padding: 0
          background: Ui.BorderSurface {
            color: Commons.Color.tooltip.background
            borderSpec: Commons.Border.flat(Commons.Util.alpha(quickBar.fg, 0.22), 1)
            radius: Commons.Style.space(6)
          }
          contentItem: Text {
            textFormat: Text.PlainText
            text: quickBar.tr("quick.color", "Color (P)")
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
          id: dotMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: quickBar.requestColorPicker()
        }
      }

      // Fill mode toggle
      QBtn {
        visible: quickBar.hasClosedShape
        glyph: quickBar.fillGlyph
        tip: quickBar.tr("quick.fill", "Cycle fill mode")
        onTriggered: if (quickBar.service) quickBar.service.cycleSelectedShapeFill()
      }

      // Text size controls
      Item {
        visible: quickBar.hasTextCapable && (quickBar.hasNonImage || quickBar.hasClosedShape)
        width: Commons.Style.space(6)
        height: quickBar.btnSize
        QSep { anchors.centerIn: parent }
      }
      QBtn {
        visible: quickBar.hasTextCapable
        glyph: "\u{F0374}"
        tip: quickBar.tr("quick.fontDown", "Smaller text ([)")
        onTriggered: if (quickBar.service) quickBar.service.adjustSelectedFontSize(-3)
      }
      QBtn {
        visible: quickBar.hasTextCapable
        glyph: "\u{F0415}"
        tip: quickBar.tr("quick.fontUp", "Larger text (])")
        onTriggered: if (quickBar.service) quickBar.service.adjustSelectedFontSize(3)
      }
      QBtn {
        visible: quickBar.singleEditable
        glyph: "\u{F0284}"
        tip: quickBar.tr("quick.edit", "Edit text (Enter)")
        onTriggered: quickBar.requestEditText()
      }

      Item {
        width: Commons.Style.space(6)
        height: quickBar.btnSize
        QSep { anchors.centerIn: parent }
      }

      // Layer ordering, duplicate, delete
      QBtn {
        glyph: "\u{F005D}"
        tip: quickBar.tr("quick.front", "Bring to front (Ctrl+])")
        onTriggered: if (quickBar.service) quickBar.service.bringSelectedToFront()
      }
      QBtn {
        glyph: "\u{F0045}"
        tip: quickBar.tr("quick.back", "Send to back (Ctrl+[)")
        onTriggered: if (quickBar.service) quickBar.service.sendSelectedToBack()
      }
      QBtn {
        glyph: "\u{F018F}"
        tip: quickBar.tr("quick.duplicate", "Duplicate (Ctrl+D)")
        onTriggered: if (quickBar.service) quickBar.service.duplicateSelected()
      }
      QBtn {
        glyph: "\u{F0A7A}"
        tip: quickBar.tr("quick.delete", "Delete (Del)")
        danger: true
        onTriggered: if (quickBar.service) quickBar.service.deleteSelectedItems()
      }
    }
  }
}
