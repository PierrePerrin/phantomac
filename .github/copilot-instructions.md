# Copilot instructions

Read `AGENTS.md` at the repository root first: it is the canonical guide for this repository
(layout, rules, commands). Task recipes are in `.claude/skills/<name>/SKILL.md`.

Key rules: never edit `*.xcodeproj` (generated from `project.yml`), settings live in `app.env`,
run `scripts/lint.sh` before committing, never start GitHub workflows unless asked, never commit
secrets, put user-facing strings in `HelloWorld/Resources/Localizable.xcstrings`.
