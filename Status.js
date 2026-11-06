// Legacy helper output has an unquoted SSID. Parse fixed fields from the
// right so names containing spaces are preserved in both views.
function parseHotspot(raw) {
  var text = String(raw || "").trim()
  var off = /^off (.+)$/.exec(text)
  if (off) return { state: "off", ssid: off[1], uplink: "", channel: "", clients: "0" }
  var on = /^on (.+) (\S+) (\d+) (\d+)$/.exec(text)
  if (!on) return null
  return { state: "on", ssid: on[1], uplink: on[2], channel: on[3], clients: on[4] }
}

if (typeof module !== "undefined") module.exports = { parseHotspot: parseHotspot }
