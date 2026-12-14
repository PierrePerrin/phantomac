#!/usr/bin/env python3
"""Copies the agent skills from .agents/skills/ (the one place to edit them) to the folders
other coding agents look in.

  python3 scripts/sync_skills.py          # copy
  python3 scripts/sync_skills.py --check  # fail when a copy differs (scripts/lint.sh runs this)

  .agents/skills/   Codex, Antigravity and other Agent Skills tools   (source)
  .claude/skills/   Claude Code                                       (copy)
  .github/skills/   GitHub Copilot                                    (copy)

Copies, not symlinks: symlinks break on Windows checkouts without core.symlinks.
"""
import filecmp
import pathlib
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / ".agents" / "skills"
COPIES = [ROOT / ".claude" / "skills", ROOT / ".github" / "skills"]


def differences(left: pathlib.Path, right: pathlib.Path) -> list[str]:
    if not right.is_dir():
        return [f"{right.relative_to(ROOT)} is missing"]
    found = []
    compare = filecmp.dircmp(left, right)
    found += [f"{right.relative_to(ROOT)}/{name} is missing" for name in compare.left_only]
    found += [f"{right.relative_to(ROOT)}/{name} should not exist" for name in compare.right_only]
    _, mismatch, errors = filecmp.cmpfiles(left, right, compare.common_files, shallow=False)
    found += [f"{right.relative_to(ROOT)}/{name} differs" for name in mismatch + errors]
    for name in compare.common_dirs:
        found += differences(left / name, right / name)
    return found


def main() -> int:
    if "--check" in sys.argv[1:]:
        problems = [line for copy in COPIES for line in differences(SOURCE, copy)]
        for line in problems:
            print(f"✗ {line}")
        if problems:
            print("Edit skills in .agents/skills/ only, then run: python3 scripts/sync_skills.py")
            return 1
        print(f"✅ Skill copies match .agents/skills ({len(list(SOURCE.iterdir()))} skills).")
        return 0
    for copy in COPIES:
        shutil.rmtree(copy, ignore_errors=True)
        shutil.copytree(SOURCE, copy)
        print(f"Copied .agents/skills to {copy.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
