#!/usr/bin/env python3
"""menu.sh in a data folder of its own, with a stand-in for Yor's release and for the built companion."""
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent


class Menu(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        root = pathlib.Path(folder.name)
        self.data = root / "data"
        self.entry = self.data / "applications/cra.desktop"
        self.menu = root / "sway/menu.sh"
        companion = self.menu.parent / "target/release/yor-sway"
        companion.parent.mkdir(parents=True)
        shutil.copy(HERE / "menu.sh", self.menu)
        companion.write_text("")
        companion.chmod(0o755)
        release = self.data / "yor-sway/cra/linux"
        (release / "icons").mkdir(parents=True)
        (release / "icons/48.png").write_bytes(b"icon")
        shutil.copy(HERE.parent / "cra.desktop", release / "cra.desktop")

    def run_menu(self, command):
        env = dict(os.environ, XDG_DATA_HOME=str(self.data))
        subprocess.run(["bash", str(self.menu), command], env=env, check=True, capture_output=True)

    def test_offered_as_a_browser_and_for_no_other_file(self):
        self.run_menu("install")
        lines = self.entry.read_text().splitlines()
        types = next(line for line in lines if line.startswith("MimeType=")).removeprefix("MimeType=")
        self.assertEqual(set(types.rstrip(";").split(";")), {
            "text/html", "application/xhtml+xml", "x-scheme-handler/http", "x-scheme-handler/https",
            "x-scheme-handler/about", "x-scheme-handler/unknown", "x-scheme-handler/cra-boost", "x-scheme-handler/ext+container"})
        self.assertIn("Name=Yor", lines)

    def test_xdg_settings_has_no_type_to_add(self):
        self.run_menu("install")
        for entry in (self.entry, HERE.parent / "cra.desktop"):
            types = next(line for line in entry.read_text().splitlines() if line.startswith("MimeType="))
            for name in ("text/html", *(f"x-scheme-handler/{s}" for s in ("http", "https", "about", "unknown"))):
                self.assertIn(name, types.removeprefix("MimeType=").split(";"), entry)

    def test_uninstall_removes_what_install_wrote(self):
        self.run_menu("install")
        self.run_menu("uninstall")
        self.assertFalse(self.entry.exists())
        self.assertFalse((self.data / "icons/hicolor/48x48/apps/cra.png").exists())


if __name__ == "__main__":
    unittest.main()
