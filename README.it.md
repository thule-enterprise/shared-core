# Thule Shared Core

Il motore logico, euristico e di normalizzazione condiviso per la suite di applicazioni a marchio **Thule**.

## 🚀 Panoramica

`thule-shared-core` è la libreria Flutter/Dart indipendente che incapsula tutta l'intelligenza di elaborazione, classificazione e interfaccia con i servizi esterni per i client della famiglia **Thule Scan**. Progettato con un'architettura modulare e disaccoppiata, lo Shared Core garantisce prestazioni elevate, resilienza e coerenza logica sulle piattaforme ufficialmente supportate e testate sul campo (**Android**, **Windows** e **Linux**).

## ⚙️ Architettura della Pipeline a Due Fasi

Il core implementa una pipeline ibrida avanzata per ottimizzare la velocità di risposta e minimizzare i costi e la latenza delle chiamate cloud:

1. **Fase 1 (Motore Euristico e Normalizzazione Locale):**
* Correzione ortografica e pulizia avanzata del testo estratto tramite dizionari JSON multilingua dedicati (`core.json`, `it.json`, `en.json`, `de.json`) per correggere gli errori tipici dei motori OCR.


* Gestione delle euristiche di base e preparazione del testo strutturato per le applicazioni client.


2. **Fase 2 (Vision Language Models - VLM & Fallback):**
* Interfacce astratte per l'interrogazione di provider multipli (Google Gemini, gateway OpenRouter per Claude, GPT, ecc.).


* Gestione nativa del failover e strategia **no-retry** per prevenire blocchi o rallentamenti in caso di rate-limit (es. errori 429) o sovraccarichi temporanei (es. errori 503).





## 🔌 Gestione OCR, Ricostruzione Spaziale e Plugin Nativi

Lo Shared Core astrae i motori OCR e la ricomposizione del testo per adattarsi alle capacità della piattaforma:

* **Ricostruzione Spaziale e Codici a Barre:** Il modulo `spatial_processor.dart` e i servizi in `lib/services/ocr/` non si limitano a normalizzare il testo per le euristiche, ma individuano ed estraggono con precisione anche i codici a barre lineari o bidimensionali (es. EAN-13, UPC) presenti sulle confezioni, anche in condizioni difficili su etichette curve o piegate. Nelle applicazioni client, il codice a barre estratto funge da chiave primaria univoca per interrogare in modo rapido e sicuro i database di prodotti esterni (come Open Food Facts).


* **Mobile & Windows 11:** Integrazione con SDK avanzati (ML Kit su mobile e API native WinRT su Windows 11) per letture ad alta precisione.


* **Windows Desktop (Plugin C++ Nativo):** Include il modulo dedicato `windows_ocr_plugin` sviluppato in C++ per la scansione nativa su Windows.


* **Provider OCR Cloud Opzionale (Azure OCR):** Supporto integrato per Azure OCR 3.2, configurabile quando serve quest'OCR via cloud.


* **Estensibilità e Contributi:** L'architettura dei plugin OCR è aperta e predisposta per future estensioni comunitarie (es. integrazione del framework *Vision* per macOS), pur rimanendo rigorosamente limitata e testata dal manutentore sulle piattaforme ufficiali supportate.

## 📁 Struttura del Repository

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

## 🛠️ Integrazione nei Client (`pubspec.yaml`)

Le applicazioni della suite (come *Thule Scan: Food*) possono includere lo Shared Core come dipendenza Git remota o tramite percorso locale in fase di sviluppo:

**Tramite Git Repository:**

```yaml
dependencies:
  shared_core:
    git:
      url: https://github.com/thule-enterprise/shared-core.git
      ref: main

  windows_ocr_plugin:
    git:
      url: https://github.com/thule-enterprise/shared-core.git
      path: windows_ocr_plugin

```

**In sviluppo locale (Workspace affiancato):**

```yaml
dependencies:
  shared_core:
    path: ../shared_core

  windows_ocr_plugin:
    path: ../shared_core/windows_ocr_plugin

```

## 📄 Contributi e Correzione OCR

Per le linee guida dettagliate sull'aggiunta di nuove lingue e sulla struttura dei file JSON in `assets/data/` dedicati alla correzione degli errori di lettura OCR, fare riferimento al file `LOCALIZATION.md`. Si ricorda che le logiche di trigger di dominio (es. alimentari, cosmetici, ecc.) risiedono invece nei repository specifici delle singole applicazioni client.


## 🛡️ Privacy, Telemetria e Gestione dei Dati

La suite **Thule** è progettata attorno ai principi di trasparenza, sovranità dei dati e assenza di tracciamento:

* **Zero Telemetria Proprietaria:** **Thule Enterprise** non raccoglie, non riceve e non memorizza alcun dato relativo alle installazioni dell'applicazione, alla frequenza d'uso o ai contenuti delle analisi e delle scansioni effettuate dagli utenti.
* **Elaborazione Locale Prioritaria:** L'analisi euristica, la correzione OCR e la ricerca tramite dizionari (Fase 1) avvengono interamente in locale sul dispositivo, senza alcuna trasmissione dati verso server proprietari.
* **Servizi Cloud di Terze Parti:** Nei casi in cui l'utente scelga liberamente di configurare ed attivare funzionalità cloud (motore Azure OCR per la Fase 1 o provider VLM come Google Gemini e OpenRouter per la Fase 2), la trasmissione delle immagini o dei testi avviene direttamente tra il dispositivo dell'utente e l'endpoint del provider selezionato tramite le chiavi API dell'utente. Per la gestione, la conservazione e la tutela dei dati inviati a tali servizi, si fa riferimento esclusivo alle rispettive note legali e informative sulla privacy dei singoli operatori:
  * [Informativa sulla Privacy di Google Cloud / Gemini](https://cloud.google.com/terms/cloud-privacy-notice)
  * [Informativa sulla Privacy di Microsoft Azure](https://privacy.microsoft.com/privacy-statement)
  * [Informativa sulla Privacy di OpenRouter](https://openrouter.ai/privacy)
