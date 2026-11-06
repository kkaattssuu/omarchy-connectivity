const assert = require('node:assert/strict');
const { parseHotspot } = require('../Status.js');

assert.deepEqual(parseHotspot('off My Home Hotspot\n'), {
  state: 'off', ssid: 'My Home Hotspot', uplink: '', channel: '', clients: '0'
});
assert.deepEqual(parseHotspot('on My Home Hotspot wlan0 6 12\n'), {
  state: 'on', ssid: 'My Home Hotspot', uplink: 'wlan0', channel: '6', clients: '12'
});
assert.equal(parseHotspot('on <img src=x> wlan0 11 0').ssid, '<img src=x>');
for (const raw of ['', 'error', 'on Test wlan0 nope 2', 'on Test', 'off']) {
  assert.equal(parseHotspot(raw), null);
}
console.log('Hotspot status regression tests passed');
