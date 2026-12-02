import pathlib
import subprocess
import tempfile
import unittest

HELPER = pathlib.Path(__file__).resolve().parents[1] / "hotspot/src/omarchy-hotspot-helper"
SOURCE = HELPER.read_text().split("# The passwordless pkexec polkit rule")[0]

class ConfigTests(unittest.TestCase):
    def test_default_ssid_can_be_rendered_on_fresh_and_older_installs(self):
        for old_default in ("", "OmarchyHotspot\n"):
            with self.subTest(old_default=old_default), tempfile.TemporaryDirectory() as tmp:
                script = SOURCE + r'''
STATE_DIR="$1"
RUN_DIR="$1/run"
PASS_FILE="$1/password"
SSID_FILE="$1/ssid"
AP_CONF="$RUN_DIR/hostapd.conf"
printf '%s' "$2" >"$SSID_FILE"
printf '%s' "safe_password" >"$PASS_FILE"
protect_passfile() { :; }
station_channel() { echo 1; }
station_width() { echo 20; }
ensure_state
write_hostapd_conf
'''
                subprocess.run(["bash", "-c", script, "test", tmp, old_default], check=True)
                self.assertIn("ssid=OmarchyHotspot\n", (pathlib.Path(tmp) / "run/hostapd.conf").read_text())

    def test_startup_failure_runs_cleanup(self):
        script = SOURCE + r'''
ensure_state() { :; }
station_channel_allows_ap() { :; }
ensure_vif() { :; }
write_hostapd_conf() { return 42; }
stop_ap() { printf 'cleaned up'; }
start_ap
'''
        result = subprocess.run(["bash", "-c", script], capture_output=True, text=True)
        self.assertEqual(result.returncode, 42)
        self.assertEqual(result.stdout, "cleaned up")

    def test_status_without_uplink_or_channel_stays_on(self):
        script = SOURCE + r'''
hotspot_on() { :; }
iw() { return 1; }
uplink_iface() { :; }
ap_ssid() { echo "My Hotspot"; }
status_text
'''
        result = subprocess.run(["bash", "-c", script], capture_output=True, text=True, check=True)
        self.assertEqual(result.stdout, "on My Hotspot - 0 0\n")

    def test_hotspot_forwarding_is_restored(self):
        script = SOURCE + r'''
FORWARDING_STATE="$1/restore-ip-forward"
forwarding_file="$1/ip-forward"
dns_failure="$3"
printf '%s\n' "$2" >"$forwarding_file"
ensure_state() { :; }
station_channel_allows_ap() { :; }
ensure_vif() { :; }
write_hostapd_conf() { :; }
restore_station_band() { :; }
ip() { :; }
iw() { :; }
iptables() { :; }
sleep() { :; }
systemctl() { :; }
systemd-run() {
  [[ "$*" != *omarchy-hotspot-dns* ]] || return "$dns_failure"
}
sysctl() {
  case "$*" in
    "-n net.ipv4.ip_forward") cat "$forwarding_file" ;;
    "-q -w net.ipv4.ip_forward=1") printf '1\n' >"$forwarding_file" ;;
    "-q -w net.ipv4.ip_forward=0") printf '0\n' >"$forwarding_file" ;;
    *) return 99 ;;
  esac
}
trap 'cat "$forwarding_file"' EXIT
start_ap
test "$(cat "$forwarding_file")" = 1
stop_ap
'''
        for initial in (0, 1):
            for dns_failure in (0, 42):
                with self.subTest(initial=initial, dns_failure=dns_failure), tempfile.TemporaryDirectory() as tmp:
                    result = subprocess.run(
                        ["bash", "-c", script, "test", tmp, str(initial), str(dns_failure)],
                        capture_output=True, text=True,
                    )
                    self.assertEqual(result.returncode, dns_failure, result.stderr)
                    self.assertEqual(result.stdout, f"{initial}\n")
                    self.assertFalse((pathlib.Path(tmp) / "restore-ip-forward").exists())

    def render(self, ssid, password):
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp)
            (root / "ssid").write_bytes(ssid)
            (root / "password").write_bytes(password)
            script = SOURCE + r'''
SSID_FILE="$1/ssid"
PASS_FILE="$1/password"
AP_CONF="$1/hostapd.conf"
station_channel() { echo 1; }
station_width() { echo 20; }
write_hostapd_conf
'''
            result = subprocess.run(["bash", "-c", script, "test", tmp], capture_output=True)
            return result.returncode, (root / "hostapd.conf").read_text() if (root / "hostapd.conf").exists() else ""

    def test_valid(self):
        code, config = self.render(b"My WiFi", b"safe_password")
        self.assertEqual(code, 0)
        self.assertIn("ssid=My WiFi\n", config)
        self.assertIn("wpa_passphrase=safe_password\n", config)

    def test_direct_file_injection_rejected(self):
        for value in [b"name\nwps_state=2", b"name\r", b"name\n", b"x" * 35]:
            with self.subTest(value=value):
                code, config = self.render(value, b"safe_password")
                self.assertNotEqual(code, 0)
                self.assertEqual(config, "")
        for value in [b"password\nwps_state=2", b"password\n", b"short", b"x" * 66]:
            with self.subTest(value=value):
                code, config = self.render(b"My WiFi", value)
                self.assertNotEqual(code, 0)
                self.assertEqual(config, "")

if __name__ == "__main__":
    unittest.main()
