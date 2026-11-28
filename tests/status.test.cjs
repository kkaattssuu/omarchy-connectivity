const assert = require('node:assert/strict');
const { parseHotspot, parseQrMatrix } = require('../Status.js');

assert.deepEqual(parseHotspot('off My Home Hotspot\n'), {
  state: 'off', ssid: 'My Home Hotspot', uplink: '', channel: '', clients: '0'
});
assert.deepEqual(parseHotspot('on My Home Hotspot wlan0 6 12\n'), {
  state: 'on', ssid: 'My Home Hotspot', uplink: 'wlan0', channel: '6', clients: '12'
});
assert.deepEqual(parseHotspot('on My Home Hotspot - 0 0\n'), {
  state: 'on', ssid: 'My Home Hotspot', uplink: '', channel: '', clients: '0'
});
assert.equal(parseHotspot('on <img src=x> wlan0 11 0').ssid, '<img src=x>');
for (const raw of ['', 'error', 'on Test wlan0 nope 2', 'on Test', 'off']) {
  assert.equal(parseHotspot(raw), null);
}

const matrix = Array(29).fill('01'.repeat(14) + '0');
assert.deepEqual(parseQrMatrix(`meta\tap0\tWPA\tMy Hotspot\r\n${matrix.join('\r\n')}\r\n`), matrix);
for (const raw of ['', matrix.slice(1).join('\n'), matrix.join('\n').replace('0', 'x'),
  Array(186).fill('0'.repeat(186)).join('\n')]) {
  assert.deepEqual(parseQrMatrix(raw), []);
}
console.log('Hotspot status and QR regression tests passed');
