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
verifies the references rather than overwriting them. A damaged prepared profile produces a warning; a
collision or failure while writing new references aborts preparation without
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

When the original text changes, review a fresh default profile, update the
known prefix size, hash and section ranges together, and run the manual
verification before supporting that baseline.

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
