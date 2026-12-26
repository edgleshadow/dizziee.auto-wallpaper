import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ServiceBridge.js" as Bridge

BarWidget {
  id: root
  moduleName: "dizziee.auto-wallpaper"

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  // The stock bar hands widgets a shell whose serviceFor() finds this
  // plugin's service. A replacement bar (e.g. Liminal) hands them a
  // service-less facade instead, so fall back to the instance the service
  // published in ServiceBridge.js. resolveService() also runs on a timer
  // while unresolved, since the service may register after this widget.
  property var service: null
  readonly property bool ready: service !== null

  function resolveService() {
    var host = bar && bar.shell ? bar.shell : null
    var found = null
    if (host && typeof host.serviceFor === "function") {
      try { found = host.serviceFor(root.moduleName) } catch (e) { found = null }
    }
    if (!found) found = Bridge.get()
    if (found !== root.service) root.service = found
    return found
  }
  property bool opened: false
  readonly property bool showError: ready && service.lastError !== ""

  // BarWidget does not derive implicit size from children; forward the
  // button's size so a live, clickable slot is created.
  // Omarchy 4.5/4.6+: vertical bars (left/right). WidgetButton is
  // orientation-aware via bar.vertical/barSize, so pin the cross-axis to
  // root.barSize and honor root.fixedEdge growth semantics from the base.
  readonly property string edgeHint: root.fixedEdge
  implicitWidth: root.vertical ? root.barSize : button.implicitWidth
  implicitHeight: root.vertical ? button.implicitHeight : root.barSize

  function open() {
    if (!opened) {
      opened = true
      Qt.callLater(root.open)
      return
    }
    if (panelLoader.item) {
      root.injectPanel()
      panelLoader.item.open()
    }
  }
  function close() {
    if (panelLoader.item) panelLoader.item.close()
    opened = false
  }
  function toggle() { opened ? close() : open() }
  function applyNow() { if (ready) service.applyNext() }

  function injectPanel() {
    root.resolveService()
    var target = panelLoader.item
    if (!target) return
    target.bar = root.bar
    target.anchorItem = button
    target.hostWidget = root
    target.service = root.service
  }

  onBarChanged: { root.resolveService(); root.injectPanel() }
  onServiceChanged: injectPanel()

  Timer {
    interval: 200
    running: root.service === null
    repeat: true
    onTriggered: root.resolveService()
  }

  Component.onCompleted: root.resolveService()

  Loader {
    id: panelLoader
    active: root.opened
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  IpcHandler {
    target: root.moduleName

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function applyNow(): void { root.applyNow() }
    function next(): void { root.applyNow() }
    function enable(): void { if (root.ready) root.service.setEnabled(true) }
    function disable(): void { if (root.ready) root.service.setEnabled(false) }
    function status(): string {
      if (!root.ready) return "service unavailable"
      return "enabled=" + root.service.enabled
        + " theme=" + root.service.currentThemeDisplay
        + " count=" + root.service.catalogPaths.length
        + " current=\"" + root.service.currentWallpaperDisplay() + "\""
        + " next=\"" + root.service.nextText() + "\""
        + (root.service.lastError ? " error=\"" + root.service.lastError + "\"" : "")
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰉊"
    dimmed: !root.ready || !root.service.enabled
    active: root.showError
    tooltipText: !root.ready ? strings.t("wallpaper.unavailable")
      : (root.service.enabled ? root.service.nextText() : strings.t("wallpaper.isOff"))
    onPressed: function(code) {
      if (code === Qt.MiddleButton) root.applyNow()
      else root.toggle()
    }
  }
}
