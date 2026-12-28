pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons as Commons

Item {
  id: popover

  property var service: null
  property var catalog: null
  property bool open: false

  readonly property bool renaming: renameInput.activeFocus
  readonly property color fg: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property string activeBoardId: popover.service ? popover.service.activeBoardId : "default"
  readonly property string activeBoardName: popover.service ? popover.service.activeBoardName : popover.tr("boards.defaultName", "Board 1")
  readonly property string readOnlyReason: popover.service
    ? (popover.service.boardLoadError || popover.service.indexLoadError || "")
    : ""
  readonly property var boardsList: popover.service ? popover.service.boardsList : []
  readonly property bool saveFlash: !!popover.service && popover.service.saveFlash

  property bool editMode: false

  signal closeRequested()
  signal refocusRequested()

  function tr(key, fallback) {
    return popover.catalog ? popover.catalog.t(key) : fallback
  }

  function focusSelected() {
    for (var i = 0; i < boardRows.count; i++) {
      var row = boardRows.itemAt(i)
      if (row && row.isActive) {
        row.forceActiveFocus(Qt.TabFocusReason)
        return
      }
    }
    newBoard.forceActiveFocus(Qt.TabFocusReason)
  }

  function openBoard(boardId) {
    if (popover.editMode) popover.commitRename()
    if (popover.service) popover.service.switchBoard(boardId)
  }

  function itemCountLabel(count) {
    var n = Number(count) || 0
    var form = popover.catalog ? popover.catalog.tn("boards.items", n) : "%1"
    return form.arg(Commons.I18n.formatNumber(n))
  }

  // Keeps a keyboard-focused row inside the scrolling list.
  function reveal(row) {
    if (row.y < boardList.contentY) boardList.contentY = row.y
    else if (row.y + row.height > boardList.contentY + boardList.height) boardList.contentY = row.y + row.height - boardList.height
  }

  function startRename() {
    popover.editMode = true
    renameInput.text = popover.activeBoardName
    Qt.callLater(function() {
      renameInput.forceActiveFocus()
      renameInput.selectAll()
    })
  }

  function commitRename() {
    if (!popover.editMode) return
    var nextName = String(renameInput.text || "").trim()
    popover.editMode = false
    renameInput.focus = false
    if (nextName && popover.service) {
      popover.service.renameBoard(popover.activeBoardId, nextName)
    }
    if (popover.open) popover.refocusRequested()
  }

  onOpenChanged: {
    if (!popover.open && popover.editMode) {
      popover.editMode = false
      renameInput.focus = false
    }
  }

  width: Commons.Style.space(264)
  implicitHeight: card.implicitHeight
  height: implicitHeight

  opacity: popover.open ? 1.0 : 0.0
  scale: popover.open ? 1.0 : 0.96
  transformOrigin: Item.Bottom

  Behavior on opacity {
    NumberAnimation {
      duration: Commons.Style.duration(popover.open ? 140 : 100)
      easing.type: Easing.OutCubic
    }
  }
  Behavior on scale {
    NumberAnimation {
      duration: Commons.Style.duration(popover.open ? 140 : 100)
      easing.type: Easing.Bezier
      easing.bezierCurve: Commons.Style.easeOut
    }
  }

  DockSurface {
    id: card
    width: popover.width
    implicitHeight: col.implicitHeight + Commons.Style.space(22)
    height: implicitHeight

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) {
        if (popover.editMode) popover.commitRename()
        mouse.accepted = true
      }
    }

    Column {
      id: col
      width: parent.width - Commons.Style.space(22)
      x: Commons.Style.space(11)
      y: Commons.Style.space(11)
      spacing: Commons.Style.space(8)

      // Active board header with rename & explicit save icon
      Item {
        width: parent.width
        height: Commons.Style.space(30)

        Text {
          visible: !popover.editMode
          anchors.left: parent.left
          anchors.right: headerActions.left
          anchors.rightMargin: Commons.Style.space(6)
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          elide: Text.ElideRight
          text: popover.activeBoardName
          color: popover.fg
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.subtitle
          font.bold: true
        }

        Rectangle {
          visible: popover.editMode
          anchors.left: parent.left
          anchors.right: headerActions.left
          anchors.rightMargin: Commons.Style.space(6)
          anchors.verticalCenter: parent.verticalCenter
          height: Commons.Style.space(28)
          radius: Commons.Style.space(6)
          color: Commons.Util.alpha(popover.fg, 0.10)
          border.width: 1
          border.color: Commons.Util.alpha(popover.accent, 0.70)

          TextInput {
            id: renameInput
            anchors.fill: parent
            anchors.leftMargin: Commons.Style.space(7)
            anchors.rightMargin: Commons.Style.space(7)
            verticalAlignment: TextInput.AlignVCenter
            color: popover.fg
            selectionColor: Commons.Util.alpha(popover.accent, 0.35)
            selectedTextColor: popover.fg
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.body
            maximumLength: 40
            selectByMouse: true
            onAccepted: popover.commitRename()
            Accessible.role: Accessible.EditableText
            Accessible.name: popover.tr("boards.rename", "Rename board")
            Keys.onEscapePressed: function(event) {
              popover.editMode = false
              renameInput.focus = false
              popover.refocusRequested()
              event.accepted = true
            }
          }
        }

        Row {
          id: headerActions
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: Commons.Style.space(4)

          DockButton {
            size: Commons.Style.space(30)
            glyph: "\u{F03EB}"
            glyphSize: Commons.Style.font.icon
            tip: popover.tr("boards.rename", "Rename board")
            onTriggered: {
              if (popover.editMode) popover.commitRename()
              else popover.startRename()
            }
          }

          DockButton {
            size: Commons.Style.space(30)
            glyph: popover.saveFlash ? "\u{F012C}" : "\u{F0818}"
            glyphSize: Commons.Style.font.icon
            toggled: popover.saveFlash
            tip: popover.saveFlash
              ? popover.tr("boards.saved", "Saved")
              : popover.tr("boards.saveNow", "Save now (Ctrl+S)")
            onTriggered: if (popover.service) popover.service.saveBoardNow()
          }
        }
      }

      Rectangle {
        visible: popover.readOnlyReason !== ""
        width: parent.width
        implicitHeight: roText.implicitHeight + Commons.Style.space(8)
        height: implicitHeight
        radius: Commons.Style.space(6)
        color: Commons.Util.alpha(popover.urgent, 0.14)
        border.width: 1
        border.color: Commons.Util.alpha(popover.urgent, 0.40)

        Text {
          id: roText
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Commons.Style.space(6)
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          text: popover.tr("boards.readOnly", "Read-only — preserving existing file (%1)").arg(popover.readOnlyReason)
          color: popover.fg
          font.family: Commons.Style.font.family
          font.pixelSize: Commons.Style.font.caption
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.12)
      }

      // Saved boards list
      Flickable {
        id: boardList
        width: parent.width
        height: Math.min(Commons.Style.space(184), boardsCol.implicitHeight)
        contentHeight: boardsCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: boardsCol
          width: parent.width
          spacing: Commons.Style.space(2)

          Repeater {
            id: boardRows
            model: popover.boardsList

            Rectangle {
              id: boardRow
              required property var modelData
              required property int index
              width: boardsCol.width
              height: Commons.Style.space(36)
              radius: Commons.Style.cornerRadius
              readonly property bool isActive: modelData.id === popover.activeBoardId
              readonly property string label: String(modelData.name || modelData.id)
              readonly property bool engaged: rowMouse.containsMouse || activeFocus || deleteButton.hot || deleteButton.activeFocus
              color: isActive
                ? Commons.Util.alpha(popover.accent, 0.18)
                : (engaged ? Commons.Util.alpha(popover.fg, 0.1) : "transparent")

              activeFocusOnTab: true
              onActiveFocusChanged: if (activeFocus) popover.reveal(boardRow)

              Accessible.role: Accessible.ListItem
              Accessible.name: label + ", " + popover.itemCountLabel(modelData.itemCount)
              Accessible.selected: isActive
              Accessible.onPressAction: popover.openBoard(modelData.id)

              Keys.onReturnPressed: popover.openBoard(modelData.id)
              Keys.onEnterPressed: popover.openBoard(modelData.id)
              Keys.onSpacePressed: popover.openBoard(modelData.id)
              Keys.onUpPressed: {
                var above = boardRows.itemAt(index - 1)
                if (above) above.forceActiveFocus(Qt.TabFocusReason)
              }
              Keys.onDownPressed: {
                var below = boardRows.itemAt(index + 1)
                if (below) below.forceActiveFocus(Qt.TabFocusReason)
              }

              // Marks the open board.
              Rectangle {
                visible: boardRow.isActive
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(2, Commons.Style.space(3))
                height: parent.height - Commons.Style.space(12)
                color: popover.accent
              }

              Rectangle {
                anchors.fill: parent
                visible: boardRow.activeFocus
                color: "transparent"
                radius: boardRow.radius
                border.width: Math.max(2, Commons.Style.space(2))
                border.color: popover.accent
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: popover.openBoard(boardRow.modelData.id)
              }

              Column {
                anchors.left: parent.left
                anchors.leftMargin: Commons.Style.space(10)
                anchors.right: deleteButton.left
                anchors.rightMargin: Commons.Style.space(6)
                anchors.verticalCenter: parent.verticalCenter

                Text {
                  width: parent.width
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  text: boardRow.label
                  color: popover.fg
                  font.family: Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.body
                  font.bold: boardRow.isActive
                }

                Text {
                  textFormat: Text.PlainText
                  text: popover.itemCountLabel(boardRow.modelData.itemCount)
                  color: Commons.Util.mix(popover.fg, Commons.Color.popups.background, 0.08)
                  font.family: Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.caption
                }
              }

              // Shown for the row under the pointer or keyboard; always reachable with Tab.
              DockButton {
                id: deleteButton
                anchors.right: parent.right
                anchors.rightMargin: Commons.Style.space(4)
                anchors.verticalCenter: parent.verticalCenter
                visible: popover.boardsList.length > 1
                opacity: boardRow.engaged ? 1 : 0
                size: Commons.Style.space(28)
                glyph: "\u{F0A7A}"
                glyphSize: Commons.Style.font.icon
                danger: true
                tip: popover.tr("boards.delete", "Delete board")
                onActiveFocusChanged: if (activeFocus) popover.reveal(boardRow)
                onTriggered: {
                  if (popover.editMode) popover.commitRename()
                  if (popover.service) popover.service.deleteBoard(boardRow.modelData.id)
                }
              }
            }
          }
        }
      }

      ActionButton {
        id: newBoard
        width: parent.width
        iconText: "\u{F0415}"
        text: popover.tr("boards.new", "New board")
        onClicked: {
          if (popover.editMode) popover.commitRename()
          if (popover.service) popover.service.createBoard("")
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.16)
      }

      PopoverHeading {
        width: parent.width
        section: true
        title: popover.tr("boards.export", "Export")
        value: "~/Pictures/omarchy-whiteboard"
      }

      // Export row: Lossless SVG & 2x PNG
      Row {
        width: parent.width
        spacing: Commons.Style.space(6)
        readonly property real halfW: Math.floor((width - spacing) / 2)

        ActionButton {
          width: parent.halfW
          iconText: "\u{F0721}"
          text: popover.tr("boards.exportSvg", "SVG")
          tooltipText: popover.tr("boards.exportSvgTip", "Export lossless vector SVG to ~/Pictures/omarchy-whiteboard")
          onClicked: {
            if (popover.service) popover.service.exportBoardSvg()
            popover.closeRequested()
          }
        }

        ActionButton {
          width: parent.halfW
          iconText: "\u{F021F}"
          text: popover.tr("boards.exportPng", "PNG 2×")
          tooltipText: popover.tr("boards.exportPngTip", "Export crisp 2× PNG to ~/Pictures/omarchy-whiteboard")
          onClicked: {
            if (popover.service) popover.service.exportBoardPng()
            popover.closeRequested()
          }
        }
      }
    }
  }
}
