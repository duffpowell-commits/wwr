#!/usr/bin/env python3
"""Opt-in, checkout-local WRR evidence hooks. No network or Git writes."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile

BRANCH = "art/wrr-hooks-pilot"
BASE = "2a080d95f9ae10effc577ce94622713fdc5c93ae"
COMMAND = "python3 .codex/hooks/wrr.py export"
SCOPE = "duffpowell-commits/wwr"
HASH = re.compile(r"[0-9a-f]{64}")
LICENSE = "wwr_full/docs/NINTH-ROUND-ART.md"
ALLOWED = {
    "index.html", "index.js", "index.wasm", "index.pck", "index.png",
    "index.apple-touch-icon.png", "index.icon.png", "index.audio.worklet.js",
    "index.audio.position.worklet.js",
}
REQUIRED = {"index.html", "index.js", "index.wasm", "index.pck"}
LIMIT = 96 * 1024 * 1024


class Guard(Exception):
    pass


def need(valid, reason):
    if not valid:
        raise Guard(reason)


def git(cwd, *args):
    try:
        return subprocess.check_output(
            ["git", "-C", str(cwd), *args], stderr=subprocess.DEVNULL, timeout=8,
            env={k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        ).decode().strip()
    except (OSError, subprocess.SubprocessError):
        raise Guard("Expected local WRR pilot Git checkout or ref missing.") from None


def scope(cwd):
    root = Path(git(cwd, "rev-parse", "--show-toplevel")).resolve(strict=True)
    here = Path(cwd).resolve(strict=True)
    need(here == root or root in here.parents, "Working path outside WRR checkout.")
    origin = git(root, "config", "--local", "--get", "remote.origin.url")
    need(origin in {
        "https://github.com/" + SCOPE, "https://github.com/" + SCOPE + ".git",
        "git@github.com:" + SCOPE + ".git", "ssh://git@github.com/" + SCOPE + ".git",
    }, "Wrong repository origin. Do not inspect or build in this checkout.")
    branch = git(root, "symbolic-ref", "--quiet", "--short", "HEAD")
    need(branch == BRANCH, "Wrong branch. Do not inspect or build any other entry.")
    head = git(root, "rev-parse", "--verify", "HEAD")
    need(bool(re.fullmatch(r"[0-9a-f]{40}", head)), "Invalid HEAD.")
    need(git(root, "merge-base", BASE, head) == BASE, "WRR approved ancestry not proven.")
    anchor = Path(git(root, "rev-parse", "--absolute-git-dir")).resolve(strict=True)
    return root, head, anchor


def within(anchor, *parts, must=True):
    p = anchor
    for part in parts:
        need(part not in {"", ".", ".."} and Path(part).name == part, "Unexpected path.")
        p = p / part
        need(not p.is_symlink(), "Symlink in export/evidence path.")
    if must:
        need(p.exists(), "Exact-head export or evidence is missing.")
    need(p.resolve().is_relative_to(anchor), "Path outside approved local storage.")
    return p


def regular(p, limit=LIMIT):
    need(p.is_file() and not p.is_symlink(), "Expected regular non-symlink file.")
    st = p.stat()
    need(stat.S_ISREG(st.st_mode) and st.st_nlink == 1 and 0 < st.st_size <= limit,
         "Empty, hard-linked, or oversized file.")
    return st.st_size


def digest(p, limit=LIMIT):
    n = regular(p, limit)
    sha = hashlib.sha256()
    with p.open("rb") as source:
        for block in iter(lambda: source.read(131072), b""):
            sha.update(block)
    return {"sha256": sha.hexdigest(), "bytes": n}


def read(p):
    regular(p, 64 * 1024)
    data = json.loads(p.read_text(encoding="utf-8"))
    need(isinstance(data, dict), "Invalid object.")
    return data


def inspect_zip(p):
    regular(p)
    with zipfile.ZipFile(p) as z:
        members = z.infolist()
        names = {m.filename for m in members}
        need(REQUIRED <= names <= ALLOWED and len(names) == len(members),
             "ZIP members outside the WRR Web allowlist.")
        need(all(not m.is_dir() and not stat.S_ISLNK(m.external_attr >> 16) for m in members),
             "ZIP contains unsafe entries.")
        need(sum(m.file_size for m in members) <= LIMIT, "Expanded Web ZIP over limit.")
        need(z.testzip() is None, "Failed archive CRC.")


def license_proof(root):
    p = within(root, *LICENSE.split("/"))
    d = digest(p, 64 * 1024)
    body = p.read_text(encoding="utf-8")
    need("ART PASS ONLY" in body and "CC0" in body, "WRR license provenance missing.")
    need(git(root, "hash-object", LICENSE) == git(root, "rev-parse", "HEAD:" + LICENSE),
         "License evidence is not the committed exact-head source.")
    return {"path": LICENSE, **d}


def check(root, head, location):
    m = read(within(location, "manifest.json"))
    need(set(m) == {"schema", "repo", "branch", "head", "kind", "artifact", "license"}
         and m["schema"] == 1 and m["repo"] == SCOPE and m["branch"] == BRANCH
         and m["head"] == head and m["kind"] == "godot-web",
         "Wrong manifest scope, version, or stale head.")
    art = m["artifact"]
    need(isinstance(art, dict) and set(art) == {"path", "bytes", "sha256"} and art["path"] == "web.zip"
         and isinstance(art["sha256"], str) and HASH.fullmatch(art["sha256"])
         and type(art["bytes"]) is int,
         "Expected allowlisted web.zip and exact hash, not a filesystem locator.")
    p = within(location, "web.zip")
    need(digest(p) == {k: art[k] for k in ("sha256", "bytes")}, "Artifact hash/size mismatch.")
    inspect_zip(p)
    need(m["license"] == license_proof(root), "License proof missing or stale.")
    return m


def output(event, message, refuse=False):
    if event in {"SessionStart", "PostToolUse"}:
        result = {"hookSpecificOutput": {"hookEventName": event, "additionalContext": message}}
    else:
        result = {"systemMessage": message}
    if refuse:
        result.update({"continue": False, "stopReason": message})
    print(json.dumps(result))


def successful(response, head):
    if isinstance(response, dict):
        if type(response.get("exit_code")) is not int or response["exit_code"] != 0:
            return False
        response = response.get("output")
    return isinstance(response, str) and not re.search(
        r"(?:exited with code|exit code)\s*:?\s+(?!0\b)-?\d+|still running", response, re.IGNORECASE
    ) and bool(re.search(r"^WRR_EXPORT_OK " + head + r"[ \t]*$", response, re.MULTILINE))


def stage(root, head, anchor):
    source = within(anchor, "wrr-hook-export", head)
    m = check(root, head, source)
    parent = within(anchor, "wrr-hook-spool", must=False)
    parent.mkdir(mode=0o700, exist_ok=True)
    dest = within(parent, head, must=False)
    if dest.exists():
        need(check(root, head, dest) == m, "Existing checkpoint differs; no overwrite.")
        return
    with tempfile.TemporaryDirectory(prefix=".partial-", dir=parent) as t:
        tmp = Path(t) / "checkpoint"
        tmp.mkdir(mode=0o700)
        for name in ("web.zip", "manifest.json"):
            shutil.copyfile(within(source, name), tmp / name)
        need(check(root, head, tmp) == m, "Checkpoint failed read-back.")
        need(scope(root)[1] == head, "Scope or HEAD changed during checkpoint.")
        tmp.rename(dest)


def export():
    root, head, anchor = scope(Path.cwd())
    need(Path.cwd().resolve() == root, "Run the exact tagged command from the repository root.")
    need(not git(root, "status", "--porcelain", "--untracked-files=normal"), "Commit pilot source first; dirty export refused.")
    lic = license_proof(root)
    parent = within(anchor, "wrr-hook-export", must=False)
    parent.mkdir(mode=0o700, exist_ok=True)
    final = within(parent, head, must=False)
    need(not final.exists(), "Export already exists for HEAD. Verify it locally; never overwrite automatically.")
    version = subprocess.check_output(["godot", "--version"], text=True, timeout=8).strip()
    need(version.startswith("4.8.stable.official."), "Require official Godot 4.8 stable.")
    with tempfile.TemporaryDirectory(prefix=".scratch-", dir=parent) as t:
        work, proof = (Path(t) / name for name in ("raw", "proof"))
        work.mkdir()
        proof.mkdir()
        project = within(root, "wwr_full")
        for cmd in [["--editor", "--import", "--quit"], ["--export-release", "Web", str(work / "index.html")]]:
            done = subprocess.run(["godot", "--headless", "--path", str(project), *cmd],
                                  check=True, capture_output=True, timeout=110)
            errors = done.stdout + done.stderr
            need(not re.search(rb"^(ERROR:|SCRIPT ERROR:)", errors, re.MULTILINE), "Godot emitted an import/export error.")
        members = {p.name for p in work.iterdir()}
        need(REQUIRED <= members <= ALLOWED, "Unexpected Web output; nothing checkpointed.")
        total = sum(regular(within(work, name)) for name in members)
        need(total <= LIMIT, "Web export exceeds storage budget.")
        with zipfile.ZipFile(proof / "web.zip", "w", zipfile.ZIP_DEFLATED) as archive:
            for name in sorted(members):
                archive.write(within(work, name), name)
        m = {"schema": 1, "repo": SCOPE, "branch": BRANCH, "head": head, "kind": "godot-web",
             "artifact": {"path": "web.zip", **digest(proof / "web.zip")}, "license": lic}
        (proof / "manifest.json").write_text(json.dumps(m, sort_keys=True) + "\n", encoding="utf-8")
        check(root, head, proof)
        need(scope(root)[1] == head and not git(root, "status", "--porcelain", "--untracked-files=normal"),
             "Source changed during export. Exact export refused.")
        proof.rename(final)
    print("WRR_EXPORT_OK " + head)


def hook():
    raw = sys.stdin.read(262145)
    need(len(raw) <= 262144, "Oversized lifecycle input.")
    event = json.loads(raw)
    need(isinstance(event, dict), "Malformed lifecycle envelope.")
    name = event.get("hook_event_name")
    if name == "SessionStart" and event.get("source") not in ("startup", "resume"):
        print("{}")
        return
    if name == "PostToolUse":
        payload = event.get("tool_input")
        if event.get("tool_name") != "Bash" or not isinstance(payload, dict) or payload.get("command") != COMMAND:
            print("{}")
            return
    if name == "Stop" and event.get("stop_hook_active") is True:
        print("{}")
        return
    if name not in {"SessionStart", "PostToolUse", "Stop"}:
        print("{}")
        return
    try:
        cwd = event.get("cwd")
        need(isinstance(cwd, str) and Path(cwd).is_absolute(), "Missing absolute event checkout path.")
        root, head, anchor = scope(cwd)
        if name == "SessionStart":
            output(name, f"WRR-only pilot: {SCOPE}, {BRANCH}, exact HEAD {head}. "
                   "Base 2a080d95: marked art-only, two saved Kenney CC0 props, both recipe touches verified. Next: durable owner-only receipt when available. Read wrr_full/docs/WRR-HOOKS.md. Never inspect the other entry. "
                   "Local verification, private copy, independent review and physical phone are separate.")
        elif name == "PostToolUse":
            if successful(event.get("tool_response"), head):
                stage(root, head, anchor)
                output(name, "WRR exact-head Web ZIP and license record checked and staged in checkout-local spool only. "
                       "NOT BACKED UP. This hook has no approved owner-only upload connector; deliver separately.")
            else:
                output(name, "Tagged WRR export was not proven successful for current HEAD. Nothing staged.")
        else:
            missing = []
            try:
                license_proof(root)
            except (OSError, Guard):
                missing.append("exact license evidence")
            try:
                check(root, head, within(anchor, "wrr-hook-spool", head))
            except (OSError, Guard, ValueError, zipfile.BadZipFile):
                missing.append("verified exact-head export and matching manifest")
            first = "Missing: " + "; ".join(missing) + "." if missing else "Exact-head ZIP/manifest/license verified locally."
            output(name, "WRR Stop report: " + first +
                   " No durable backup/receipt proven. Independent review and physical phone evidence remain separate; do not imply either passed.")
    except (OSError, ValueError, Guard, zipfile.BadZipFile) as e:
        if not isinstance(e, Guard):
            e = Guard("Missing or malformed local evidence; nothing staged.")
        output(name, "WRR: " + str(e), refuse=(name == "SessionStart"))


if __name__ == "__main__":
    os.umask(0o077)
    try:
        export() if sys.argv[1:] == ["export"] else hook()
    except (Guard, OSError, ValueError, subprocess.SubprocessError, zipfile.BadZipFile) as e:
        if sys.argv[1:] == ["export"]:
            print("WRR export refused: " + (str(e) if isinstance(e, Guard) else "local command or archive failed."),
                  file=sys.stderr)
            sys.exit(1)
        print(json.dumps({"systemMessage": "WRR hook input invalid; nothing staged."}))
