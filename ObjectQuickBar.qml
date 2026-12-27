pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons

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

  readonly property color fg: Commons.Color.popups.text
  readonly property int btnSize: Commons.Style.space(30)

  readonly property string fillGlyph: {
    if (quickBar.activeFillMode === "outline") return "\u{F0763}"
    if (quickBar.activeFillMode === "solid") return "\u{F0764}"
    return "\u{F0835}"
  }

  function tr(key, fallback) {
    return quickBar.catalog ? quickBar.catalog.t(key) : fallback
  }

  component QBtn: DockButton {
    size: quickBar.btnSize
    glyphSize: Commons.Style.font.icon
  }

  component QSep: Rectangle {
    width: 1
    height: Commons.Style.space(14)
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    color: Commons.Util.alpha(quickBar.fg, 0.24)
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

  DockSurface {
    id: bar
    quiet: true
    implicitWidth: row.implicitWidth + Commons.Style.space(10)
    implicitHeight: quickBar.btnSize + Commons.Style.space(10)
    width: implicitWidth
    height: implicitHeight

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
      QBtn {
        visible: quickBar.hasNonImage
        tip: quickBar.tr("quick.color", "Color (P)")
        onTriggered: quickBar.requestColorPicker()

        Rectangle {
          anchors.centerIn: parent
          width: Commons.Style.space(16)
          height: width
          radius: width / 2
          color: quickBar.activeColorHex
          border.width: 1
          border.color: Commons.Util.alpha(quickBar.fg, 0.6)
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
