"""Local-only mocked lifecycle fixtures; no real Codex trust or Godot export."""
import contextlib
import io
import json
from pathlib import Path
import tempfile
import os
import shutil
import subprocess
import unittest
import zipfile
from unittest.mock import patch
import wrr


class Pilot(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.git("init", "-qb", wrr.BRANCH)
        self.git("config", "user.email", "test@example.invalid")
        self.git("config", "user.name", "WRR Fixture")
        self.git("remote", "add", "origin", "https://github.com/duffpowell-commits/wwr.git")
        license = self.root / wrr.LICENSE
        license.parent.mkdir(parents=True)
        license.write_text("ART PASS ONLY. Kenney CC0 fixture.")
        self.git("add", ".")
        self.git("commit", "-qm", "Fixture")
        self.head = self.git("rev-parse", "HEAD").strip()
        self.base = patch.object(wrr, "BASE", self.head)
        self.base.start()
        self.addCleanup(self.base.stop)
        self.anchor = self.root / ".git"
        self.do = self.anchor / "wrr-hook-export" / self.head
        self.dest = self.anchor / "wrr-hook-spool" / self.head
        self.do.mkdir(parents=True)
        archive = self.do / "web.zip"
        with zipfile.ZipFile(archive, "w") as z:
            for f in wrr.REQUIRED:
                z.writestr(f, "test " + f)
        self.m = {"schema": 1, "repo": wrr.SCOPE, "branch": wrr.BRANCH, "head": self.head, "kind": "godot-web",
                  "artifact": {"path": "web.zip", **wrr.digest(archive)}, "license": wrr.license_proof(self.root)}
        self.manifest()

    def git(self, *args):
        return subprocess.check_output(["git", "-C", str(self.root), *args], text=True)

    def manifest(self):
        (self.do / "manifest.json").write_text(json.dumps(self.m), encoding="utf-8")

    def run_hook(self, name, **payload):
        event = {"session_id": "fixture", "transcript_path": "/never/read", "cwd": str(self.root),
                 "hook_event_name": name, "permission_mode": "default", **payload}
        out = io.StringIO()
        with patch("sys.stdin", io.StringIO(json.dumps(event))), contextlib.redirect_stdout(out):
            wrr.hook()
        return json.loads(out.getvalue())

    def export(self, response=None, command=wrr.COMMAND):
        if response is None:
            response = "Process exited with code 0\nFinal output:\nWRR_EXPORT_OK " + self.head
        return self.run_hook("PostToolUse", turn_id="fixture", tool_use_id="b1", tool_name="Bash",
                             tool_input={"command": command}, tool_response=response)

    def test_readback_local_only_and_idempotence(self):
        self.assertIn("NOT BACKED UP", repr(self.export()))
        self.assertTrue(self.dest.is_dir())
        self.assertEqual(wrr.check(self.root, self.head, self.dest), self.m)
        self.assertIn("NOT BACKED UP", repr(self.export()))
        response = self.run_hook("Stop", stop_hook_active=False)
        self.assertIn("verified locally", repr(response))
        self.assertIn("No durable backup", repr(response))
        self.assertNotIn("decision", response)
        self.assertEqual(self.run_hook("Stop", stop_hook_active=True), {})

    def test_unsupported_and_failed_exports(self):
        self.assertEqual(self.export(command="echo fake; " + wrr.COMMAND), {})
        self.assertEqual(self.export(command="godot --headless --export-release Web"), {})
        self.assertIn("not proven successful", repr(self.export("Process exited with code 1\nWRR_EXPORT_OK " + self.head)))
        self.assertIn("not proven successful", repr(self.export({"exit_code": 2, "output": "WRR_EXPORT_OK " + self.head})))
        self.assertIn("not proven successful", repr(self.export("Process running\n")))
        self.assertFalse(self.dest.exists())

    def test_resume_start_wrong_branch_wrong_origin(self):
        for source in ("startup", "resume"):
            self.assertIn(self.head, repr(self.run_hook("SessionStart", source=source)))
        self.assertEqual(self.run_hook("SessionStart", source="compact"), {})
        self.git("switch", "-qc", "wrong")
        self.assertEqual(self.run_hook("SessionStart", source="resume")["continue"], False)
        self.assertIn("Wrong branch", repr(self.export()))
        self.git("switch", "-q", wrr.BRANCH)
        self.git("remote", "set-url", "origin", "https://github.com/not/this.git")
        self.assertEqual(self.run_hook("SessionStart", source="startup")["continue"], False)
        self.assertFalse(self.dest.exists())

    def test_traversal_and_mismatch(self):
        self.m["artifact"]["path"] = "../outside.zip"
        self.manifest()
        self.assertIn("allowlisted", repr(self.export()))
        self.m["artifact"]["path"] = "web.zip"
        self.m["artifact"]["sha256"] = "0" * 64
        self.manifest()
        self.assertIn("hash/size mismatch", repr(self.export()))
        self.assertFalse(self.dest.exists())

    def test_symlink_and_zip_traversal(self):
        outside = self.root / "outside"
        p = self.do / "web.zip"
        p.rename(outside)
        p.symlink_to(outside)
        self.assertIn("Symlink", repr(self.export()))
        p.unlink()
        outside.rename(p)
        with zipfile.ZipFile(p, "a") as z:
            z.writestr("../disallowed.txt", "no")
        self.m["artifact"] = {"path": "web.zip", **wrr.digest(p)}
        self.manifest()
        self.assertIn("allowlist", repr(self.export()))
        self.assertFalse(self.dest.exists())

    def test_stale_and_license_eviction_and_no_credentials(self):
        response = self.run_hook("Stop")
        self.assertIn("Missing", repr(response))
        self.assertNotIn("decision", response)
        self.m["head"] = "0" * 40
        self.manifest()
        self.assertIn("stale head", repr(self.export()))
        self.m["head"] = self.head
        self.manifest()
        (self.root / wrr.LICENSE).unlink()
        self.assertIn("Missing", repr(self.run_hook("Stop")))
        self.assertIn("missing", repr(self.export()))
        self.assertFalse(self.dest.exists())

    def test_tagged_wrapper_subprocess_local_fixture(self):
        shutil.rmtree(self.do)
        with tempfile.TemporaryDirectory() as bin_dir:
            fake = Path(bin_dir) / "godot"
            fake.write_text(
                '#!/bin/sh\ncase "$*" in\n*--version*) echo 4.8.stable.official.fixture;;\n'
                '*--export-release*) for f; do last="$f"; done; '
                'dir=${last%/*}; for x in html js pck wasm; do echo fixture > "$dir/index.$x"; done;;\nesac\n'
            )
            fake.chmod(0o700)
            previous = Path.cwd()
            out = io.StringIO()
            try:
                os.chdir(self.root)
                with patch.dict(os.environ, {"PATH": bin_dir + os.pathsep + os.environ["PATH"]}), contextlib.redirect_stdout(out):
                    wrr.export()
            finally:
                os.chdir(previous)
        self.assertIn("WRR_EXPORT_OK " + self.head, out.getvalue())
        self.assertIn("NOT BACKED UP", repr(self.export(out.getvalue())))
        self.assertTrue(self.dest.is_dir())

    def test_only_three_matching_hooks(self):
        cfg = json.loads((Path(__file__).parents[1] / "hooks.json").read_text())
        self.assertEqual(set(cfg["hooks"]), {"SessionStart", "PostToolUse", "Stop"})
        self.assertEqual(cfg["hooks"]["PostToolUse"][0]["matcher"], "^Bash$")
        self.assertNotIn("bypass", repr(cfg["hooks"]))


if __name__ == "__main__":
    unittest.main()
