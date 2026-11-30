"""Exercise backup and replacement safety without using Finder or real Igor files."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts" / "install_igor_alias.sh"
SOURCE = ROOT / "Macro_VersaProbe.ipf"
VERSION = next(line.split()[4].removeprefix("v")
               for line in SOURCE.read_text().splitlines()
               if line.startswith("// Macro versa Probe v"))
CURRENT = "Macro_VersaProbe_v" + VERSION.replace(".", "_") + ".ipf"


class InstallerTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="ups-leips-alias-test-")
        self.addCleanup(self.temp.cleanup)
        base = Path(self.temp.name).resolve()
        self.dest = base / "Igor Procedures 日本語"
        self.dest.mkdir()
        self.backups = base / "ups-leips-igor-backups"
        self.bin_dir = base / "bin"
        self.bin_dir.mkdir()
        self.stub("uname", "#!/bin/bash\nprintf 'Darwin\\n'\n")
        self.stub(
            "osascript",
            "#!/bin/bash\ncat >/dev/null\n"
            'if [[ "${ULI_TEST_FAIL:-0}" == 1 ]]; then exit 1; fi\n'
            'if [[ "${ULI_TEST_NO_ALIAS:-0}" == 1 ]]; then exit 0; fi\n'
            'printf new-alias > "$3/$4"\n',
        )
        self.env = os.environ.copy()
        self.env["PATH"] = str(self.bin_dir) + os.pathsep + self.env["PATH"]
        self.env["ULI_IGOR_PROCEDURES_DIR"] = str(self.dest)

    def stub(self, name, text):
        path = self.bin_dir / name
        path.write_text(text)
        path.chmod(0o755)

    def invoke(self):
        return subprocess.run(["/bin/bash", str(SCRIPT)], env=self.env,
                              capture_output=True, text=True)

    def assert_no_temp_alias(self):
        self.assertEqual(list(self.dest.glob(".ups-leips-alias.*")), [])

    def assert_success(self, result):
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, "")
        self.assertIn("バージョン: " + VERSION + "\n", result.stdout)
        self.assertIn("エイリアス: " + str(self.dest / CURRENT) + "\n", result.stdout)
        self.assertIn("参照先: " + str(SOURCE) + "\n", result.stdout)

    def test_clean_install_and_reinstall(self):
        result = self.invoke()
        self.assert_success(result)
        self.assertEqual((self.dest / CURRENT).read_text(), "new-alias")
        self.assertFalse(self.backups.exists())
        self.assert_no_temp_alias()
        result = self.invoke()
        self.assert_success(result)
        self.assertEqual(len(list(self.backups.glob("*/" + CURRENT))), 1)
        self.assert_no_temp_alias()

    def test_preserves_originals_in_backups_and_removes_only_duplicates(self):
        originals = {
            CURRENT: "original source",
            "Macro_VersaProbe_v8_3_7.ipf": "old source",
            "Macro_VersaProbe.ipf": "unversioned source",
        }
        for name, content in originals.items():
            (self.dest / name).write_text(content)
        broken = self.dest / "Macro_VersaProbe_v1_0_0.ipf"
        broken.symlink_to("missing-target")
        unrelated = ["Macro_VersaProbe_notes.ipf", "CVAnalyzer_v_0_2_0.ipf"]
        for name in unrelated:
            (self.dest / name).write_text("keep")
        result = self.invoke()
        self.assert_success(result)
        backup_dir, = self.backups.iterdir()
        for name, content in originals.items():
            self.assertEqual((backup_dir / name).read_text(), content)
            if name != CURRENT:
                self.assertFalse((self.dest / name).exists())
        self.assertEqual(os.readlink(backup_dir / broken.name), "missing-target")
        self.assertFalse(broken.is_symlink())
        for name in unrelated:
            self.assertEqual((self.dest / name).read_text(), "keep")
        self.assertEqual((self.dest / CURRENT).read_text(), "new-alias")
        self.assert_no_temp_alias()

    def test_finder_failure_preserves_original(self):
        original = self.dest / CURRENT
        original.write_text("original")
        self.env["ULI_TEST_FAIL"] = "1"
        self.assertNotEqual(self.invoke().returncode, 0)
        self.assertEqual(original.read_text(), "original")
        self.assertFalse(self.backups.exists())
        self.assert_no_temp_alias()

    def test_backup_failure_preserves_all_originals(self):
        originals = [CURRENT, "Macro_VersaProbe.ipf", "Macro_VersaProbe_v1_0_0.ipf"]
        for name in originals:
            (self.dest / name).write_text("original " + name)
        self.stub("cp", "#!/bin/bash\nexit 1\n")
        self.assertNotEqual(self.invoke().returncode, 0)
        for name in originals:
            self.assertEqual((self.dest / name).read_text(), "original " + name)
        self.assert_no_temp_alias()

    def test_backup_directory_failure_preserves_original(self):
        original = self.dest / CURRENT
        original.write_text("original")
        self.backups.write_text("existing unrelated file")
        self.assertNotEqual(self.invoke().returncode, 0)
        self.assertEqual(original.read_text(), "original")
        self.assertEqual(self.backups.read_text(), "existing unrelated file")
        self.assert_no_temp_alias()

    def test_finder_success_without_alias_preserves_original(self):
        original = self.dest / CURRENT
        original.write_text("original")
        self.env["ULI_TEST_NO_ALIAS"] = "1"
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("作成したエイリアスを確認できません", result.stderr)
        self.assertEqual(original.read_text(), "original")
        self.assertFalse(self.backups.exists())
        self.assert_no_temp_alias()

    def test_move_failure_preserves_all_originals_and_backups(self):
        originals = [CURRENT, "Macro_VersaProbe.ipf", "Macro_VersaProbe_v1_0_0.ipf"]
        for name in originals:
            (self.dest / name).write_text("original " + name)
        self.stub("mv", "#!/bin/bash\nexit 1\n")
        self.assertNotEqual(self.invoke().returncode, 0)
        backup_dir, = self.backups.iterdir()
        for name in originals:
            self.assertEqual((self.dest / name).read_text(), "original " + name)
            self.assertEqual((backup_dir / name).read_text(), "original " + name)
        self.assert_no_temp_alias()

    def test_missing_destination_and_matching_directories_are_rejected(self):
        self.env["ULI_IGOR_PROCEDURES_DIR"] = str(self.dest / "missing")
        self.assertNotEqual(self.invoke().returncode, 0)
        self.env["ULI_IGOR_PROCEDURES_DIR"] = str(self.dest)
        for name in [CURRENT, "Macro_VersaProbe.ipf", "Macro_VersaProbe_v1_0_0.ipf"]:
            folder = self.dest / name
            folder.mkdir()
            self.assertNotEqual(self.invoke().returncode, 0)
            self.assertTrue(folder.is_dir())
            folder.rmdir()
        self.assert_no_temp_alias()

    def test_repository_cannot_be_destination(self):
        self.env["ULI_IGOR_PROCEDURES_DIR"] = str(ROOT)
        self.assertNotEqual(self.invoke().returncode, 0)

    def test_current_destination_symlink_to_directory_is_rejected(self):
        target = Path(self.temp.name) / "unrelated directory"
        target.mkdir()
        sentinel = target / "keep.txt"
        sentinel.write_text("keep")
        current = self.dest / CURRENT
        current.symlink_to(target, target_is_directory=True)
        old_source = self.dest / "Macro_VersaProbe_v8_3_7.ipf"
        old_source.write_text("old source")

        result = self.invoke()

        self.assertNotEqual(result.returncode, 0)
        self.assertTrue(current.is_symlink())
        self.assertEqual(os.readlink(current), str(target))
        self.assertTrue(target.is_dir())
        self.assertEqual(list(target.iterdir()), [sentinel])
        self.assertEqual(sentinel.read_text(), "keep")
        self.assertEqual(old_source.read_text(), "old source")
        self.assertFalse(self.backups.exists())
        self.assert_no_temp_alias()


if __name__ == "__main__":
    unittest.main()
