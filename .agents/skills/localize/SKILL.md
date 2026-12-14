---
name: localize
description: Add a language to the app and its App Store page, or translate new strings in the String Catalog, without Xcode.
---

# Localize

## Translate app strings

`HelloWorld/Resources/Localizable.xcstrings` is JSON. Each key is the English text (format
specifiers for interpolations: `%lld` Int, `%@` String, `%f` Double):

```json
"Hats tipped: %lld" : {
  "localizations" : {
    "fr" : { "stringUnit" : { "state" : "translated", "value" : "Coups de chapeau : %lld" } }
  }
}
```

Add every new key with a translation for each language in `project.yml` `localizations`.
English needs no entry (the key is the English text) unless it has plural variations.
Keep the file valid JSON (`jq . HelloWorld/Resources/Localizable.xcstrings`, or any JSON validator).
Xcode adds keys it finds in code when it builds on a Mac; on Linux you add them by hand.

## Add a language

1. Add its code to `options.localizations` in `project.yml` (`de`, `es`, `ja`, `zh-Hans`...).
2. Add a translation for every key in `Localizable.xcstrings`.
3. App Store page: copy `appstore/metadata/en-US/` to the store locale folder (`de-DE`,
   `es-ES`, `ja`, `zh-Hans`...) and translate each file within the limits (metadata skill).
4. Screenshots in that language: add it to the Screenshots workflow `languages` input.
5. `scripts/lint.sh`.
