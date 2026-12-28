#!/usr/bin/env bash
set -euo pipefail

# Read the actual lifecycle-provided file from kit-tck's inspection JSON.
# Relocate only the fixed hooks directory so the test never touches /home/agent.
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export TEST_SETUP_DIR="$scratch/setup.d"
export TEST_TRACE="$scratch/trace"
target="$scratch/workspace with spaces"
mkdir -p "$target"

jq -er '
  [
    .results[].descriptor.capabilities[]
    | select(.type == "com.docker.sandbox/lifecycle@1")
    | .config.files[]?
    | select(.path == "/home/agent/.local/bin/runsetup")
    | .content
  ]
  | if length == 1 then .[0] else error("expected one runsetup file") end
' | sed 's|/home/agent/.config/setup.d|"${TEST_SETUP_DIR}"|g' > "$scratch/runsetup"

runsetup() {
  (cd "$target" && env -u HOOK_LOCAL bash "$scratch/runsetup")
}

# An absent or empty hooks directory is valid.
runsetup
mkdir -p "$TEST_SETUP_DIR"
runsetup

cat > "$TEST_SETUP_DIR/10-first.sh" <<'EOF'
printf 'first:%s\n' "$setup_target" >> "$TEST_TRACE"
cd /
export HOOK_LOCAL=changed
EOF
cat > "$TEST_SETUP_DIR/20-second.sh" <<'EOF'
[ "$PWD" = "$setup_target" ]
[ -z "${HOOK_LOCAL+x}" ]
printf 'second:%s\n' "$setup_target" >> "$TEST_TRACE"
EOF
printf '%s\n' 'exit 99' > "$TEST_SETUP_DIR/00-ignored.txt"

runsetup
printf 'first:%s\nsecond:%s\n' "$target" "$target" | diff -u - "$TEST_TRACE"

# A failing hook must stop itself and prevent later hooks from running.
: > "$TEST_TRACE"
cat > "$TEST_SETUP_DIR/10-first.sh" <<'EOF'
printf '%s\n' before-failure >> "$TEST_TRACE"
false
printf '%s\n' after-failure >> "$TEST_TRACE"
EOF

status=0
runsetup || status=$?
[ "$status" -eq 1 ]
printf '%s\n' before-failure | diff -u - "$TEST_TRACE"
printf '%s\n' 'runsetup lifecycle regression tests passed'
