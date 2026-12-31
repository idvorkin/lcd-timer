"""What `just ota` and `just test-release` answer BugKit's build watcher, which offers a build by it (story 016; bug-kit
story 108). Run by `just test`, after `swift test` has fetched the BugKit checkout.

The real justfile and script in a scratch checkout. The recipes they call are a stand-in `just`: nothing is built or
signed.
"""

import importlib.util
import os
import plistlib
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
KIT = REPO / ".build/checkouts/bug-kit"
JUST = shutil.which("just")

# `app` leaves a bundle stamped with the commit, as the real one does. Each recipe ends with the next exit code that
# `$HOME/<recipe>` lists, and passes when it lists none.
STAND_IN = """#!/bin/bash
recipe=${@: -1}
echo "$recipe" >> "$HOME/ran"
if [ "$recipe" = app ]; then
  mkdir -p "build/LCD Timer.app/Contents"
  sed "s/COMMIT/$(git rev-parse HEAD)/" "$HOME/Info.plist" > "build/LCD Timer.app/Contents/Info.plist"
fi
code=$(head -1 "$HOME/$recipe" 2>/dev/null)
[ -z "$code" ] || sed -i '' 1d "$HOME/$recipe"
exit "${code:-0}"
"""


class ReleaseRecipes(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.home = Path(scratch.name).resolve()
        self.checkout = self.home / "lcd-timer"
        (self.checkout / ".build/checkouts").mkdir(parents=True)
        (self.checkout / ".build/checkouts/bug-kit").symlink_to(KIT)
        (self.checkout / "scripts").mkdir()
        files = ("justfile", ".gitignore", "scripts/test-release.sh")
        for file in files:
            shutil.copy(REPO / file, self.checkout / file)
        info = plistlib.loads((REPO / "Support/Info.plist").read_bytes()) | {"BugKitCommit": "COMMIT"}
        (self.home / "Info.plist").write_bytes(plistlib.dumps(info))
        (self.home / "bin").mkdir()
        (self.home / "bin/just").write_text(STAND_IN)
        (self.home / "bin/just").chmod(0o755)
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "OTA_", "TEST_RELEASE", "BUG_KIT"))}
        self.env.update(HOME=str(self.home), PATH=f"{self.home / 'bin'}:{os.environ['PATH']}")
        self.git("init", "-q", "-b", "main")
        self.git("add", "--", *files)
        self.git("-c", "user.name=t", "-c", "user.email=t@example.com", "commit", "-qm", "feat: start")
        self.commit = self.git("rev-parse", "HEAD").strip()

    def git(self, *args):
        return subprocess.run(
            ["git", *args], cwd=self.checkout, env=self.env, check=True, capture_output=True, text=True
        ).stdout

    def run_recipe(self, recipe, **env):
        done = subprocess.run(
            [JUST, recipe], cwd=self.checkout, env=self.env | env, text=True, timeout=60,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        )
        return done.returncode, done.stdout

    def ends(self, recipe, *codes):
        (self.home / recipe).write_text("".join(f"{code}\n" for code in codes))

    def round(self):
        """(exit code, the notes that say something failed or was shaky)."""
        notes = self.home / "notes"
        code, _ = self.run_recipe("test-release", TEST_RELEASE_NOTES=str(notes))
        return code, [line for line in notes.read_text().splitlines() if not line.startswith("skipped: ")]

    def ran(self):
        return (self.home / "ran").read_text().split()

    def test_the_watcher_takes_the_package_of_a_build_of_main(self):
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        code, out = self.run_recipe("ota")
        self.assertEqual(code, 0, out)
        spec = importlib.util.spec_from_file_location("test_rounds", KIT / "scripts/test-rounds.py")
        watcher = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(watcher)
        log = self.home / "ota.log"
        log.write_text(out)
        [package] = watcher.packages(log, str(self.checkout), self.commit)
        self.assertEqual(package["file"], f"lcd-timer-{self.commit[:8]}.zip")
        self.assertEqual(package["bundle"], "com.idvorkin.lcdtimer")

    def test_a_new_build_preserves_the_package_for_an_upload_retry(self):
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        code, out = self.run_recipe("ota")
        self.assertEqual(code, 0, out)
        first = Path(out.strip().split(" at ")[-1])
        original = first.read_bytes()

        self.git("-c", "user.name=t", "-c", "user.email=t@example.com", "commit", "--allow-empty", "-qm", "feat: next")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        code, out = self.run_recipe("ota")
        self.assertEqual(code, 0, out)
        second = Path(out.strip().split(" at ")[-1])
        self.assertNotEqual(first, second)
        self.assertTrue(second.is_file())
        self.assertEqual(first.read_bytes(), original)

    def test_a_branchs_package_never_passes_for_mains(self):
        code, out = self.run_recipe("ota")
        self.assertEqual(code, 0, out)
        self.assertIn(f"ota-package: lcd-timer-{self.commit[:8]}-branch.zip at ", out)

    def test_no_package_from_a_checkout_with_changes_of_its_own(self):
        (self.checkout / "New.swift").write_text("")
        code, out = self.run_recipe("ota")
        self.assertEqual(code, 65, out)
        self.assertNotIn("ota-package:", out)

    def test_a_busy_signing_lock_is_a_wait_not_a_failure(self):
        self.ends("app", 75)
        code, out = self.run_recipe("ota")
        self.assertEqual(code, 75, out)
        self.assertNotIn("ota-package:", out)

    def test_a_round_whose_parts_pass_offers_the_build(self):
        self.assertEqual(self.round(), (0, []))
        self.assertEqual(self.ran(), ["test", "snapshots"])

    def test_a_part_that_fails_twice_refuses_the_build(self):
        self.ends("test", 1, 1)
        self.assertEqual(self.round(), (1, ["failed: host tests"]))

    def test_a_part_that_passes_the_second_time_is_only_named(self):
        self.ends("snapshots", 1)
        self.assertEqual(self.round(), (0, ["flaky: the app builds and draws every face"]))

    def test_a_busy_mac_decides_nothing(self):
        self.ends("snapshots", 75)
        self.assertEqual(self.round(), (75, []))

    def test_a_busy_mac_does_not_undo_a_failure(self):
        self.ends("test", 1, 1)
        self.ends("snapshots", 75)
        self.assertEqual(self.round(), (1, ["failed: host tests"]))


if __name__ == "__main__":
    unittest.main()
