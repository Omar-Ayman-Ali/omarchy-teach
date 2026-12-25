pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.Commons as Commons
import qs.Ui as Ui

Item {
  id: popover

  property var service: null
  property var catalog: null
  property bool open: false

  readonly property bool renaming: renameInput.activeFocus
  readonly property color fg: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property color surfaceBg: Commons.Util.alpha(Commons.Color.background, 0.84)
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

  Rectangle {
    id: card
    width: popover.width
    implicitHeight: col.implicitHeight + Commons.Style.space(22)
    height: implicitHeight
    radius: Commons.Style.space(14)
    color: popover.surfaceBg
    border.width: 1
    border.color: Commons.Util.alpha(popover.fg, 0.22)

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

          Rectangle {
            width: Commons.Style.space(28)
            height: width
            radius: width / 2
            color: renMouse.containsMouse ? Commons.Util.alpha(popover.fg, 0.12) : "transparent"

            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "\u{F03EB}"
              color: renMouse.containsMouse ? popover.fg : Commons.Util.alpha(popover.fg, 0.70)
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.icon
            }

            ToolTip {
              visible: renMouse.containsMouse && !renMouse.pressed
              text: popover.tr("boards.rename", "Rename board")
              delay: 420
              padding: 0
              background: Ui.BorderSurface {
                color: Commons.Color.tooltip.background
                borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
                radius: Commons.Style.space(6)
              }
              contentItem: Text {
                textFormat: Text.PlainText
                text: popover.tr("boards.rename", "Rename board")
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
              id: renMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (popover.editMode) popover.commitRename()
                else popover.startRename()
              }
            }
          }

          Rectangle {
            width: Commons.Style.space(28)
            height: width
            radius: width / 2
            color: popover.saveFlash
              ? Commons.Util.alpha(popover.accent, 0.22)
              : (saveMouse.containsMouse ? Commons.Util.alpha(popover.accent, 0.14) : Commons.Util.alpha(popover.fg, 0.06))

            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: popover.saveFlash ? "\u{F012C}" : "\u{F0818}"
              color: popover.saveFlash ? popover.accent : popover.fg
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.icon
            }

            ToolTip {
              visible: saveMouse.containsMouse && !saveMouse.pressed
              text: popover.saveFlash
                ? popover.tr("boards.saved", "Saved")
                : popover.tr("boards.saveNow", "Save now (Ctrl+S)")
              delay: 350
              padding: 0
              background: Ui.BorderSurface {
                color: Commons.Color.tooltip.background
                borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
                radius: Commons.Style.space(6)
              }
              contentItem: Text {
                textFormat: Text.PlainText
                text: popover.saveFlash
                  ? popover.tr("boards.saved", "Saved")
                  : popover.tr("boards.saveNow", "Save now (Ctrl+S)")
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
              id: saveMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: if (popover.service) popover.service.saveBoardNow()
            }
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
        width: parent.width
        height: Math.min(Commons.Style.space(168), boardsCol.implicitHeight)
        contentHeight: boardsCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: boardsCol
          width: parent.width
          spacing: Commons.Style.space(3)

          Repeater {
            model: popover.boardsList

            Rectangle {
              id: boardRow
              required property var modelData
              width: boardsCol.width
              height: Commons.Style.space(32)
              radius: Commons.Style.space(8)
              readonly property bool isActive: modelData.id === popover.activeBoardId
              color: isActive
                ? Commons.Util.alpha(popover.accent, 0.16)
                : (rowMouse.containsMouse || delMouse.containsMouse ? Commons.Util.alpha(popover.fg, 0.08) : "transparent")

              Row {
                anchors.left: parent.left
                anchors.leftMargin: Commons.Style.space(8)
                anchors.right: rowRight.left
                anchors.rightMargin: Commons.Style.space(6)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Commons.Style.space(7)

                Rectangle {
                  width: Commons.Style.space(7)
                  height: width
                  radius: width / 2
                  anchors.verticalCenter: parent.verticalCenter
                  color: boardRow.isActive ? popover.accent : Commons.Util.alpha(popover.fg, 0.25)
                }

                Text {
                  width: Math.max(40, parent.width - Commons.Style.space(14))
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  text: String(boardRow.modelData.name || boardRow.modelData.id)
                  color: boardRow.isActive ? popover.accent : popover.fg
                  font.family: Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.body
                  font.bold: boardRow.isActive
                }
              }

              MouseArea {
                id: rowMouse
                anchors.left: parent.left
                anchors.right: rowRight.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (popover.editMode) popover.commitRename()
                  if (popover.service) popover.service.switchBoard(boardRow.modelData.id)
                }
              }

              Row {
                id: rowRight
                anchors.right: parent.right
                anchors.rightMargin: Commons.Style.space(6)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Commons.Style.space(4)

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: Commons.I18n.formatNumber(Number(boardRow.modelData.itemCount) || 0)
                  color: Commons.Util.alpha(popover.fg, 0.48)
                  font.family: Commons.Style.font.family
                  font.pixelSize: Commons.Style.font.caption
                }

                Rectangle {
                  visible: popover.boardsList.length > 1
                  width: Commons.Style.space(22)
                  height: width
                  radius: width / 2
                  opacity: (rowMouse.containsMouse || delMouse.containsMouse) ? 1.0 : 0.0
                  color: delMouse.containsMouse ? Commons.Util.alpha(popover.urgent, 0.18) : "transparent"

                  Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "\u{F0A7A}"
                    color: delMouse.containsMouse ? popover.urgent : Commons.Util.alpha(popover.fg, 0.65)
                    font.family: Commons.Style.font.family
                    font.pixelSize: Commons.Style.font.caption
                  }

                  MouseArea {
                    id: delMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      if (popover.editMode) popover.commitRename()
                      if (popover.service) popover.service.deleteBoard(boardRow.modelData.id)
                    }
                  }
                }
              }
            }
          }
        }
      }

      // + New board button
      Rectangle {
        width: parent.width
        height: Commons.Style.space(30)
        radius: Commons.Style.space(8)
        color: newMouse.containsMouse ? Commons.Util.alpha(popover.fg, 0.12) : Commons.Util.alpha(popover.fg, 0.06)

        Row {
          anchors.centerIn: parent
          spacing: Commons.Style.space(6)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: "\u{F0415}"
            color: popover.fg
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.icon
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            text: popover.tr("boards.new", "New board")
            color: popover.fg
            font.family: Commons.Style.font.family
            font.pixelSize: Commons.Style.font.caption
            font.bold: true
          }
        }

        MouseArea {
          id: newMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (popover.editMode) popover.commitRename()
            if (popover.service) popover.service.createBoard("")
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Commons.Util.alpha(popover.fg, 0.12)
      }

      // Export row: Lossless SVG & 2x PNG
      Row {
        width: parent.width
        spacing: Commons.Style.space(6)
        readonly property real halfW: Math.floor((width - spacing) / 2)

        Rectangle {
          width: parent.halfW
          height: Commons.Style.space(30)
          radius: Commons.Style.space(8)
          color: svgMouse.containsMouse ? Commons.Util.alpha(popover.accent, 0.18) : Commons.Util.alpha(popover.fg, 0.06)

          Row {
            anchors.centerIn: parent
            spacing: Commons.Style.space(5)

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "\u{F0721}"
              color: svgMouse.containsMouse ? popover.accent : popover.fg
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.icon
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: popover.tr("boards.exportSvg", "SVG")
              color: svgMouse.containsMouse ? popover.accent : popover.fg
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.caption
              font.bold: true
            }
          }

          ToolTip {
            visible: svgMouse.containsMouse && !svgMouse.pressed
            text: popover.tr("boards.exportSvgTip", "Export lossless vector SVG to ~/Pictures/Teach")
            delay: 420
            padding: 0
            background: Ui.BorderSurface {
              color: Commons.Color.tooltip.background
              borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
              radius: Commons.Style.space(6)
            }
            contentItem: Text {
              textFormat: Text.PlainText
              text: popover.tr("boards.exportSvgTip", "Export lossless vector SVG to ~/Pictures/Teach")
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
            id: svgMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (popover.service) popover.service.exportBoardSvg()
              popover.closeRequested()
            }
          }
        }

        Rectangle {
          width: parent.halfW
          height: Commons.Style.space(30)
          radius: Commons.Style.space(8)
          color: pngMouse.containsMouse ? Commons.Util.alpha(popover.accent, 0.18) : Commons.Util.alpha(popover.fg, 0.06)

          Row {
            anchors.centerIn: parent
            spacing: Commons.Style.space(5)

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "\u{F021F}"
              color: pngMouse.containsMouse ? popover.accent : popover.fg
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.icon
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: popover.tr("boards.exportPng", "PNG 2×")
              color: pngMouse.containsMouse ? popover.accent : popover.fg
              font.family: Commons.Style.font.family
              font.pixelSize: Commons.Style.font.caption
              font.bold: true
            }
          }

          ToolTip {
            visible: pngMouse.containsMouse && !pngMouse.pressed
            text: popover.tr("boards.exportPngTip", "Export crisp 2× PNG to ~/Pictures/Teach")
            delay: 420
            padding: 0
            background: Ui.BorderSurface {
              color: Commons.Color.tooltip.background
              borderSpec: Commons.Border.flat(Commons.Util.alpha(popover.fg, 0.22), 1)
              radius: Commons.Style.space(6)
            }
            contentItem: Text {
              textFormat: Text.PlainText
              text: popover.tr("boards.exportPngTip", "Export crisp 2× PNG to ~/Pictures/Teach")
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
            id: pngMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (popover.service) popover.service.exportBoardPng()
              popover.closeRequested()
            }
          }
        }
      }
    }
  }
}
