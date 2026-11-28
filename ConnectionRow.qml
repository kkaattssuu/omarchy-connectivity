import QtQuick
import QtQuick.Controls as Controls
import qs.Ui
import qs.Commons

BorderSurface {
  id: root
  property string label: ""
  property string icon: ""
  property string description: ""
  property string detailsHint: ""
  property string toggleHint: ""
  property bool checked: false
  property bool connected: false
  property bool canToggle: true
  property bool busy: false
  property bool hasCursor: false
  property color foreground: Color.foreground
  property color accent: Color.accent
  property string fontFamily: Style.font.family
  signal clicked()
  signal toggled()
  signal hovered(bool hovered)

  implicitHeight: Math.max(Style.space(58), labels.implicitHeight + Style.space(16))
  radius: Style.cornerRadius
  color: Style.controlFill(false, hasCursor || mouse.containsMouse, foreground, accent)
  borderSpec: Border.controlSpec(hasCursor || mouse.containsMouse ? "hover-cursor" : "normal", foreground, accent)

  BorderSurface {
    id: iconTile
    anchors.left: parent.left
    anchors.leftMargin: Style.spacing.rowPaddingX
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(34)
    height: width
    radius: Style.cornerRadius
    color: root.connected ? Style.selectedFillFor(root.foreground, root.accent) : Style.normalFillFor(root.foreground, root.accent)

    Text {
      anchors.centerIn: parent
      text: root.icon
      color: root.connected ? Style.selectedStateColor(root.foreground, root.accent) : root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.space(18)
    }
  }

  Text {
    id: chevron
    anchors.right: power.left
    anchors.rightMargin: Style.spacing.xs
    anchors.verticalCenter: parent.verticalCenter
    text: LayoutMirroring.enabled ? "‹" : "›"
    color: root.foreground
    opacity: root.hasCursor || mouse.containsMouse ? 1 : 0.65
    font.pixelSize: Style.font.subtitle
  }

  Column {
    id: labels
    anchors.left: iconTile.right
    anchors.leftMargin: Style.space(10)
    anchors.right: chevron.left
    anchors.rightMargin: Style.spacing.xs
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.spacing.xs
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: root.label
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.subtitle
      font.bold: true
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: root.description
      color: root.foreground
      opacity: 0.78
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
    }
  }
  MouseArea {
    id: mouse
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.right: power.left
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: root.detailsHint
    Accessible.description: root.description
    Accessible.onPressAction: root.clicked()
    onClicked: root.clicked()
    onContainsMouseChanged: root.hovered(containsMouse)

    Controls.ToolTip.visible: containsMouse
    Controls.ToolTip.delay: 600
    Controls.ToolTip.text: root.detailsHint
  }
  ToggleSwitch {
    id: power
    anchors.right: parent.right
    anchors.rightMargin: Style.spacing.rowPaddingX
    anchors.verticalCenter: parent.verticalCenter
    enabled: root.canToggle
    opacity: enabled ? 1 : 0.45
    checked: root.checked
    busy: root.busy
    foreground: root.foreground
    accent: root.accent
    Accessible.role: Accessible.CheckBox
    Accessible.name: root.toggleHint
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onPressAction: if (enabled && !busy) root.toggled()
    onToggled: root.toggled()

    Controls.ToolTip.visible: containsMouse
    Controls.ToolTip.delay: 600
    Controls.ToolTip.text: root.toggleHint
  }
}
