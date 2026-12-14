#!/usr/bin/env python3
"""Renames the Xcode target (HelloWorld) everywhere: folders, file names, project.yml,
Swift types, scripts, docs and APP_TARGET in app.env.

  python3 scripts/rename_app.py NoteBox
  python3 scripts/rename_app.py NoteBox --display-name "Note Box" --bundle-id com.me.notebox --team-id ABCDE12345

Run it once on a fresh copy of the template, then commit. The bundle ID, display name and
team ID live in app.env; the flags just fill them in.
"""
import argparse
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def current_target() -> str:
    text = (ROOT / "app.env").read_text(encoding="utf-8")
    match = re.search(r"^APP_TARGET=(\S+)", text, re.MULTILINE)
    return match.group(1) if match else "HelloWorld"


def set_env(key: str, value: str) -> None:
    path = ROOT / "app.env"
    text = path.read_text(encoding="utf-8")
    quoted = f'"{value}"' if " " in value else value
    text = re.sub(rf"^{key}=.*$", f"{key}={quoted}", text, flags=re.MULTILINE)
    path.write_text(text, encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("name")
    parser.add_argument("--display-name")
    parser.add_argument("--bundle-id")
    parser.add_argument("--team-id")
    args = parser.parse_args()

    old, new = current_target(), args.name
    if not re.fullmatch(r"[A-Z][A-Za-z0-9]*", new):
        print("Use letters and digits, starting with a capital letter (NoteBox).", file=sys.stderr)
        return 2
    if old != new:
        tracked = subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True).splitlines()
        for relative in tracked:
            path = ROOT / relative
            if not path.is_file() or path.suffix in {".png", ".jpg", ".zip"}:
                continue
            try:
                text = path.read_text(encoding="utf-8")
            except UnicodeDecodeError:
                continue
            if old in text:
                path.write_text(text.replace(old, new), encoding="utf-8")
        # Deepest paths first, so a folder is renamed after the files in it.
        for path in sorted(ROOT.rglob(f"*{old}*"), key=lambda p: len(p.parts), reverse=True):
            if ".git" in path.parts or not path.exists():
                continue
            path.rename(path.with_name(path.name.replace(old, new)))
        print(f"Renamed {old} to {new}.")
    if args.display_name:
        set_env("APP_DISPLAY_NAME", args.display_name)
    if args.bundle_id:
        set_env("APP_BUNDLE_ID", args.bundle_id)
    if args.team_id:
        set_env("APP_TEAM_ID", args.team_id)
    print("Check with scripts/lint.sh, then commit.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
