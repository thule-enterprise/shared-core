# Thule Shared Core - Localization and OCR Correction

This document describes the structure, syntax, and guidelines for managing normalization and spell-checking dictionaries inside `thule-shared-core`.

---

## 1. Purpose and Scope of JSON Files

The dictionary files in the Shared Core's `assets/data/` folder have a single, focused goal: **spell-checking and cleaning up typical artifacts produced by OCR engines** before text is processed by downstream modules.

* **Separation of Responsibilities:** These dictionaries **do not contain** classification logic, categories, or domain triggers. Those belong exclusively to individual client application repositories.

---

## 2. Dictionary Architecture (`assets/data/`)

The system uses a two-level structure:

* **`core.json` (Universal Rules):** Handles language-independent cross-cutting normalization (special symbols, units of measurement, number formats, and recurring characters).
* **Language Files (`it.json`, `en.json`, etc.):** Contain language-specific mappings across two main sections:
  1. `replacements`: Direct substitution map for static strings or known errors.
  2. `patterns`: Array of regular expressions (`regex`) for advanced cleanup of symbols, spacing, or complex alphanumeric patterns.

---

## 3. JSON Syntax Example

```json
{
  "lang": "it",
  "global_sanitizer": {
    "replacements": {
      "qea": "qua"
    },
    "patterns": [
      {
        "find": "[®™©·•]",
        "replace": "",
        "description": "Global removal of registration and trademark symbols"
      }
    ]
  }
}

```

---

## 4. Contribution Guidelines

1. **Create the file:** Add the language file in the `assets/data/` directory using the two-letter ISO code.
2. **Keep scope narrow:** Include only targeted fixes for verified OCR artifacts, avoiding general word lists or domain logic.
3. **Verify:** Run local tests to ensure regular expressions do not alter valid strings.
