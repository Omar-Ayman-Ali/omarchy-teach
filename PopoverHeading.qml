import QtQuick
import qs.Commons
import qs.Commons as Commons

// One line in a popover: what this is on the left, what is chosen on the right.
Item {
  id: root

  property string title: ""
  property string value: ""
  property bool section: false

  implicitHeight: Math.max(label.implicitHeight, readout.implicitHeight)

  Text {
    id: label
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: root.title
    color: root.section ? Util.mix(Commons.Color.popups.text, Commons.Color.popups.background, 0.08) : Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: root.section ? Style.font.caption : Style.font.subtitle
    font.bold: !root.section
  }

  Text {
    id: readout
    anchors.right: parent.right
    anchors.left: label.right
    anchors.leftMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    horizontalAlignment: Text.AlignRight
    textFormat: Text.PlainText
    text: root.value
    elide: Text.ElideRight
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
