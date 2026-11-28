#!/usr/bin/env bash
set -euo pipefail

dir="$(cd -- "$(dirname -- "$0")" && pwd -P)"
if (( EUID == 0 )); then
  echo 'Run this script as the desktop user, not root.' >&2
  exit 1
fi
user="$(id -un)"
if [[ ! "$user" =~ ^[a-z_][a-z0-9_-]*[$]?$ ]]; then
  echo 'Unsupported username; cannot safely create polkit rule.' >&2
  exit 1
fi
echo 'Hotspot setup installs packages, a privileged helper, NetworkManager configuration'
echo "and a passwordless polkit rule for user $user. Conflicting files are not replaced."
read -r -p 'Continue? [y/N] ' answer
[[ "$answer" == [yY] || "$answer" == [yY][eE][sS] ]] || exit 1
sudo -v
staging="$(mktemp -d)"
trap 'rm -rf -- "$staging"' EXIT
sed "s/__USER__/$user/g" "$dir/hotspot/config/50-omarchy-hotspot.rules" > "$staging/rules"
sources=("$dir/hotspot/src/omarchy-hotspot-helper" "$staging/rules" "$dir/hotspot/config/99-unmanaged-ap0.conf")
targets=(/usr/local/bin/omarchy-hotspot-helper /etc/polkit-1/rules.d/50-omarchy-hotspot.rules /etc/NetworkManager/conf.d/99-unmanaged-ap0.conf)
for i in "${!targets[@]}"; do
  target="${targets[i]}"
  if sudo test -L "$target" || { sudo test -e "$target" && ! sudo cmp -s "${sources[i]}" "$target"; }; then
    echo "Conflicting file: $target. No files were changed; resolve the existing installation first." >&2
    exit 1
  fi
done
sudo pacman -S --needed hostapd dnsmasq iw iptables qrencode
sudo install -Dm755 "$dir/hotspot/src/omarchy-hotspot-helper" /usr/local/bin/omarchy-hotspot-helper
sudo install -Dm644 "$dir/hotspot/config/99-unmanaged-ap0.conf" /etc/NetworkManager/conf.d/99-unmanaged-ap0.conf
sudo install -Dm644 "$staging/rules" /etc/polkit-1/rules.d/50-omarchy-hotspot.rules
sudo nmcli general reload
echo 'Hotspot setup complete.'
