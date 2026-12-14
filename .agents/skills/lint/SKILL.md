---
name: lint
description: Run and fix the repository checks that need no Mac (SwiftLint strict, secrets, app.env, App Store metadata limits), on Linux, Windows or macOS.
---

# Lint

```sh
scripts/lint.sh            # everything
scripts/lint.sh --fix      # SwiftLint autocorrect first, then check
scripts/lint.sh --release  # also fail on TODO placeholders in fastlane/metadata
```

What it runs:

1. **SwiftLint `--strict`** with `.swiftlint.yml`. On Linux the script downloads
   `swiftlint-static` into `.tools/` (pin a version with `SWIFTLINT_VERSION` in app.env). Three
   rules need SourceKit and are skipped on Linux (`literal_expression_end_indentation`,
   `multiline_function_chains`, `statement_position`); they still run on macOS and in the
   Build & test workflow.
2. **`scripts/check_config.py`**: app.env keys are present and well formed.
3. **`scripts/check_no_secrets.sh`**: no keys, certificates or tokens tracked in git.
4. **`scripts/validate_metadata.py`**: App Store text length limits (name 30, subtitle 30,
   keywords 100 bytes, promotional text 170, description 4000).

## Fixing violations

- Fix the code, don't add `// swiftlint:disable` or relax `.swiftlint.yml`.
- Too long a file or type: split it, with extensions in separate files (`Thing+Feature.swift`).
- `empty_count`: use `isEmpty`, or rename a property that isn't a collection count.
- `identifier_name`: names of 2+ characters (`id`, `x`, `y` are allowed).

Lint must pass before every commit. CI runs the same script (Lint workflow on Linux, and the
first step of Build & test on macOS).
