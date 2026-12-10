import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// INCY: the bar button for the real INCY app.
//
// There is no separate status panel here. Clicking the shield shows the actual
// INCY window as a small floating popup near the bar; clicking it again hides
// it back to the tray. The window is pinned across workspaces and placed in
// ~/.config/hypr/windows.lua, so the popup follows the user.
//
// The status script is read-only. This widget never connects to the VPN and
// never sends incy://connect or incy://toggle.
BarWidget {
  id: root

  moduleName: "admin.incy"

  readonly property string statusPath: String(Qt.resolvedUrl("bin/incy-status")).replace("file://", "")
  readonly property string incyBin: "/usr/bin/incy"

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.6)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  property var status: Model.emptyStatus()
  property bool windowUp: false
  property bool windowActive: false
  property bool pendingToggle: false
  property int focusTries: 0

  readonly property bool connected: status.connected === true

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function refreshStatus() {
    if (!statusProc.running) statusProc.running = true
  }

  function refreshWindow() {
    if (!clientsProc.running) clientsProc.running = true
  }

  function applyStatus(raw) {
    root.status = Model.parseStatus(raw)
  }

  // Read hyprctl clients once and report whether the INCY window exists and
  // whether it currently has focus. Kept separate so the toggle probe can use
  // the same parsing as the periodic poll.
  function readWindow(raw) {
    var info = { up: false, active: false }
    var list = null
    try {
      list = JSON.parse(String(raw || "[]"))
    } catch (e) {
      list = null
    }
    if (!Array.isArray(list)) return info

    for (var i = 0; i < list.length; i++) {
      var client = list[i]
      if (!client) continue
      var title = String(client.title || "")
      var klass = String(client.class || "")
      var isIncy = title === "INCY"
        || (title.indexOf("INCY") !== -1 && klass === "java-lang-Thread")
      if (!isIncy) continue
      info.up = true
      info.active = Number(client.focusHistoryID) === 0
      break
    }
    return info
  }

  function applyClients(raw) {
    var info = readWindow(raw)
    root.windowUp = info.up
    root.windowActive = info.up && info.active

    // Stop nudging focus as soon as the window is already active.
    if (root.windowActive && focusRetry.running) {
      root.focusTries = 0
      focusRetry.stop()
    }
  }

  function showWindow() {
    Quickshell.execDetached([root.incyBin])
    root.focusTries = 6
    focusRetry.restart()
    settleTimer.restart()
  }

  function hideWindow() {
    if (!hideProc.running) hideProc.running = true
    // Optimistic: the window is disappearing; don't wait for the next poll
    // before the button reacts.
    root.windowUp = false
    root.windowActive = false
    settleTimer.restart()
  }

  function toggleWindow() {
    // Probe the live window list before deciding. Clicking the shield is a
    // simple on/off: an open window hides, a missing one opens. Focus does not
    // decide this, because a fullscreen game can hold focus while the popup is
    // still on screen.
    if (toggleProbe.running) return
    root.pendingToggle = true
    toggleProbe.running = true
  }

  function decideToggle(up, active) {
    if (up) hideWindow()
    else showWindow()
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Component.onCompleted: {
    refreshStatus()
    refreshWindow()
  }

  Timer {
    interval: 10000
    repeat: true
    running: true
    onTriggered: root.refreshStatus()
  }

  Timer {
    interval: 2000
    repeat: true
    running: true
    onTriggered: root.refreshWindow()
  }

  // A single delayed re-read after show/hide, so the button state catches up
  // without waiting for the 2s poll.
  Timer {
    id: settleTimer
    interval: 600
    repeat: false
    onTriggered: root.refreshWindow()
  }

  Timer {
    id: focusRetry
    interval: 700
    repeat: true
    onTriggered: {
      if (root.focusTries <= 0) {
        focusRetry.stop()
        return
      }
      root.focusTries -= 1
      if (!root.windowActive && !focusProc.running) {
        focusProc.running = true
        root.refreshWindow()
      }
    }
  }

  Process {
    id: statusProc
    command: [root.statusPath]
    stdout: StdioCollector {
      id: statusOut
      waitForEnd: true
      onStreamFinished: root.applyStatus(statusOut.text)
    }
  }

  Process {
    id: clientsProc
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      id: clientsOut
      waitForEnd: true
      onStreamFinished: root.applyClients(clientsOut.text)
    }
  }

  // A one-shot probe for a click. It answers against the live list instead of
  // the cached poll state, so a click after focusing INCY hides it right away.
  Process {
    id: toggleProbe
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      id: toggleProbeOut
      waitForEnd: true
      onStreamFinished: {
        if (!root.pendingToggle) return
        root.pendingToggle = false
        var info = root.readWindow(toggleProbeOut.text)
        root.windowUp = info.up
        root.windowActive = info.up && info.active
        root.decideToggle(info.up, info.active)
      }
    }
  }

  Process {
    id: focusProc
    command: ["hyprctl", "dispatch", "hl.dsp.focus({ window = \"title:INCY\" })"]
    stdout: StdioCollector { waitForEnd: true }
    stderr: StdioCollector { waitForEnd: true }
  }

  Process {
    id: hideProc
    command: ["hyprctl", "dispatch", "hl.dsp.window.close({ window = \"title:INCY\" })"]
    stdout: StdioCollector { waitForEnd: true }
    stderr: StdioCollector { waitForEnd: true }
    onExited: root.refreshWindow()
  }

  IpcHandler {
    target: "admin.incy"

    function toggle() { root.toggleWindow() }
    function open() { root.showWindow() }
    function show() { root.showWindow() }
    function hide() { root.hideWindow() }
    function close() { root.hideWindow() }
    function refresh() { root.refreshStatus(); root.refreshWindow() }
    function state(): string {
      var payload = JSON.parse(JSON.stringify(root.status))
      payload.windowUp = root.windowUp
      payload.windowActive = root.windowActive
      return JSON.stringify(payload)
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: Model.barGlyph(root.status)
    active: root.connected
    activeColor: Commons.Color.accent
    dimmed: !root.connected
    tooltipText: Model.tooltip(root.status, strings, root.windowUp)
    onPressed: function(b) { root.toggleWindow() }
  }
}
