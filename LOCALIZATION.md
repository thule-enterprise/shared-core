# Thule Shared Core - Localizzazione e Correzione OCR

Questo documento descrive la struttura, la sintassi e le linee guida per la gestione dei dizionari di normalizzazione e correzione ortografica all'interno di `thule-shared-core`.

---

## 1. Scopo e Perimetro dei File JSON

I file di dizionario presenti nella cartella `assets/data/` dello Shared Core hanno un obiettivo unico e mirato: **la correzione ortografica e la pulizia dei refusi tipici prodotti dai motori OCR** prima che il testo venga elaborato dai moduli successivi.

* **Separazione delle Responsabilità:** Questi dizionari **non contengono** logiche di classificazione, categorie o trigger di dominio. Tali logiche appartengono esclusivamente ai repository delle singole applicazioni client.

---

## 2. Architettura dei Dizionari (`assets/data/`)

Il sistema adotta una struttura a due livelli:

* **`core.json` (Regole Universali):** Gestisce la normalizzazione trasversale indipendente dalla lingua (simboli speciali, unità di misura, formati numerici e caratteri ricorrenti).
* **File di Lingua (`it.json`, `en.json`, ecc.):** Contengono le mappature specifiche per la singola lingua attraverso due sezioni principali:
  1. `replacements`: Tabella di sostituzione diretta per stringhe statiche o errori noti.
  2. `patterns`: Array di espressioni regolari (`regex`) per la pulizia avanzata di simboli, spaziature o pattern alfanumerici complessi.

---

## 3. Esempio di Sintassi JSON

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
        "description": "Rimozione globale di simboli di registro e trademark"
      }
    ]
  }
}
```

---

## 4. Linee Guida per i Contributi

1. **Crea il file:** Aggiungi il file di lingua nella directory `assets/data/` usando il codice ISO a due lettere.
2. **Limita lo scope:** Inserisci esclusivamente correzioni mirate a refusi OCR accertati, evitando dizionari di termini generali o logiche di dominio.
3. **Verifica:** Esegui i test locali per validare che le espressioni regolari non alterino stringhe corrette.

