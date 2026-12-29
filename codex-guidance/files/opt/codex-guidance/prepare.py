"""Move only the recognized sbx/Codex guidance into on-demand references."""

import hashlib
import os
import re
import stat
import sys
import tempfile
from pathlib import Path

START = b"<!-- sbx:guidance start -->"
END = b"<!-- sbx:guidance end -->"
ROUTER_START = b"<!-- codex-guidance:router start -->"
ROUTER_END = b"<!-- codex-guidance:router end -->"
PREPARED = b"<!-- codex-guidance:prepared -->\n"
OPTIONAL_SECTIONS = {
    "git-workspace.md": (
        "CODEX_GUIDANCE_GIT_WORKSPACE_MODE",
        b"- Direct workspace edits reach the host; clones do not sync: git-workspace.md.\n",
    ),
    "dotnet-aspire.md": (
        "CODEX_GUIDANCE_DOTNET_ASPIRE_IPV6",
        b"- .NET Aspire IPv6: dotnet-aspire.md.\n",
    ),
}

# sbx v0.57.0 + sbx/codex:0.180.0 (see README for provenance).
PREFIX_SIZE = 19714
PREFIX_SHA256 = "54dc2d6cd796c15db36131b36a26b7855290ff3b131046eaaa28ded8bd7864ef"

# Inclusive lines in the observed default AGENTS.md; line 1 is START.
SECTIONS = {
    "environment.md": ((2, 92), (393, 403)),
    "network.md": ((101, 181),),
    "services.md": ((182, 243),),
    "dotnet-aspire.md": ((244, 274),),
    "github.md": ((275, 330),),
    "git-workspace.md": ((331, 367),),
    "codex.md": ((93, 100), (368, 383)),
    "packages.md": ((384, 392),),
}


def warn(message):
    print(f"codex-guidance: warning: {message}", file=sys.stderr)


def block(data, start, end):
    starts = list(re.finditer(rb"(?m)^" + re.escape(start) + rb"\n", data))
    ends = list(re.finditer(rb"(?m)^" + re.escape(end) + rb"(?:\n|$)", data))
    if len(starts) != 1 or len(ends) != 1 or starts[0].end() > ends[0].start():
        raise ValueError("unrecognized or ambiguous guidance markers")
    return starts[0].end(), ends[0].start()


def known(prefix):
    return len(prefix) == PREFIX_SIZE and hashlib.sha256(prefix).hexdigest() == PREFIX_SHA256


def references(prefix, omitted):
    if not known(prefix):
        raise ValueError("upstream guidance does not match the reviewed baseline")
    lines = prefix.splitlines(keepends=True)
    files = {"AGENTS.md.bak": prefix}
    for name, ranges in SECTIONS.items():
        if name in omitted:
            continue
        files[name] = b"".join(
            b"".join(lines[first - 2 : last - 1]) for first, last in ranges
        )
    return files


def regular_bytes(path):
    if path.is_symlink() or not path.is_file():
        raise ValueError(f"expected a regular file: {path.name}")
    return path.read_bytes()


def verify_files(directory, expected):
    if directory.is_symlink() or not directory.is_dir():
        raise ValueError("reference destination is not a regular directory")
    if {p.name for p in directory.iterdir()} != set(expected):
        raise ValueError("reference files are missing or unexpected")
    for name, content in expected.items():
        if regular_bytes(directory / name) != content:
            raise ValueError(f"unexpected contents in {name}")


def prepare_files(directory, expected):
    try:
        directory.mkdir(mode=0o700)
    except FileExistsError:
        # Recover an interrupted preparation only if all files match exactly.
        verify_files(directory, expected)
        return
    for name, content in expected.items():
        with (directory / name).open("xb") as file:
            file.write(content)


def replace_profile(profile, original, replacement):
    mode = stat.S_IMODE(profile.stat().st_mode)
    with tempfile.NamedTemporaryFile(dir=profile.parent, delete=False) as file:
        temporary = Path(file.name)
        try:
            file.write(replacement)
            file.flush()
            os.fchmod(file.fileno(), mode)
            os.fsync(file.fileno())
            if regular_bytes(profile) != original:
                raise ValueError("AGENTS.md changed during preparation")
            os.replace(temporary, profile)
        finally:
            temporary.unlink(missing_ok=True)


def main():
    home = Path(os.environ.get("CODEX_HOME", ""))
    if not home.is_absolute():
        warn("invalid CODEX_HOME; nothing changed")
        return 0
    omitted = set()
    for name, (env, _) in OPTIONAL_SECTIONS.items():
        value = os.environ.get(env, "true")
        if value not in ("true", "false"):
            warn(f"invalid {env}; nothing changed")
            return 0
        if value == "false":
            omitted.add(name)
    profile = home / "AGENTS.md"
    directory = home / "sbx-guidance"
    try:
        original = regular_bytes(profile)
        start, end = block(original, START, END)
        managed = original[start:end]
        router_start, router_end = block(managed, ROUTER_START, ROUTER_END)
        router = managed[router_start:router_end]
        if managed.startswith(PREPARED):
            if directory.is_symlink() or not directory.is_dir():
                raise ValueError("prepared reference directory is missing or unsafe")
            if known(managed[len(PREPARED) : len(PREPARED) + PREFIX_SIZE]):
                raise ValueError("upstream guidance reappeared after preparation")
            backup = regular_bytes(directory / "AGENTS.md.bak")
            verify_files(directory, references(backup, omitted))
            for name, (_, line) in OPTIONAL_SECTIONS.items():
                if router.count(line) != int(name not in omitted):
                    raise ValueError(f"prepared router differs from the requested setting for {name}")
            return 0
        prefix = managed[:PREFIX_SIZE]
        if not known(prefix) or router_start < PREFIX_SIZE:
            raise ValueError("upstream guidance does not match the reviewed baseline")
        if any(router.count(line) != 1 for _, line in OPTIONAL_SECTIONS.values()):
            raise ValueError("unrecognized router")
    except (OSError, ValueError) as error:
        warn(f"{error}; AGENTS.md left unchanged")
        return 0

    try:
        expected = references(prefix, omitted)
        prepare_files(directory, expected)
        verify_files(directory, expected)
        for name in omitted:
            router = router.replace(OPTIONAL_SECTIONS[name][1], b"", 1)
        managed = managed[:router_start] + router + managed[router_end:]
        replacement = original[:start] + PREPARED + managed[PREFIX_SIZE:] + original[end:]
        replace_profile(profile, original, replacement)
    except (OSError, ValueError) as error:
        print(f"codex-guidance: {error}; preparation failed", file=sys.stderr)
        return 1
    print("codex-guidance: prepared on-demand references")
    return 0


if __name__ == "__main__":
    sys.exit(main())
