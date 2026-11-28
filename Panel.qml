import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "Status.js" as Status

// One bar icon for the three things that keep this laptop connected:
// Wi-Fi, Bluetooth, and the Omarchy mobile hotspot. The icon is the network
// glyph itself; clicking it opens a compact popup where each row can be
// toggled without leaving the bar.
Panel {
  id: root
  moduleName: "osean.connectivity"
  ipcTarget: "osean.connectivity"

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  // ---- Network (Wi-Fi / Ethernet) ---------------------------------------
  readonly property var netDevices: Networking.devices ? Networking.devices.values : []
  readonly property var wifiDevice: findDevice(DeviceType.Wifi)
  readonly property var wiredDevice: findDevice(DeviceType.Wired)
  readonly property var wifiNetworkObjects: wifiDevice && wifiDevice.networks ? wifiDevice.networks.values : []
  readonly property var connectedWifi: findConnectedWifiNetwork()
  readonly property string connectedSsid: connectedWifi ? String(connectedWifi.name || "") : ""
  readonly property bool ethernetConnected: !!wiredDevice && wiredDevice.connected
  readonly property bool networkManagerAvailable: Networking.backend === NetworkBackendType.NetworkManager
  readonly property bool wifiOn: Networking.wifiEnabled
  readonly property bool wifiToggleAvailable: networkManagerAvailable && !!wifiDevice
  readonly property int wifiSignal: connectedWifi
    ? Math.round((connectedWifi.signalStrength || 0) * 100) : -1

  // ---- Bluetooth ---------------------------------------------------------
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property var connectedBtDevices: {
    var list = Bluetooth.devices ? Bluetooth.devices.values : []
    var connected = []
    for (var i = 0; i < list.length; i++) {
      var device = list[i]
      if (device && device.connected) connected.push(device)
    }
    return connected
  }
  readonly property bool bluetoothOn: !!adapter && adapter.enabled

  // ---- Hotspot -----------------------------------------------------------
  // Kept in sync by the same helper the standalone hotspot widget uses.
  property string hotspotState: "unknown"
  property string hotspotSsid: ""
  property int hotspotClients: 0
  property bool hotspotBusy: false
  readonly property bool hotspotToggleAvailable: hotspotState === "on" || hotspotState === "off"

  // ---- Keyboard cursor ---------------------------------------------------
  property bool cursorActive: false
  property int focusIndex: 0
  readonly property var detailSources: [
    Qt.resolvedUrl("details/network/Panel.qml"),
    Qt.resolvedUrl("details/bluetooth/Panel.qml"),
    Qt.resolvedUrl("hotspot/plugin/Panel.qml")
  ]
  readonly property int rowCount: detailSources.length
  property int detailIndex: -1
  readonly property var detailLoader: detailIndex >= 0 ? detailLoaders.itemAt(detailIndex) : null

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property string actionError: ""

  readonly property string mainIcon: {
    if (ethernetConnected) return "󰈀"
    if (connectedWifi) return wifiIconFor(wifiSignal)
    if (wifiDevice && wifiDevice.connected) return "󰖩"
    if (!wifiOn) return "󰖪"
    return "󰤯"
  }

  readonly property string wifiDescription: {
    if (!wifiDevice) return strings.t("wifi.noAdapter")
    if (!wifiOn) return strings.t("wifi.off")
    if (connectedWifi) {
      return strings.t("wifi.connected")
        .arg(connectedSsid !== "" ? connectedSsid : strings.t("status.connected"))
        .arg(Commons.I18n.formatNumber(Math.max(0, wifiSignal)))
    }
    if (wifiDevice.connected) return strings.t("status.connected")
    return strings.t("wifi.disconnected")
  }

  readonly property string bluetoothDescription: {
    if (!adapter) return strings.t("bluetooth.noAdapter")
    if (!adapter.enabled) return strings.t("bluetooth.off")
    var count = connectedBtDevices.length
    if (count === 0) return strings.t("bluetooth.noDevices")
    if (count === 1) return strings.t("bluetooth.connected").arg(deviceLabel(connectedBtDevices[0]))
    return strings.tn("bluetooth.connectedMany", count)
      .arg(Commons.I18n.formatNumber(count))
  }

  readonly property string hotspotDescription: {
    if (hotspotState === "on" && !hotspotBusy) {
      return hotspotWord + " · " + hotspotSsid
    }
    if (hotspotState === "unavailable") return strings.t("hotspot.error")
    return hotspotWord
  }

  readonly property string wifiWord: {
    if (!wifiDevice) return strings.t("wifi.noAdapter")
    if (!wifiOn) return strings.t("status.off")
    if (connectedSsid !== "") return connectedSsid
    if (wifiDevice.connected) return strings.t("status.connected")
    return strings.t("status.offline")
  }

  readonly property string bluetoothWord: {
    if (!adapter) return strings.t("bluetooth.noAdapter")
    if (!bluetoothOn) return strings.t("status.off")
    var count = connectedBtDevices.length
    if (count === 0) return strings.t("status.on")
    return strings.tn("bluetooth.connectedMany", count)
      .arg(Commons.I18n.formatNumber(count))
  }

  readonly property string hotspotWord: {
    if (hotspotBusy) return strings.t("hotspot.busy")
    if (hotspotState === "unknown") return strings.t("hotspot.checking")
    if (hotspotState === "unavailable") return strings.t("hotspot.unavailable")
    if (hotspotState === "off") return strings.t("status.off")
    return strings.tn("hotspot.clients", hotspotClients)
      .arg(Commons.I18n.formatNumber(hotspotClients))
  }

  readonly property string radioSummary: strings.t("tooltip.summary")
    .arg(wifiWord)
    .arg(bluetoothWord)
    .arg(hotspotWord)
  readonly property string summary: ethernetConnected
    ? strings.t("tooltip.withEthernet").arg(radioSummary) : radioSummary

  function findDevice(type) {
    var devices = netDevices
    var fallback = null
    for (var i = 0; i < devices.length; i++) {
      var device = devices[i]
      if (!device || device.type !== type) continue
      if (device.connected) return device
      if (!fallback) fallback = device
    }
    return fallback
  }

  function findConnectedWifiNetwork() {
    var networks = wifiNetworkObjects
    for (var i = 0; i < networks.length; i++) {
      if (networks[i] && networks[i].connected) return networks[i]
    }
    return null
  }

  function deviceLabel(device) {
    if (!device) return ""
    return String(device.deviceName || device.name || "").trim()
  }

  function wifiIconFor(strength) {
    var icons = ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]
    var index = Math.max(0, Math.min(4, Math.ceil(strength / 20) - 1))
    return icons[index]
  }

  function toggleWifi() {
    if (!wifiToggleAvailable) return
    Networking.wifiEnabled = !Networking.wifiEnabled
  }

  function toggleBluetooth() {
    if (!adapter || bluetoothPowerProc.running) return
    actionError = ""
    bluetoothPowerProc.command = ["timeout", "15s", "omarchy-bluetooth-power", root.bluetoothOn ? "off" : "on"]
    bluetoothPowerProc.running = true
  }

  Process {
    id: bluetoothPowerProc
    onExited: function(code) {
      if (code !== 0) root.actionError = strings.t("bluetooth.error")
    }
  }

  function toggleHotspot() {
    if (!hotspotToggleAvailable || hotspotBusy || hotspotStatusProc.running) return
    actionError = ""
    hotspotBusy = true
    hotspotToggleProc.running = true
  }

  function refreshHotspot() {
    if (hotspotStatusProc.running || hotspotBusy) return
    hotspotStatusProc.running = true
  }

  function moveCursor(delta) {
    cursorActive = true
    focusIndex = (focusIndex + delta + rowCount) % rowCount
  }

  function activateCursor() {
    openDetails(focusIndex)
  }

  function openDetails(index) {
    if (index < 0 || index >= rowCount) return
    focusIndex = index
    actionError = ""
    if (detailLoader && detailLoader.item && detailIndex !== index) detailLoader.item.close()
    detailIndex = index
    var loader = detailLoaders.itemAt(index)
    if (loader.item) {
      root.close()
      loader.item.open()
    } else {
      loader.setSource(detailSources[index], { bar: root.bar, settings: root.settings, manageIpc: false })
    }
  }

  // Keep visited panels alive so switching views cannot interrupt operations or cleanup.
  Repeater {
    id: detailLoaders
    model: root.rowCount
    Loader {
      anchors.fill: parent
      opacity: 0
      enabled: false
      onLoaded: {
        root.close()
        item.open()
      }
      onStatusChanged: {
        if (status === Loader.Error) {
          root.actionError = strings.t("panel.loadError")
          root.open()
        }
      }
    }
  }

  Connections {
    target: root.detailLoader ? root.detailLoader.item : null
    ignoreUnknownSignals: true
    function onBackRequested() {
      root.detailLoader.item.close()
      root.open()
      root.setRow(root.focusIndex)
    }
  }

  function setRow(index) {
    cursorActive = true
    focusIndex = index
  }

  // ---- Bar button --------------------------------------------------------
  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconComponent: root.connectivityIcon
    tooltipText: root.summary
    onTooltipHoveredChanged: {
      if (tooltipHovered && !root.opened) hoverRefresh.restart()
      else hoverRefresh.stop()
    }
    onTooltipTextChanged: if (tooltipHovered && bar) bar.showTooltip(button, tooltipText)
    onPressed: function(button) {
      if (button !== Qt.LeftButton) return
      if (root.opened) root.close()
      else root.open()
    }
  }

  // Network glyph on its own, straight from the main icon.
  property Component connectivityIcon: Component {
    Item {
      width: 26
      height: 26

      Text {
        anchors.centerIn: parent
        text: root.mainIcon
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: 22
      }
    }
  }

  // ---- Popup -------------------------------------------------------------
  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent

      onMoveRequested: function(dx, dy) {
        if (dy !== 0) root.moveCursor(dy)
      }
      onActivateRequested: root.activateCursor()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(text) {
        if (text === "w" || text === "W") root.toggleWifi()
        else if (text === "b" || text === "B") root.toggleBluetooth()
        else if (text === "t" || text === "T") root.toggleHotspot()
      }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(10)

        PanelHero {
          width: parent.width
          title: strings.t("panel.title")
          meta: root.ethernetConnected ? strings.t("status.ethernet") : ""
          iconComponent: root.connectivityIcon
          foreground: root.foreground
          fontFamily: root.fontFamily
        }

        PanelSeparator {
          foreground: root.foreground
        }

        ConnectionRow {
          width: parent.width
          label: strings.t("wifi.label")
          icon: root.connectedWifi ? root.wifiIconFor(root.wifiSignal) : "󰖩"
          connected: root.wifiOn && !!root.wifiDevice && root.wifiDevice.connected
          description: root.wifiDescription
          checked: root.wifiOn
          canToggle: root.wifiToggleAvailable
          detailsHint: strings.t("panel.openDetails").arg(label)
          toggleHint: strings.t("panel.togglePower").arg(label)
          hasCursor: root.cursorActive && root.focusIndex === 0
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onHovered: function(hovered) { if (hovered) root.setRow(0) }
          onClicked: root.openDetails(0)
          onToggled: root.toggleWifi()
        }

        ConnectionRow {
          width: parent.width
          label: strings.t("bluetooth.label")
          icon: "󰂯"
          connected: root.bluetoothOn && root.connectedBtDevices.length > 0
          description: root.bluetoothDescription
          checked: root.bluetoothOn
          canToggle: !!root.adapter
          detailsHint: strings.t("panel.openDetails").arg(label)
          toggleHint: strings.t("panel.togglePower").arg(label)
          busy: bluetoothPowerProc.running
          hasCursor: root.cursorActive && root.focusIndex === 1
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onHovered: function(hovered) { if (hovered) root.setRow(1) }
          onClicked: root.openDetails(1)
          onToggled: root.toggleBluetooth()
        }

        ConnectionRow {
          width: parent.width
          label: strings.t("hotspot.label")
          icon: "󰀃"
          connected: root.hotspotState === "on" && !root.hotspotBusy
          description: root.hotspotDescription
          checked: root.hotspotState === "on"
          canToggle: root.hotspotToggleAvailable
          detailsHint: strings.t("panel.openDetails").arg(label)
          toggleHint: strings.t("panel.togglePower").arg(label)
          hasCursor: root.cursorActive && root.focusIndex === 2
          foreground: root.foreground
          accent: root.accent
          fontFamily: root.fontFamily
          onHovered: function(hovered) { if (hovered) root.setRow(2) }
          busy: root.hotspotBusy || hotspotStatusProc.running
          onClicked: root.openDetails(2)
          onToggled: root.toggleHotspot()
        }

        Text {
          width: parent.width
          visible: root.actionError !== ""
          textFormat: Text.PlainText
          text: root.actionError
          color: root.urgent
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }

        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: strings.t("panel.hint")
          color: Qt.darker(root.foreground, 1.5)
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          horizontalAlignment: Text.AlignHCenter
        }
      }
    }
  }

  // ---- Hotspot helper ----------------------------------------------------
  property string hotspotHelper: (settings && settings.hotspotHelper) ? String(settings.hotspotHelper) : "/usr/local/bin/omarchy-hotspot-helper"
  Process {
    id: hotspotStatusProc
    command: ["timeout", "10s", "pkexec", "--disable-internal-agent", root.hotspotHelper, "status"]
    stdout: StdioCollector { id: hotspotStatusOutput; waitForEnd: true }
    onExited: function(code) {
      var status = code === 0 ? Status.parseHotspot(hotspotStatusOutput.text) : null
      root.hotspotSsid = status ? status.ssid : ""
      root.hotspotClients = status ? Number(status.clients) : 0
      root.hotspotState = status ? status.state : "unavailable"
    }
  }

  Process {
    id: hotspotToggleProc
    command: ["pkexec", root.hotspotHelper, "toggle"]
    onExited: function(code) {
      root.hotspotState = "unknown"
      root.hotspotBusy = false
      if (code !== 0) root.actionError = strings.t("hotspot.toggleError")
      Qt.callLater(root.refreshHotspot)
    }
  }

  Timer {
    id: hoverRefresh
    interval: 220
    onTriggered: root.refreshHotspot()
  }

  Timer {
    id: hotspotRefreshTimer
    interval: 10000
    repeat: true
    running: false
    onTriggered: root.refreshHotspot()
  }

  onOpenedChanged: {
    if (root.opened) {
      if (detailLoader && detailLoader.item && detailLoader.item.opened) detailLoader.item.close()
      hoverRefresh.stop()
      hotspotRefreshTimer.restart()
      refreshHotspot()
      Qt.callLater(function() {
        if (keyCatcher) keyCatcher.forceActiveFocus()
      })
    } else {
      hotspotRefreshTimer.stop()
      cursorActive = false
    }
  }
}
