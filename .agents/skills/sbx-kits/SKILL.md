---
name: sbx-kits
description: Use when adding, updating, reviewing or debugging a kit in typisttech/sbx-kits, including v3 descriptors, Dockerfiles, bundled skills and kit CI. Not for general sandbox administration.
---

# Work on a kit

Start with the closest working kit on the current branch. Read its descriptor and
Dockerfile together. Keep changes small, one PR per kit.

## Choose a pattern

- [misc](../../../misc/misc.yaml): descriptor only. Don't add a Dockerfile for an install command.
- [shellcheck](../../../shellcheck/shellcheck.dockerfile): download a release binary.
- [rtk](../../../rtk/rtk.dockerfile): use the upstream installer. Don't duplicate its architecture checks.
- [gh-stack](../../../gh-stack/gh-stack.yaml): bundle an upstream skill and register a CLI extension.

## Describe the kit

Use `<kit>/<kit>.yaml`, `# syntax=docker/sandbox-kit:3`, `schemaVersion: "3"`
and `kind: mixin`. Follow the spec revision pinned in [CI](../../../.github/workflows/ci.yml),
not the bundled v2 examples. Keep generated upstream skills untouched.

For a versioned tool, define the release once in `args.version.default`. Match
the upstream version format, and use `${{ kit.args.version }}` for `version` and
the version in `provides`. Keep `buildArg` on build-time inputs **even if the
Dockerfile never reads them**. It triggers descriptor expansion. Removing it
from [PHP](../../../php/php.yaml) passes YAML validation but breaks publication.

Declare runtime dependencies in `requires`. Limit network access and lifecycle
commands to the phase and user that need them. Keep install steps repeatable.

## Package the files

- Use `<kit>/<kit>.dockerfile` for build-time work. Start binary builds from
  `dhi.io/debian-base:trixie-dev AS build`. Use plain `FROM` so every stage runs
  on the target CPU. Don't force `$BUILDPLATFORM` or skip version checks.
- For direct downloads, verify actual release filenames. Map `TARGETARCH` and
  `TARGETVARIANT` to upstream names, and report `TARGETPLATFORM` on unsupported
  targets. Don't assume every `arm` binary supports ARMv6. Only declare args you use.
- Stage just the payload under `/out`. Use `0755` for downloaded executables.
  Preserve upstream skill permissions. If the agent can’t read a public skill
  tree, apply `chmod -R u=rwX,go=rX` to that directory only. Keep agent-writable
  paths owned by UID 1000.
  Finish with `FROM scratch` and `COPY --from=build /out/ /`. Put runtime ENV there.
- Check actual version output. Use `grep -Fxq` for a whole line, or isolate the
  version field first as in [Composer](../../../composer/composer.dockerfile).
  Test the pinned version and a near miss: `1.2.3` must not accept `1.2.30`.
- When the same release ships a skill, use a separate Alpine stage with
  `github-cli` and remote `gh skill install --pin` at the binary's tag. Pass
  `GH_TOKEN` via `buildSecret` and a required BuildKit secret mount, never ARG.
  Copy the skill into the final image and point `com.docker.sandbox/agent-skill@1`
  at its directory. Follow [gh-stack](../../../gh-stack/gh-stack.dockerfile).

## Verify

Add each kit to the sorted CI matrix, scope any required secret to its build,
and list every Dockerfile directory in [Dependabot](../../../.github/dependabot.yml).

From the repository root, use the [README](../../../README.md) build block starting
at `KIT=go`, substituting the kit name. Build **the YAML**, not just the Dockerfile.
Inspect the OCI layout with `kit-tck inspect`, then run `kit-tck validate` at
the CI-pinned version. Confirm the resolved version, provides and capabilities.

Report the exact targets tested. ARM64 CI does not prove other architectures or
lifecycle behavior. Leave live lifecycle checks to a manual disposable sbx;
never reset a working sandbox to test a kit.
