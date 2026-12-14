# Copilot instructions

Read `AGENTS.md` at the repository root first: it is the guide for every coding agent in this
repository (layout, rules, commands). Skills are in `.github/skills/` (copies of
`.agents/skills/`; edit the originals and run `python3 scripts/sync_skills.py`).

Key rules: never edit `*.xcodeproj` (generated from `project.yml`), settings live in `app.env`,
run `scripts/lint.sh` before committing, never start GitHub workflows unless asked, never commit
secrets, put user-facing strings in `HelloWorld/Resources/Localizable.xcstrings`. On a fresh copy
(`com.example` bundle ID in `app.env`), offer the onboarding skill.
