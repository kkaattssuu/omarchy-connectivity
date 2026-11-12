import pathlib
import subprocess
import tempfile
import unittest

HELPER = pathlib.Path(__file__).resolve().parents[1] / "hotspot/src/omarchy-hotspot-helper"
SOURCE = HELPER.read_text().split("# The passwordless pkexec polkit rule")[0]

class ConfigTests(unittest.TestCase):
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
