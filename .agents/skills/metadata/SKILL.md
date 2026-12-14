---
name: metadata
description: Edit and upload the App Store texts (name, subtitle, description, keywords, What's New, URLs, review contact, category) kept in appstore/metadata.
---

# App Store metadata

Texts live in `appstore/metadata/` (the deliver layout, which `asc migrate import` reads):

```
appstore/metadata/
  en-US/  fr-FR/ ...          one folder per App Store locale
    name.txt                  30 characters
    subtitle.txt              30
    keywords.txt              100 bytes, comma-separated, no spaces after commas
    description.txt           4000
    promotional_text.txt      170, can change without a new version
    release_notes.txt         What's New, 4000
    privacy_url.txt  support_url.txt  marketing_url.txt
  review_information/         App Review contact (name, email, phone) and notes
  copyright.txt
  primary_category.txt        App Store category ID, such as UTILITIES (`scripts/asc.sh categories list`)
```

Locale folder names are App Store Connect codes: `en-US`, `fr-FR`, `de-DE`, `es-ES`, `it`,
`ja`, `ko`, `pt-BR`, `zh-Hans`, `zh-Hant`. Adding a folder adds that language to the store page.

## Edit

1. Change the files. Plain text, no Markdown. Keep the brand name the same in every locale.
2. `scripts/validate_metadata.sh --for-upload` (fails on limits and `TODO`).

## Upload (ask first)

```sh
gh workflow run metadata.yml --ref main
```

or, with the API key in your environment, `scripts/appstore.sh metadata` on any OS.

Linux runner, a minute or two. It writes to the App Store version `APP_VERSION`, creating it if
needed. A version already in review or released is read-only: bump the version first.
