import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

// The plugin's button: the shell's Button, plus a filled variant for the one
// next action and a focus ring that reads on any theme. It is reached with
// Tab; a mouse click does not take keyboard focus, so Enter keeps meaning
// what it meant before the click.
Ui.Button {
  id: root

  property bool primary: false
  property bool danger: false
  // Shows the ring for dialogs that move a selection with arrow keys.
  property bool ringed: false

  readonly property color fill: danger ? Commons.Color.urgent : Commons.Color.accent
  readonly property color fillText: Util.luminance(fill) > 0.179 ? "#000000" : "#ffffff"

  bordered: !primary
  focusable: false
  activeFocusOnTab: enabled
  foreground: primary ? fillText : Commons.Color.popups.text
  fontSize: Style.font.bodySmall
  iconSize: Style.font.body
  opacity: enabled ? 1 : 0.45

  Accessible.role: Accessible.Button
  Accessible.name: root.text !== "" ? root.text : root.tooltipText
  Accessible.onPressAction: if (root.enabled) root.clicked()

  Keys.onReturnPressed: root.clicked()
  Keys.onEnterPressed: root.clicked()
  Keys.onSpacePressed: root.clicked()

  Binding {
    target: root
    property: "color"
    when: root.primary
    restoreMode: Binding.RestoreBindingOrValue
    value: root.enabled && (root.hot || root.activeFocus)
      ? Util.mix(root.fill, root.fillText, 0.12)
      : root.fill
  }

  Rectangle {
    anchors.fill: parent
    anchors.margins: -Style.space(3)
    visible: root.activeFocus || root.ringed
    color: "transparent"
    radius: root.radius > 0 ? root.radius + Style.space(3) : 0
    border.width: Math.max(2, Style.space(2))
    border.color: Commons.Color.accent
  }
}
