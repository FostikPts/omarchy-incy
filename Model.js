// Pure helpers for the INCY bar widget. The status payload comes from
// bin/incy-status and contains no secrets (no uuid, password or keys).

var GLYPH_OFF = "\udb82\udd9d"    // md-shield-off
var GLYPH_WAIT = "\udb81\udc98"   // md-shield
var GLYPH_ON = "\udb81\udd65"     // md-shield-check

function emptyStatus() {
  return {
    installed: false,
    appRunning: false,
    connected: false,
    state: "unknown",
    interface: "",
    tunnelMode: "",
    xrayPid: 0,
    server: {},
    subscription: {},
    version: "",
    error: ""
  }
}

function parseStatus(raw) {
  var status = emptyStatus()
  var data = null
  try {
    data = JSON.parse(String(raw || ""))
  } catch (e) {
    data = null
  }
  if (!data || typeof data !== "object") return status

  status.installed = data.installed !== false
  status.appRunning = data.appRunning === true
  status.connected = data.connected === true
  status.state = String(data.state || (status.connected ? "connected" : "disconnected"))
  status.interface = String(data.interface || "")
  status.tunnelMode = String(data.tunnelMode || "")
  status.xrayPid = Number(data.xrayPid || 0)
  status.server = (data.server && typeof data.server === "object") ? data.server : {}
  status.subscription = (data.subscription && typeof data.subscription === "object") ? data.subscription : {}
  status.version = String(data.version || "")
  status.error = String(data.error || "")
  return status
}

function barGlyph(status) {
  if (!status || status.installed === false) return GLYPH_OFF
  if (status.connected === true) return GLYPH_ON
  if (status.state === "connecting") return GLYPH_WAIT
  return GLYPH_OFF
}

function stateLabel(status, strings) {
  if (!status || status.installed === false) return strings.t("state.missing")
  if (status.connected === true) return strings.t("state.connected")
  if (status.state === "connecting") return strings.t("state.connecting")
  if (status.state === "unknown") return strings.t("state.unknown")
  return strings.t("state.disconnected")
}

function serverName(status) {
  if (!status || !status.server) return ""
  return String(status.server.name || "")
}

function tooltip(status, strings, windowUp) {
  if (!status.installed) return "INCY · " + strings.t("state.missing")
  var label = stateLabel(status, strings)
  var name = serverName(status)
  var line = name !== "" ? "INCY · " + label + " · " + name : "INCY · " + label
  return line + " · " + strings.t(windowUp ? "tip.hide" : "tip.show")
}
