import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

// Icon button for the toolbar, the object quick bar and the zoom HUD.
// `active` fills the button: the tool in use. `toggled` underlines it: a mode
// that is on. Tab reaches it; a mouse click leaves keyboard focus alone.
Rectangle {
  id: root

  property string glyph: ""
  property string tip: ""
  property bool active: false
  property bool toggled: false
  property bool danger: false
  property bool interactive: true
  property int size: Style.space(36)
  property real glyphSize: Style.font.iconLarge
  default property alias content: holder.data

  readonly property bool hot: interactive && mouse.containsMouse
  readonly property color ink: Commons.Color.popups.text
  readonly property color fill: Commons.Color.accent
  readonly property color fillInk: Util.luminance(fill) > 0.179 ? "#000000" : "#ffffff"
  readonly property color contentInk: active ? fillInk : (danger && hot ? Commons.Color.urgent : ink)

  signal triggered()
  signal alternate() // right click, Shift+Enter or the Menu key

  implicitWidth: size
  implicitHeight: size
  radius: Style.cornerRadius
  opacity: interactive ? 1 : 0.38
  activeFocusOnTab: interactive && visible
  color: active ? fill
    : (mouse.pressed && interactive ? Util.alpha(ink, 0.22)
    : (hot ? Util.alpha(danger ? Commons.Color.urgent : ink, 0.14) : "transparent"))

  Behavior on color { ColorAnimation { duration: Style.duration(120) } }

  Accessible.role: Accessible.Button
  Accessible.name: tip
  Accessible.checkable: active || toggled
  Accessible.checked: active || toggled
  Accessible.onPressAction: if (root.interactive) root.triggered()

  Keys.onPressed: function(event) {
    if (!root.interactive) return
    var enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter
    if (event.key === Qt.Key_Menu || (enter && (event.modifiers & Qt.ShiftModifier))) {
      root.alternate()
      event.accepted = true
    } else if (enter || event.key === Qt.Key_Space) {
      if (!event.isAutoRepeat) root.triggered()
      event.accepted = true
    }
  }

  Text {
    anchors.centerIn: parent
    visible: text !== ""
    textFormat: Text.PlainText
    text: root.glyph
    color: root.contentInk
    font.family: Style.font.family
    font.pixelSize: root.glyphSize
    scale: mouse.pressed ? 0.92 : 1
    Behavior on scale {
      NumberAnimation {
        duration: Style.duration(120)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
    }
  }

  Item {
    id: holder
    anchors.fill: parent
  }

  Rectangle {
    visible: root.toggled && !root.active
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(3)
    width: Math.round(root.width * 0.4)
    height: Math.max(2, Style.space(2))
    color: root.fill
  }

  Rectangle {
    anchors.fill: parent
    anchors.margins: -Style.space(3)
    visible: root.activeFocus
    color: "transparent"
    radius: root.radius > 0 ? root.radius + Style.space(3) : 0
    border.width: Math.max(2, Style.space(2))
    border.color: Commons.Color.accent
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.interactive
    hoverEnabled: true
    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: function(event) {
      if (event.button === Qt.RightButton) root.alternate()
      else root.triggered()
    }
  }

  Ui.PanelToolTip {
    visible: root.tip !== "" && ((mouse.containsMouse && !mouse.pressed) || root.activeFocus)
    text: root.tip
    delay: 480
    fontSize: Style.font.caption
  }
}
