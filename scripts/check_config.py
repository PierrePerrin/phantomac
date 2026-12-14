#!/usr/bin/env python3
"""Checks app.env: every key is there and well formed.

  python3 scripts/check_config.py            # lint: an empty APP_TEAM_ID is only a warning
  python3 scripts/check_config.py --release  # signing and uploads: the team ID is required,
                                             # and the example bundle ID is refused
"""
import pathlib
import re
import sys

RELEASE = "--release" in sys.argv[1:]
ROOT = pathlib.Path(__file__).resolve().parent.parent

values = {}
for line in (ROOT / "app.env").read_text(encoding="utf-8").splitlines():
    match = re.match(r"^([A-Z][A-Z0-9_]*)=(.*)$", line)
    if match:
        values[match.group(1)] = match.group(2).strip().strip('"')

checks = {
    "APP_TARGET": (r"^[A-Za-z][A-Za-z0-9]*$", "letters and digits, starting with a letter"),
    "APP_DISPLAY_NAME": (r"^.{1,30}$", "1 to 30 characters"),
    "APP_BUNDLE_ID": (r"^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$", "reverse-DNS, like com.yourname.app"),
    "APP_VERSION": (r"^\d+\.\d+\.\d+$", "semver, like 1.0.0"),
    "IOS_DEPLOYMENT_TARGET": (r"^\d+\.\d+$", "like 26.0"),
    "SIGNING_MODE": (r"^(api|match)$", "api or match"),
}
errors, warnings = [], []
for key, (pattern, hint) in checks.items():
    if key not in values:
        errors.append(f"{key} is missing")
    elif not re.match(pattern, values[key]):
        errors.append(f"{key}={values[key]!r} should be {hint}")

team = values.get("APP_TEAM_ID", "")
if team and not re.match(r"^[A-Z0-9]{10}$", team):
    errors.append(f"APP_TEAM_ID={team!r} should be 10 uppercase letters and digits")
elif not team:
    (errors if RELEASE else warnings).append("APP_TEAM_ID is empty (needed to sign and upload)")

if values.get("APP_BUNDLE_ID", "").startswith("com.example."):
    (errors if RELEASE else warnings).append("APP_BUNDLE_ID is still the example (com.example.*)")

target = values.get("APP_TARGET", "")
if target and not (ROOT / target).is_dir():
    errors.append(f"APP_TARGET={target} but there is no {target}/ folder (use scripts/rename_app.py)")

for line in warnings:
    print(f"! {line}")
for line in errors:
    print(f"✗ {line}")
if errors:
    sys.exit(1)
print(f"✅ app.env OK: {values.get('APP_DISPLAY_NAME')} {values.get('APP_VERSION')} ({values.get('APP_BUNDLE_ID')})")
