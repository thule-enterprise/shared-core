# Thule Shared Core

The shared logic, heuristic, and normalization engine for the **Thule** suite of applications.

## 🚀 Overview

`thule-shared-core` is the standalone Flutter/Dart library that encapsulates processing, classification, and external service integration intelligence for the **Thule Scan** family of clients. Designed with a modular, decoupled architecture, the Shared Core delivers strong performance, resilience, and logical consistency across officially supported and field-tested platforms (**Android**, **Windows**, and **Linux**).

## ⚙️ Two-Stage Pipeline Architecture

The core implements a hybrid pipeline to optimize response speed while minimizing cloud call costs and latency:

1. **Stage 1 (Heuristic Engine & Local Normalization):**
   * Spell-checking and advanced cleanup of extracted text using dedicated multilingual JSON dictionaries (`core.json`, `it.json`, `en.json`, `de.json`) to fix common OCR engine errors.
   * Base heuristic handling and structured text preparation for client applications.

2. **Stage 2 (Vision Language Models - VLM & Fallback):**
   * Abstract interfaces for querying multiple providers (Google Gemini, OpenRouter gateway for Claude, GPT, and more).
   * Native failover handling and a **no-retry** strategy to prevent freezes or slowdowns during rate limits (e.g., 429 errors) or temporary overloads (e.g., 503 errors).

## 🔌 OCR Handling, Spatial Reconstruction & Native Plugins

The Shared Core abstracts OCR engines and text reconstruction to match platform capabilities:

* **Spatial Reconstruction & Barcodes:** `spatial_processor.dart` and the services under `lib/services/ocr/` not only normalize text for heuristics, but also accurately detect and extract linear or 2D barcodes (e.g., EAN-13, UPC) on packaging, even on curved or creased labels. In client applications, the extracted barcode serves as a unique primary key to query external product databases (such as Open Food Facts) quickly and reliably.
* **Mobile & Windows 11:** Integration with advanced SDKs (ML Kit on mobile and native WinRT APIs on Windows 11) for high-precision reading.
* **Windows Desktop (Native C++ Plugin):** Includes the dedicated `windows_ocr_plugin` module written in C++ for native scanning on Windows.
* **Optional Cloud OCR Provider (Azure OCR):** Built-in support for Azure OCR 3.2, configurable when cloud OCR is needed.
* **Extensibility & Contributions:** The OCR plugin architecture is open and ready for future community extensions (such as integrating Apple's *Vision* framework for macOS), while remaining strictly scoped and tested by the maintainer on officially supported platforms.

## 📁 Repository Structure

```text
shared_core/
├── assets/
│   └── data/
│       ├── core.json
│       ├── de.json
│       ├── en.json
│       └── it.json
├── lib/
│   ├── config/
│   ├── contracts/
│   │   └── product_processor.dart
│   ├── models/
│   │   ├── ocr_models.dart
│   │   └── scan_result.dart
│   └── services/
│       ├── app_preferences_service.dart
│       ├── config_service.dart
│       ├── ocr/
│       ├── secure_storage_service.dart
│       ├── sensor_service.dart
│       ├── spatial_processor.dart
│       ├── vision/
│       └── vision_service.dart
├── pubspec.yaml
└── windows_ocr_plugin/
    ├── lib/
    │   ├── windows_ocr_plugin.dart
    │   ├── windows_ocr_plugin_method_channel.dart
    │   └── windows_ocr_plugin_platform_interface.dart
    ├── windows/
    │   ├── CMakeLists.txt
    │   ├── windows_ocr_plugin.cpp
    │   └── windows_ocr_plugin.h
    └── pubspec.yaml

```


## 🛠️ Client Integration (`pubspec.yaml`)

Suite applications (such as *Thule Scan: Food*) can include the Shared Core as a remote Git dependency or via a local path during development:

**Via Git Repository:**

```yaml
dependencies:
  shared_core:
    git:
      url: [https://github.com/thule-enterprise/shared-core.git](https://github.com/thule-enterprise/shared-core.git)
      ref: main

  windows_ocr_plugin:
    git:
      url: [https://github.com/thule-enterprise/shared-core.git](https://github.com/thule-enterprise/shared-core.git)
      path: windows_ocr_plugin

```

**In Local Development (Side-by-Side Workspace):**

```yaml
dependencies:
  shared_core:
    path: ../shared_core

  windows_ocr_plugin:
    path: ../shared_core/windows_ocr_plugin

```

## 📄 Contributions & OCR Correction

For detailed guidelines on adding new languages and structuring JSON files in `assets/data/` for OCR reading error correction, refer to `LOCALIZATION.md`. Note that domain trigger logic (e.g., food, cosmetics, etc.) lives inside each individual client application repository.

## 🛡️ Privacy, Telemetry & Data Handling

The **Thule** suite is designed around transparency, data sovereignty, and zero tracking:

* **Zero Proprietary Telemetry:** **Thule Enterprise** does not collect, receive, or store any data regarding application installations, usage frequency, or the contents of user scans and analyses.
* **Local-First Processing:** Heuristic analysis, OCR correction, and dictionary lookups (Stage 1) run locally on the device, with no data sent to proprietary servers.
* **Third-Party Cloud Services:** Whenever a user freely chooses to configure and enable cloud features (the Azure OCR engine for Stage 1 or VLM providers such as Google Gemini and OpenRouter for Stage 2), images or text are sent directly between the user's device and the selected provider's endpoint using the user's own API keys. For data handling, retention, and protection of data sent to those services, refer exclusively to each provider's legal notices and privacy policies:
* [Google Cloud / Gemini Privacy Notice](https://cloud.google.com/terms/cloud-privacy-notice)
* [Microsoft Azure Privacy Statement](https://www.google.com/search?q=https://privacy.microsoft.com/privacy-statement)
* [OpenRouter Privacy Policy](https://openrouter.ai/privacy)
