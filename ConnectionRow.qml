import QtQuick
import qs.Ui
import qs.Commons

BorderSurface {
  id: root
  property string label: ""
  property string description: ""
  property bool checked: false
  property bool busy: false
  property bool hasCursor: false
  property color foreground: Color.foreground
  property color accent: Color.accent
  property string fontFamily: Style.font.family
  signal clicked()
  signal toggled()
  signal hovered(bool hovered)

  implicitHeight: Math.max(54, labels.implicitHeight + Style.spacing.huge)
  radius: Style.cornerRadius
  color: Style.controlFill(false, hasCursor || mouse.containsMouse, foreground, accent)
  borderSpec: Border.controlSpec(hasCursor || mouse.containsMouse ? "hover-cursor" : "normal", foreground, accent)

  Column {
    id: labels
    anchors.left: parent.left
    anchors.leftMargin: Style.spacing.rowPaddingX
    anchors.right: power.left
    anchors.rightMargin: Style.spacing.rowPaddingX
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.spacing.xs
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: root.label + "  ›"
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: root.description
      color: Qt.darker(root.foreground, 1.5)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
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
    onClicked: root.clicked()
    onContainsMouseChanged: root.hovered(containsMouse)
  }
  ToggleSwitch {
    id: power
    anchors.right: parent.right
    anchors.rightMargin: Style.spacing.rowPaddingX
    anchors.verticalCenter: parent.verticalCenter
    checked: root.checked
    busy: root.busy
    foreground: root.foreground
    accent: root.accent
    onToggled: root.toggled()
  }
}
