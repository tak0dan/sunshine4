import json, os, shutil, subprocess, sys, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__)); TOOL = f"{HERE}/../bin/sunshine4"


class Manager(unittest.TestCase):
    def setUp(self):
        self.w = tempfile.mkdtemp(); self.addCleanup(shutil.rmtree, self.w, True)
        os.makedirs(f"{self.w}/config/hypr")
        self.env = dict(os.environ, HOME=self.w, XDG_CONFIG_HOME=f"{self.w}/config", XDG_STATE_HOME=f"{self.w}/state", XDG_DATA_HOME=f"{self.w}/data", XDG_RUNTIME_DIR=self.w)

    def s4(self, *a):
        return subprocess.run([sys.executable, TOOL, *a], capture_output=True, text=True, env=self.env, timeout=60, stdin=subprocess.DEVNULL)

    def read(self, p):
        with open(f"{self.w}/{p}") as f: return f.read()

    def addon(self, name, text, files=("Main.qml",)):
        d = f"{self.w}/src/{name}"; os.makedirs(d)
        with open(f"{d}/addon.toml", "w") as f: f.write(text)
        for n in files:
            with open(f"{d}/{n}", "w") as f: f.write("import QtQuick\nItem {}\n")
        return d

    def test_install_enable_disable_remove(self):
        src = self.addon("hello", 'id="hello"\nname="Hello"\nversion="1"\n')
        self.assertNotEqual(self.s4("install", src).returncode, 0)          # never without consent
        self.assertEqual(self.s4("install", src, "--yes").returncode, 0)
        ids = lambda: [a["id"] for a in json.loads(self.read("state/sunshine4/registry.json"))["addons"]]
        self.assertEqual(ids(), ["desktop", "hello"])
        self.s4("disable", "desktop"); self.assertEqual(ids(), ["hello"])
        self.s4("enable", "desktop"); self.assertEqual(sorted(ids()), ["desktop", "hello"])
        self.s4("remove", "hello"); self.assertEqual(ids(), ["desktop"])
        self.assertNotEqual(self.s4("remove", "desktop").returncode, 0)     # shipped addons stay

    def test_bad_addons_are_refused(self):
        for name, text in (("a", 'id="../x"\nname="X"\nversion="1"\n'), ("b", 'id="b"\nname="B"\nversion="1"\nentry="../../etc/passwd"\n'),
                           ("c", 'id="desktop"\nname="fake"\nversion="9"\n'), ("d", 'name="no id"\n')):
            self.assertNotEqual(self.s4("install", self.addon(name, text), "--yes").returncode, 0, name)

    def test_autostart_adds_one_line_and_removes_it_again(self):
        original = '-- mine\nrequire("custom.general")\n'
        with open(f"{self.w}/config/hypr/hyprland.lua", "w") as f: f.write(original)
        self.assertEqual(self.s4("autostart", "on").returncode, 0); self.s4("autostart", "on")
        text = self.read("config/hypr/hyprland.lua")
        self.assertTrue(text.startswith(original)); self.assertEqual(text.count('require("sunshine4")'), 1)
        self.assertIn("hyprland.start", self.read("config/hypr/sunshine4.lua"))
        self.assertEqual(self.read("config/hypr/hyprland.lua.before-sunshine4"), original)
        if shutil.which("luac"):
            for f in ("hyprland.lua", "sunshine4.lua"):
                self.assertEqual(subprocess.run(["luac", "-p", f"{self.w}/config/hypr/{f}"]).returncode, 0)
        self.s4("autostart", "off")
        self.assertEqual(self.read("config/hypr/hyprland.lua"), original)
        self.assertFalse(os.path.exists(f"{self.w}/config/hypr/sunshine4.lua"))

    def test_autostart_classic_config(self):
        with open(f"{self.w}/config/hypr/hyprland.conf", "w") as f: f.write("monitor=,preferred,auto,1\n")
        self.s4("autostart", "on"); self.assertIn("sunshine4.conf", self.read("config/hypr/hyprland.conf"))
        self.s4("autostart", "off"); self.assertEqual(self.read("config/hypr/hyprland.conf"), "monitor=,preferred,auto,1\n")


if __name__ == "__main__":
    unittest.main()
