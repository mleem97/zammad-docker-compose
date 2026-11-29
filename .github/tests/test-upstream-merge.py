#!/usr/bin/env python3
"""Exercise the actual merge script on disposable Git histories."""
import pathlib
import subprocess
import sys
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts" / "merge-compose-versions.py"
BASE = """image: ${VERSION:-7.2.3-0015}
image: ${ELASTICSEARCH_VERSION:-9.5.5}
image: ${MEMCACHE_VERSION:-1.6.45-alpine}
image: ${POSTGRES_VERSION:-17.12-alpine}
image: ${REDIS_VERSION:-8.10.3-alpine}
# section one
# section two
# section three
setting: base
# section four
# section five
# section six
local: base
"""

class MergePolicy(unittest.TestCase):
    def run_case(self, ours, upstream, success):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory)
            compose = root / "docker-compose.yml"

            def git(*args):
                return subprocess.check_output(["git", *args], cwd=root, text=True).strip()

            git("init", "-q", "-b", "main")
            git("config", "user.name", "CI")
            git("config", "user.email", "ci@example.invalid")

            def commit(text):
                compose.write_text(text, encoding="utf-8")
                git("add", "docker-compose.yml")
                git("commit", "--allow-empty", "-qm", "fixture")
                return git("rev-parse", "HEAD")

            base = commit(BASE)
            ours_sha = commit(ours)
            git("switch", "-qc", "upstream", base)
            upstream_sha = commit(upstream)
            result = subprocess.run(
                [sys.executable, str(SCRIPT), ours_sha, upstream_sha],
                cwd=root, capture_output=True, text=True, check=False,
            )
            self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
            return compose.read_text(encoding="utf-8")

    def test_preserves_pin_and_integrates_nonconflicting_changes(self):
        digest = "sha256:" + "a" * 64
        ours = BASE.replace("7.2.3-0015", "7.2.4-0001@" + digest).replace("local: base", "local: custom")
        upstream = BASE.replace("7.2.3-0015", "7.3.0-0001").replace("setting: base", "setting: upstream")
        merged = self.run_case(ours, upstream, True)
        self.assertIn(digest, merged)
        self.assertIn("local: custom", merged)
        self.assertIn("setting: upstream", merged)

    def test_conflict_fails_closed(self):
        self.run_case(BASE.replace("setting: base", "setting: ours"), BASE.replace("setting: base", "setting: theirs"), False)

    def test_missing_version_fails_closed(self):
        self.run_case(BASE, BASE.replace("${REDIS_VERSION:-8.10.3-alpine}", "redis:latest"), False)

if __name__ == "__main__":
    unittest.main()
