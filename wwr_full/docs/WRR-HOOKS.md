# WRR Codex hooks pilot (opt-in)

Scope: `duffpowell-commits/wwr`, `art/wrr-hooks-pilot`, descended from art-only `2a080d95f9ae10effc577ce94622713fdc5c93ae`. This is not the bake-off or a delivery decision. Do not open the opposing branch or PR. The art source, build workflow, signing, shell Git hooks, release and scheduled jobs are unchanged.

Read [Codex hooks](https://learn.chatgpt.com/docs/hooks). Open Codex on a checkout of this pilot branch at repo root. In a hook-capable CLI, review the three incoming hook definitions and their Python source via `/hooks`; enable only this checkout's pilot. If prompted, accept only the local project trust needed to load reviewed code; no bypass flag. If mobile UI doesn't expose the trust screen, use a connected Codex CLI; do not assume the hook runs. After reviewing, start a new session (or resume) and verify your branch and SHA. The launcher must have Python 3.9+, Git, and official Godot 4.8 stable with Web export templates installed; nothing is downloaded or installed by the hooks.

Run the exact command by itself from the repo root:
```sh
python3 .codex/hooks/wrr.py export
```
Other commands, prefixed/chained exports and failed exports do not count. Working tree must be clean. The wrapper emits one final exact-head completion marker only after export/ZIP/license checks. PostToolUse recognizes the completion marker for the exact command and current head, validates fixed filenames and paths, SHA-256 and size, ZIP member allowlist and CRC, committed license provenance, and copies only the artifact+manifest to a checkout-local Git-data spool with readback. No screenshots, arbitrary archives, secret credentials, project files or transcripts are transferred. A checkout-local spool can disappear on workspace teardown; **it is not a backup**. No upload connector is configured in the pilot. The authorized owner-only delivery must happen separately using the exact checked ZIP, followed by download/checksum readback. A link, export or spool by itself does not prove receipt. Do not rename or overwrite an existing same-head export/spool; investigate manual corrective cleanup outside the hook if necessary.

SessionStart refuses an unproven checkout and reports the exact branch/head and handoff. Stop is advisory only and never loops; it reports unmet artifact/manifest/license gates, and always separates durable backup/receipt, independent review and physical Galaxy checks. No automatic release, permissions, sign-in, host, or scheduling.

Phone handoff: “In Codex open the WRR hooks pilot, review and trust its three hooks, then export the exact checked Web ZIP. Report SHA and local spool status. If the owner-only authorized destination is unavailable leave it local and say not backed up. Keep the art-only preview isolated. Don't sign, publish or merge.”

## Pilot checks

From repo root: `PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -v -s .codex/hooks`. Eight isolated tests passed using a disposable repository and tagged fake-Godot subprocess. Coverage includes startup/resume, wrong branch/origin, successful exact-head local readback/idempotence, untagged or failed commands, stale head, missing license, symlink/ZIP traversal and hash mismatch, and not confusing spool with credentials, durable backup or receipt. Test harness never accesses a rival ref, linked credential or network. The test build is not a real Godot or Codex invocation. Codex CLI locally reports 0.172.0-alpha.2; live /hooks acceptance is intentionally not enabled for you. After reviewing and trusting manually, run one real approved export and confirm tool success triggers PostToolUse and Stop accurately; if not, report the observed hook payload shape without copying secrets or session transcripts.
