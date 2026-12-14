#!/usr/bin/env python3
"""Lays an app's raw simulator screenshots out for App Store Connect, without cards.

  python3 scripts/raw_to_asc.py [--devices ipad,iphone] [--languages en,fr]

Reads screenshots/<family>/<model>/<language>/NN-Scene.png (scripts/screenshots.sh)
and writes, for each language asked (default: every language with a fastlane/metadata folder):

  dist/promo-screenshots/<family>/<language>/NN-Scene.png
  dist/asc-upload/<App Store locale>/<family>-NN-Scene.png   (fastlane deliver layout)

A scene a language has no capture of reuses the English one. Raw shots from the 6.9" iPhone
and the 13" iPad are already App Store sizes. For designed cards (caption, frame, background),
add your own step after this one that rewrites dist/asc-upload/.
"""

import argparse
import pathlib
import shutil
import sys

ASC_LOCALES = {
    "en": "en-US", "fr": "fr-FR", "es": "es-ES", "de": "de-DE", "it": "it", "pt-BR": "pt-BR",
    "ja": "ja", "ko": "ko", "zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant",
}
LANGUAGES = {locale: language for language, locale in ASC_LOCALES.items()}
RAW = pathlib.Path("screenshots")
PROMO = pathlib.Path("dist/promo-screenshots")
ASC = pathlib.Path("dist/asc-upload")


def metadata_languages() -> list[str]:
    metadata = pathlib.Path("fastlane/metadata")
    if not metadata.is_dir():
        return ["en"]
    found = [LANGUAGES[path.name] for path in sorted(metadata.iterdir()) if path.name in LANGUAGES]
    return found or ["en"]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--devices", default="ipad,iphone")
    parser.add_argument("--languages", default="")
    args = parser.parse_args()
    languages = [item for item in args.languages.split(",") if item] or metadata_languages()
    unknown = [language for language in languages if language not in ASC_LOCALES]
    if unknown:
        print(f"Unknown languages: {', '.join(unknown)} (known: {', '.join(ASC_LOCALES)}).", file=sys.stderr)
        return 2

    for directory in (PROMO, ASC):
        shutil.rmtree(directory, ignore_errors=True)
    copied = 0
    for family in [item for item in args.devices.split(",") if item]:
        models = sorted(path for path in (RAW / family).glob("*") if path.is_dir())
        if not models:
            print(f"No raw {family} screenshots in {RAW / family}.", file=sys.stderr)
            return 1
        # One model per family: the newest capture run's folder, if several exist.
        model = max(models, key=lambda path: path.stat().st_mtime)
        english = {path.name: path for path in (model / "en").glob("*.png")}
        for language in languages:
            own = {path.name: path for path in (model / language).glob("*.png")}
            for name in sorted(english | own):
                raw = own.get(name, english.get(name))
                promo = PROMO / family / language / name
                asc = ASC / ASC_LOCALES[language] / f"{family}-{name}"
                for target in (promo, asc):
                    target.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(raw, target)
                copied += 1
    if not copied:
        print("No raw screenshots to lay out.", file=sys.stderr)
        return 1
    print(f"Laid out {copied} screenshots in {ASC} for {', '.join(languages)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
