#!/usr/bin/env bash
# Manual only: run against genuine sbx on a Mac. No agent inference.
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
probe=$(mktemp -d)
names=""
cleanup() {
  local name
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    sbx stop "$name" >/dev/null 2>&1 || true
    printf 'Disposable sandbox retained: %s (remove manually when finished)\n' "$name"
  done <<< "$names"
  rm -rf "$probe"
}
trap cleanup EXIT
mkdir -p "$probe/inline-probe" "$probe/progressive-probe"
cat > "$probe/inline-probe/inline-probe.yaml" <<'YAML'
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Inline probe
version: 0.0.1
capabilities:
  - type: com.docker.sandbox/agent-context@2
    config:
      delivery: inline
      content: Inline probe must survive guidance preparation.
YAML
cat > "$probe/progressive-probe/progressive-probe.yaml" <<'YAML'
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Progressive probe
version: 0.0.1
capabilities:
  - type: com.docker.sandbox/agent-context@2
    config:
      delivery: progressive
      content: Progressive probe must remain discoverable.
YAML

workload=docker.io/sbx/codex@sha256:76428ea7e13945f536ea99abae9e7c8f0fd910990aefbd8ebd2670196928c908

for modes in "true true" "true false" "false true" "false false"; do
  read -r mode aspire <<< "$modes"
  name="codex-guidance-check-$(date +%s)-$$-$mode-$aspire"
  printf '\nTesting git_workspace_mode=%s dotnet_aspire_ipv6=%s (%s)\n' "$mode" "$aspire" "$name"
  sbx create --name "$name" \
    --kit "$repo/setup" \
    --kit "$repo/codex-guidance" \
    --kit "$probe/inline-probe" \
    --kit "$probe/progressive-probe" \
    --kit-arg "git_workspace_mode=$mode" \
    --kit-arg "dotnet_aspire_ipv6=$aspire" \
    "$workload"
  names+="$name"$'\n'
  # exec starts the sandbox if stopped, without launching Codex.
  sbx exec "$name" -- sh -ec '
    printf "\nUser-authored probe must survive guidance preparation.\n" >> "$CODEX_HOME/AGENTS.md"
    cp "$CODEX_HOME/AGENTS.md" /tmp/codex-guidance-before.md
    test ! -e "$CODEX_HOME/sbx-guidance"
  '
  # Unknown baseline: mutate only this disposable sandbox, then restore.
  sbx exec "$name" -- sh -ec '
    f="$CODEX_HOME/AGENTS.md"
    sed -i "/^<!-- sbx:guidance start -->$/a <!-- verification-probe -->" "$f"
    grep -Fxq "<!-- verification-probe -->" "$f"
    sha256sum "$f" > /tmp/codex-guidance-unknown.sha256
  '
  warning=$(sbx exec "$name" -- bash -lc runsetup 2>&1)
  printf '%s\n' "$warning"
  grep -Fq "codex-guidance: warning:" <<< "$warning"
  sbx exec "$name" -- sh -ec '
    sha256sum -c /tmp/codex-guidance-unknown.sha256
    test ! -e "$CODEX_HOME/sbx-guidance"
    cp /tmp/codex-guidance-before.md "$CODEX_HOME/AGENTS.md"
  '
  sbx exec "$name" -- bash -lc runsetup
  sbx exec -i "$name" -- python3 - "$mode" "$aspire" <<'PY'
import hashlib
import os
import sys
from pathlib import Path

home = Path(os.environ["CODEX_HOME"])
before = Path("/tmp/codex-guidance-before.md").read_bytes()
after = (home / "AGENTS.md").read_bytes()
refs = home / "sbx-guidance"
start = b"<!-- sbx:guidance start -->\n"
offset = before.index(start) + len(start)
prefix = before[offset : offset + 19714]
assert hashlib.sha256(prefix).hexdigest() == "54dc2d6cd796c15db36131b36a26b7855290ff3b131046eaaa28ded8bd7864ef"
assert b"Inline probe must survive guidance preparation." in before
assert b"User-authored probe must survive guidance preparation." in before
assert b"<!-- sbx:kits-section start -->" in before
assert (refs / "AGENTS.md.bak").read_bytes() == prefix

expected = before[:offset] + b"<!-- codex-guidance:prepared -->\n" + before[offset + len(prefix) :]
optional = {
    "git-workspace.md": (sys.argv[1], b"- Direct workspace edits reach the host; clones do not sync: git-workspace.md.\n"),
    "dotnet-aspire.md": (sys.argv[2], b"- .NET Aspire IPv6: dotnet-aspire.md.\n"),
}
for filename, (value, line) in optional.items():
    assert expected.count(line) == 1
    if value == "false":
        expected = expected.replace(line, b"", 1)
        assert not (refs / filename).exists()
    else:
        assert (refs / filename).is_file()
assert after == expected, "non-upstream context changed unexpectedly"

lines = prefix.splitlines(keepends=True)
ranges = {
    "environment.md": ((2, 92), (393, 403)),
    "network.md": ((101, 181),),
    "services.md": ((182, 243),),
    "dotnet-aspire.md": ((244, 274),),
    "github.md": ((275, 330),),
    "git-workspace.md": ((331, 367),),
    "codex.md": ((93, 100), (368, 383)),
    "packages.md": ((384, 392),),
}
for filename, (value, _) in optional.items():
    if value == "false":
        del ranges[filename]
assert {p.name for p in refs.iterdir()} == set(ranges) | {"AGENTS.md.bak"}
for filename, pieces in ranges.items():
    expected = b"".join(b"".join(lines[first - 2 : last - 1]) for first, last in pieces)
    assert (refs / filename).read_bytes() == expected, filename
print("Preparation and preservation verified.")
PY
  sbx exec "$name" -- sh -ec '
    sha256sum "$CODEX_HOME/AGENTS.md" "$CODEX_HOME/sbx-guidance/AGENTS.md.bak" "$CODEX_HOME"/sbx-guidance/*.md > /tmp/codex-guidance-prepared.sha256
  '
  sbx exec "$name" -- bash -lc runsetup
  sbx exec "$name" -- sha256sum -c /tmp/codex-guidance-prepared.sha256
  sbx stop "$name"
  sbx exec "$name" -- sha256sum -c /tmp/codex-guidance-prepared.sha256

  # A damaged prepared state must warn, not silently rewrite or fail setup.
  sbx exec "$name" -- sh -ec '
    mv "$CODEX_HOME/sbx-guidance/network.md" /tmp/codex-guidance-network.md
    sha256sum "$CODEX_HOME/AGENTS.md" > /tmp/codex-guidance-damaged.sha256
  '
  warning=$(sbx exec "$name" -- bash -lc runsetup 2>&1)
  printf '%s\n' "$warning"
  grep -Fq "codex-guidance: warning:" <<< "$warning"
  sbx exec "$name" -- sh -ec '
    sha256sum -c /tmp/codex-guidance-damaged.sha256
    test ! -e "$CODEX_HOME/sbx-guidance/network.md"
    mv /tmp/codex-guidance-network.md "$CODEX_HOME/sbx-guidance/network.md"
    sha256sum -c /tmp/codex-guidance-prepared.sha256
  '
  sbx stop "$name"
  printf 'PASS: git_workspace_mode=%s dotnet_aspire_ipv6=%s\n' "$mode" "$aspire"
done
