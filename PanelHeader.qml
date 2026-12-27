import QtQuick
import qs.Commons
import qs.Commons as Commons

// Popup header: icon, name, one line saying how things stand, and an optional
// control on the right.
Item {
  id: root

  property string glyph: ""
  property string title: ""
  property string subtitle: ""
  property color glyphColor: Commons.Color.accent
  property color subtitleColor: Util.mix(Commons.Color.popups.text, Commons.Color.popups.background, 0.08)
  default property alias trailing: trailingSlot.children

  implicitHeight: Math.max(labels.implicitHeight, trailingSlot.childrenRect.height, Style.space(32))

  Text {
    id: icon
    textFormat: Text.PlainText
    font.family: Style.font.family
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(28)
    text: root.glyph
    color: root.glyphColor
    font.pixelSize: Style.font.display
    Accessible.ignored: true
  }

  Column {
    id: labels
    anchors.left: icon.right
    anchors.leftMargin: Style.space(8)
    anchors.right: trailingSlot.left
    anchors.rightMargin: trailingSlot.width > 0 ? Style.space(8) : 0
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)

    Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
      width: parent.width
      text: root.title
      color: Commons.Color.popups.text
      font.pixelSize: Style.font.subtitle
      font.bold: true
      elide: Text.ElideRight
    }

    Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
      width: parent.width
      visible: text !== ""
      text: root.subtitle
      color: root.subtitleColor
      font.pixelSize: Style.font.bodySmall
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
    }
  }

  Item {
    id: trailingSlot
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: childrenRect.width
    height: childrenRect.height
  }
}
