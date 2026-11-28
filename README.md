# Connectivity

One Omarchy bar widget for Wi-Fi, Bluetooth and hotspot controls. Wi-Fi and Bluetooth detail panels are bundled and require compatible Omarchy commands. The hotspot panel and helper are bundled; the separate Omarchy Hotspot plugin is not required.

## Installation

```sh
omarchy plugin add https://github.com/kkaattssuu/omarchy-connectivity --enable
```

Remove with `omarchy plugin remove osean.connectivity`. The optional system hotspot setup must be removed separately; see the setup details below. Hotspot support additionally requires a one-time system setup, run in a terminal from the installed plugin directory:

```sh
cd ~/.config/omarchy/plugins/osean.connectivity
./setup-hotspot.sh
```

This requests sudo and installs `hostapd`, `dnsmasq`, `iw`, `iptables`, and `qrencode` if needed. It installs a root-owned helper, a NetworkManager exemption for the `ap0` interface, and a polkit rule allowing the installing user to run that helper without a password. The helper changes network interfaces, firewall rules and IP forwarding. Review `hotspot/src/omarchy-hotspot-helper` and `hotspot/config/` before running setup. Existing hotspot system files are not overwritten; remove or manage conflicting installations separately.

Your wireless driver must support concurrent managed and AP interfaces; check `iw list` under valid interface combinations. Hotspot operation is hardware-dependent. NetworkManager, polkit and systemd are required. Setup is separate because a user-installed plugin cannot safely install system services or change privileged configuration on its own.

## Stability and verification

The setup script can be rerun when existing system files match the bundled versions. It stops before changing files if an existing installation differs. The combined popup displays failed operations and panel loading errors. Pausing over the bar icon checks hotspot status once; the popup refreshes it while open. The hotspot detail panel stops polling when closed and watches the password file while open and broadcasting. Bluetooth power operations have a 15-second deadline.

Developer checks (Node.js is only needed for tests):

```sh
node tests/status.test.cjs
bash -n setup-hotspot.sh hotspot/src/omarchy-hotspot-helper hotspot/plugin/qr.sh
omarchy plugin validate .
```

The plugin relies on Omarchy's internal panel APIs. Test against your target Omarchy version before distributing it. Hardware hotspot operation and privileged installation require testing on the target machine; validation alone does not test them.

## Credits

Hotspot code is included from [Omarchy Hotspot](https://github.com/shivamnarkar47/omarchy-hotspot) by Shivam Narkar, under the MIT license; see `hotspot/LICENSE`.

Bundled network and Bluetooth panels derive from Omarchy, copyright David Heinemeier Hansson, MIT; see [LICENSE.omarchy](LICENSE.omarchy).

Hotspot configuration rendering validates bounded SSID and password snapshots, including direct edits to persistent state. Existing hotspot setups need the updated root-owned helper for startup cleanup and status fixes. The setup script stops if an older helper differs; review and replace the installed helper through a privileged terminal.
