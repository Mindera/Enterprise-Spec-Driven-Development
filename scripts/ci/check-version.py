#!/usr/bin/env python3
"""Version hygiene for the espec toolkit.

Fails when VERSION is not X.Y.Z, when README.md does not show the same vX.Y.Z, when a command in the
README or the docs checks out another version, when the first entry of CHANGELOG.md is not
"## vX.Y.Z (YYYY-MM-DD)" for it, or, given a base ref, when files changed against that ref but VERSION
was not raised above it.
Run from anywhere: python3 scripts/ci/check-version.py [base-ref]
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SEMVER = re.compile(r"^(\d+)\.(\d+)\.(\d+)$")
CHECKOUT = re.compile(r"checkout (v\d+\.\d+\.\d+)")
ENTRY = re.compile(r"^## (v\d+\.\d+\.\d+)(.*)$", re.M)
DATED = re.compile(r"^ \(\d{4}-\d{2}-\d{2}\)$")


def parse(text):
    m = SEMVER.match(text.strip())
    return tuple(int(n) for n in m.groups()) if m else None


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def main() -> int:
    problems = []
    raw = (ROOT / "VERSION").read_text(encoding="utf-8")
    version = parse(raw)
    if not version:
        print(f"VERSION: '{raw.strip()}' is not X.Y.Z")
        return 1
    tag = "v" + ".".join(map(str, version))

    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    if f"badge/version-{tag}-" not in readme:
        problems.append(f"README.md: version badge does not show {tag}")
    if f"current version is **{tag}**" not in readme:
        problems.append(f"README.md: 'current version' line does not show {tag}")

    # A command that pins a version pins the one this toolkit is: an old tag in a guide is copied.
    for path in [ROOT / "README.md", *sorted((ROOT / "docs").rglob("*.md"))]:
        text = path.read_text(encoding="utf-8")
        for m in CHECKOUT.finditer(text):
            if m.group(1) != tag:
                line = text.count("\n", 0, m.start()) + 1
                problems.append(f"{path.relative_to(ROOT)}:{line}: checks out {m.group(1)}, not {tag}")

    changelog = ROOT / "CHANGELOG.md"
    entries = ENTRY.findall(changelog.read_text(encoding="utf-8")) if changelog.exists() else []
    if not any(name == tag for name, _ in entries):
        problems.append(f"CHANGELOG.md: no '## {tag}' entry")
    elif entries[0][0] != tag:
        problems.append(f"CHANGELOG.md: the first entry is {entries[0][0]}, not {tag}: the newest goes on top")
    elif not DATED.match(entries[0][1]):
        problems.append(f"CHANGELOG.md: write the entry as '## {tag} (YYYY-MM-DD)'")

    if len(sys.argv) > 1:
        base = sys.argv[1]
        changed = git("diff", "--name-only", f"{base}...HEAD").split()
        try:
            base_version = parse(git("show", f"{base}:VERSION"))
        except subprocess.CalledProcessError:
            base_version = None
        if changed and base_version and version <= base_version:
            problems.append(
                f"VERSION: {len(changed)} file(s) changed but version {tag} is not above "
                f"base v{'.'.join(map(str, base_version))}; bump Z"
            )

    for p in problems:
        print(p)
    print(f"version {tag}, {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
