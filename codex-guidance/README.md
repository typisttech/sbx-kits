# Codex guidance

Move the two official guidance bodies from Codex's global `AGENTS.md` into
small, on-demand reference files. Retain the inline guidance router and all
other kit and user instructions.

## Use

Add the [setup](../setup/setup.yaml) and [codex-guidance](codex-guidance.yaml)
mixins to a Codex sandbox. The existing setup workflow already runs the
preparation hook:

```bash
sbx env create --force
sbx env run --detach --force
sbx env exec -- bash -lc runsetup
```

Run setup before the first interactive or headless Codex session. The detached
run does not launch an agent. The mixin does not replace the entrypoint, set up
a background hook, or alter the credentials or network policy.

| Kit argument | Default | Description |
|---|---|---|
| `git_workspace_mode` | `true` | Set to `false` to omit the Git workspace mode summary and its reference. GitHub authentication guidance is unaffected. |
| `dotnet_aspire_ipv6` | `true` | Set to `false` to omit the .NET Aspire IPv6 summary and its reference. |

When the profile matches the reviewed upstream prefix, the setup hook
extracts verbatim sections into `$CODEX_HOME/sbx-guidance/`. It retains an unindexed
backup at `$CODEX_HOME/sbx-guidance/AGENTS.md.bak` containing only the two original
upstream guidance bodies, not the entire `AGENTS.md`. Unknown content is left
intact with a warning; this takes precedence over either opt-out. Repeated setup
verifies the references rather than overwriting them. A damaged prepared profile
produces a warning; a collision or failure while writing new references aborts preparation without
changing `AGENTS.md`.

## Reviewed baseline

- Docker Sandboxes [v0.57.0](https://github.com/docker/sbx-releases/releases/tag/v0.57.0).
- Codex 0.180.0, docker.io/sbx/codex index
  sha256:76428ea7e13945f536ea99abae9e7c8f0fd910990aefbd8ebd2670196928c908.
- Upstream prefix: 19,714 bytes, SHA-256
  54dc2d6cd796c15db36131b36a26b7855290ff3b131046eaaa28ded8bd7864ef,
  verified in the materialized default AGENTS.md.

The prefix includes the sbx guidance and Codex workload guidance, separated
by a blank line. The managed start/end markers and all subsequent guidance
are outside the prefix. The reference sections are extracted from the live
profile; upstream text is not copied into this repository. Historical
examples are not necessarily valid for newer sbx releases or credential
configurations.

## Refresh the baseline

When sbx or the Codex workload changes its guidance, capture a fresh default
profile without custom kits or a workspace mount. Do not start an agent:

```bash
name="codex-guidance-baseline-$(date +%s)-$$"
sbx create --name "$name" codex
sbx exec "$name" -- sh -ec 'cat "$CODEX_HOME/AGENTS.md"' > default-AGENTS.md
sbx stop "$name"
```

Review the new text against a previous known backup. Use the exact installed
sbx version and resolved Codex workload digest from the sandbox. Compute the
new prefix size and SHA-256 without normalizing whitespace or line endings:

```bash
python3 - <<'PY'
from hashlib import sha256
from pathlib import Path

data = Path("default-AGENTS.md").read_bytes()
start = b"<!-- sbx:guidance start -->\n"
end = b"<!-- sbx:guidance end -->"
assert data.startswith(start) and data.count(start) == data.count(end) == 1
prefix = data[len(start):data.index(end)]
print("PREFIX_SIZE =", len(prefix))
print("PREFIX_SHA256 =", sha256(prefix).hexdigest())
PY
nl -ba default-AGENTS.md
```

1. Update `PREFIX_SIZE`, `PREFIX_SHA256` and `SECTIONS` together in
   [prepare.py](files/opt/codex-guidance/prepare.py). The section ranges use
   inclusive line numbers from the numbered file, with the opening marker at
   line 1. Account for every upstream line exactly once, including blank lines.
   Do not include either managed marker. Review the sections and optional
   router entries if headings or topics change.
2. Update the reviewed versions, workload digest and prefix metadata above.
   Update the pinned workload, prefix metadata and expected section ranges in
   [verify-in-sbx.sh](scripts/verify-in-sbx.sh).
3. Run the manual verification below before accepting the new baseline.

Do not merely update the hash: section boundaries may have shifted. Until the
new baseline is reviewed, keep the warning-and-preserve behavior.

## Verification

The CI kit matrix checks build and TCK conformance. It does not execute setup
hooks or start sbx. On a Mac with sbx and Docker kit building configured, run
the following script from a checked-out revision:

```bash
bash codex-guidance/scripts/verify-in-sbx.sh
```

This creates uniquely named disposable sandboxes without a host workspace
mount, covers all four combinations of the two arguments, tests the actual
runsetup hook, and checks preservation, repeat setup, stop/start, and both
warning paths. It stops the sandboxes.
It does not launch an AI inference session, modify existing sandboxes, or
remove the disposable sandboxes. Remove them when no longer needed.
