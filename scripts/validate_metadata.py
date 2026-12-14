#!/usr/bin/env python3
"""Checks fastlane/metadata against App Store Connect's length limits.

  python3 scripts/validate_metadata.py               # limits; TODO placeholders are warnings
  python3 scripts/validate_metadata.py --for-upload  # TODO placeholders fail too (metadata workflow)
"""
import pathlib
import sys

FOR_UPLOAD = "--for-upload" in sys.argv[1:]
METADATA = pathlib.Path(__file__).resolve().parent.parent / "fastlane" / "metadata"
# Folders that aren't languages.
NOT_LOCALES = {"review_information", "trade_representative_contact_information", "app_clip_review_information"}
LIMITS = {
    "name.txt": 30,
    "subtitle.txt": 30,
    "keywords.txt": 100,
    "promotional_text.txt": 170,
    "description.txt": 4000,
    "release_notes.txt": 4000,
}
REQUIRED = ["name.txt", "subtitle.txt", "keywords.txt", "description.txt", "privacy_url.txt", "support_url.txt"]

locales = sorted(p for p in METADATA.iterdir() if p.is_dir() and p.name not in NOT_LOCALES)
errors = 0
for locale in locales:
    print(f"=== {locale.name}")
    for name in REQUIRED:
        if not (locale / name).exists():
            print(f"  ✗ missing {name}")
            errors += 1
    for path in sorted(locale.glob("*.txt")):
        text = path.read_text(encoding="utf-8").strip()
        limit = LIMITS.get(path.name)
        if limit is not None:
            # keywords: App Store Connect counts bytes.
            length = len(text.encode("utf-8")) if path.name == "keywords.txt" else len(text)
            mark = "✓" if length <= limit else "✗"
            print(f"  {mark} {path.name}: {length}/{limit}")
            errors += length > limit

placeholders = [
    str(path.relative_to(METADATA)) for path in sorted(METADATA.rglob("*.txt"))
    if path.read_text(encoding="utf-8").strip().startswith("TODO")
]
if placeholders:
    print(f"\n{'✗' if FOR_UPLOAD else '!'} Still TODO: {', '.join(placeholders)}")
    if FOR_UPLOAD:
        errors += len(placeholders)

if errors:
    print(f"\n❌ Metadata check failed ({errors} problem(s)).")
    sys.exit(1)
print(f"\n✅ Metadata OK in {len(locales)} locale(s).")
