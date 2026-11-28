// Legacy helper output has an unquoted SSID. Parse fixed fields from the
// right so names containing spaces are preserved in both views.
function parseHotspot(raw) {
  var text = String(raw || "").trim()
  var off = /^off (.+)$/.exec(text)
  if (off) return { state: "off", ssid: off[1], uplink: "", channel: "", clients: "0" }
  var on = /^on (.+) (\S+) (\d+) (\d+)$/.exec(text)
  if (!on) return null
  return { state: "on", ssid: on[1], uplink: on[2] === "-" ? "" : on[2],
    channel: on[3] === "0" ? "" : on[3], clients: on[4] }
}

function parseQrMatrix(raw) {
  var rows = String(raw || "").trim().split(/\r?\n/)
  if (rows[0].indexOf("meta\t") === 0) rows.shift()
  var size = rows.length
  // A version 40 QR code is 177 modules plus a four-module margin on each side.
  if (size < 21 || size > 185) return []
  for (var i = 0; i < size; i++) {
    if (rows[i].length !== size || !/^[01]+$/.test(rows[i])) return []
  }
  return rows
}

if (typeof module !== "undefined") module.exports = { parseHotspot: parseHotspot, parseQrMatrix: parseQrMatrix }
