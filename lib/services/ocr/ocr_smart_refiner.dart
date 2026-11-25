class SmartProductData {
  final String? barcode;
  final String? productName;
  final String fullText;
  final Map<String, double> nutrients;

  SmartProductData({
    this.barcode,
    this.productName,
    required this.fullText,
    this.nutrients = const {},
  });
}

class OcrSmartRefiner {
  static const double rowThreshold = 25.0;

  // Mappa unificata della configurazione (contiene global_sanitizer)
  Map<String, dynamic>? _coreConfig;

  // Setter pulito per agganciare la mappa di configurazione
  void setCoreConfig(Map<String, dynamic>? config) {
    _coreConfig = config;
  }

  // Mantenuto per compatibilità strutturale della firma
  void setLanguageConfig(Map<String, dynamic>? config) {
    // Se necessario in futuro, usa la stessa configurazione unificata
  }

  SmartProductData refine(List<Map<dynamic, dynamic>> words) {
    if (words.isEmpty) return SmartProductData(fullText: "");

    final normalizedWords = words.map((w) {
      var newW = Map<dynamic, dynamic>.from(w);
      String rawText = newW['text'].toString();

      // Applichiamo la catena di montaggio della pulizia guidata dai dati
      String text = _basicNormalization(rawText);

      newW['text'] = text;
      return newW;
    }).toList();

    return _process(normalizedWords);
  }

String _basicNormalization(String text) {
    String processed = text.trim();

    // Sfruttiamo la mappa passata dal ConfigService per applicare il global_sanitizer
    if (_coreConfig != null && _coreConfig!['global_sanitizer'] != null) {
      final globalSanitizer = _coreConfig!['global_sanitizer'] as Map<String, dynamic>;

      // 1. Sostituzioni lineari protette per la gestione multilingua
      if (globalSanitizer['replacements'] != null) {
        final replacements = globalSanitizer['replacements'] as Map<String, dynamic>;
        replacements.forEach((key, value) {

          // Se la chiave è una stringa puramente alfabetica (es. "ug", "mq", "UG"),
          // applichiamo un vincolo per evitare di sovrascrivere frazioni di parole sane.
          if (RegExp(r'^[a-zA-Z]+$').hasMatch(key)) {
            // (?<![a-zA-Z]) significa: non preceduto da una lettera
            // (?![a-zA-Z]) significa: non seguito da una lettera
            final safeRegex = RegExp('(?<![a-zA-Z])$key(?![a-zA-Z])');
            processed = processed.replaceAll(safeRegex, value.toString());
          } else {
            // Per i simboli speciali (\u00B5, !, ℃) il replaceAll lineare è sicuro al 100%
            processed = processed.replaceAll(key, value.toString());
          }
        });
      }

      // 2. Pattern Regex ("patterns" del JSON)
      if (globalSanitizer['patterns'] != null) {
        final patterns = globalSanitizer['patterns'] as List<dynamic>;
        for (var p in patterns) {
          final patternMap = p as Map<String, dynamic>;
          final String findStr = patternMap['find'].toString();
          final String replaceStr = patternMap['replace'].toString();
          final bool caseSensitive = patternMap['caseSensitive'] as bool? ?? true;

          // Abilitiamo unicode: true per garantire la compatibilità con i diacritici europei
          final regExp = RegExp(findStr, caseSensitive: caseSensitive, unicode: true);
          processed = processed.replaceAll(regExp, replaceStr);
        }
      }
    } else {
      // Fallback minimale di sicurezza a codice intatto se la mappa non è ancora iniettata
      processed = processed.replaceAll('!', 'i');
    }

    return processed;
  }

  SmartProductData _process(List<Map<dynamic, dynamic>> words) {
    // 1. BONIFICA TOTALE IMMEDIATA
    for (var w in words) {
      String originalText = w['text'].toString();
      // Applichiamo la sanificazione locale guidata dai dati del JSON
      w['text'] = _basicNormalization(originalText);
    }

    if (words.isEmpty) return SmartProductData(fullText: "");

    String? detectedBarcode = _findBarcode(words);
    String? detectedName = _extractProductName(words);

    // ... [Logica di ordinamento e raggruppamento in righe invariata] ...
    List<Map<dynamic, dynamic>> sortedWords = List.from(words);
    sortedWords.sort((a, b) => (a['y'] as num).compareTo(b['y'] as num));

    List<List<Map<dynamic, dynamic>>> rows = [];
    for (var word in sortedWords) {
      bool foundRow = false;
      double currentY = (word['y'] as num).toDouble();
      for (var row in rows) {
        double rowY =
            row.map((w) => (w['y'] as num).toDouble()).reduce((a, b) => a + b) /
                row.length;
        if ((currentY - rowY).abs() < rowThreshold) {
          row.add(word);
          foundRow = true;
          break;
        }
      }
      if (!foundRow) rows.add([word]);
    }

    // 🎯 IL PUNTO CRUCIALE: Ricostruzione del testo riga per riga
    StringBuffer buffer = StringBuffer();
    for (var row in rows) {
      row.sort((a, b) => (a['x'] as num).compareTo(b['x'] as num));
      String line = row.map((w) => w['text'].toString()).join(" ");
      print("RIGA NEL CICLO: $line");

      // Applichiamo la normalizzazione sulla riga intera ricostruita
      String normalizedLine = _basicNormalization(line).toLowerCase();
      buffer.writeln(normalizedLine);
    }

    String finalFullText = buffer.toString().trim();

    final detectedNutrients = _extractNutrients(finalFullText);
    detectedBarcode ??= _findBarcodeInText(finalFullText);

    print(
        "✅ [REFINER SUCCESS] Restituisco ${finalFullText.length} caratteri. Microgrammi rilevati (standardizzati): ${'mcg'.allMatches(finalFullText).length}");
    return SmartProductData(
      barcode: detectedBarcode,
      productName: detectedName,
      fullText: finalFullText,
      nutrients: detectedNutrients,
    );
  }

  String? _extractProductName(List<Map<dynamic, dynamic>> words) {
    if (words.isEmpty) return null;

    double maxHeight = 0;
    for (var w in words) {
      final h = w['height'];
      if (h != null) {
        double currentH = (h as num).toDouble();
        if (currentH > maxHeight) maxHeight = currentH;
      }
    }

    if (maxHeight == 0) return null;

    List<Map<dynamic, dynamic>> titleCandidates = words.where((w) {
      final h = w['height'];
      final y = w['y'];
      if (h == null || y == null) return false;
      double currentH = (h as num).toDouble();
      return currentH >= (maxHeight * 0.8);
    }).toList();

    if (titleCandidates.isEmpty) return null;

    titleCandidates.sort((a, b) {
      int cmpY = (a['y'] as num? ?? 0).compareTo(b['y'] as num? ?? 0);
      if (cmpY != 0) return cmpY;
      return (a['x'] as num? ?? 0).compareTo(b['x'] as num? ?? 0);
    });

    double firstY = (titleCandidates.first['y'] as num? ?? 0).toDouble();
    return titleCandidates
        .where((w) =>
            (((w['y'] as num? ?? 0).toDouble()) - firstY).abs() < rowThreshold)
        .map((w) => w['text']?.toString() ?? "")
        .join(" ");
  }

  String? _findBarcode(List<Map<dynamic, dynamic>> words) {
    final RegExp eanRegExp = RegExp(r'\d{8,13}');
    for (var w in words) {
      String cleanText = _sanitizeNumericString(w['text'].toString());
      Iterable<Match> matches = eanRegExp.allMatches(cleanText);
      for (var match in matches) {
        String candidate = match.group(0)!;
        if ((candidate.length == 8 || candidate.length == 13) &&
            _isValidEAN(candidate)) {
          return candidate;
        }
      }
    }
    return null;
  }

  Map<String, double> _extractNutrients(String text) {
    Map<String, double> results = {};

    double? parseValue(String val) {
      String clean = val
          .replaceAll(',', '.')
          .replaceAll('p', '.')
          .replaceAll(RegExp(r'[^0-9.]'), '')
          .trim();
      return double.tryParse(clean);
    }

    final kcalReg = RegExp(r'(?:(\d+)\s*kcal)|(?:kcal\s*[:\-\s]?\s*(\d+))',
        caseSensitive: false);
    var kcalMatch = kcalReg.firstMatch(text);
    if (kcalMatch != null) {
      String val = kcalMatch.group(1) ?? kcalMatch.group(2)!;
      results['kcal'] = parseValue(val) ?? 0.0;
    }

    final mapping = {
      'grassi': r'(?:grassi|masti|fat|lipidi)',
      'carboidrati': r'(?:carboidrati|carbohydrate|carbo)',
      'proteine': r'(?:proteine|protein|proteines)',
      'sale': r'(?:sale|salt|salz|sodium|sol\s*\(g\)|kuhinjska\s*sol)',
    };

    mapping.forEach((key, pattern) {
      final reg = RegExp(pattern + r'[\s:\-]*(\d+[.,]?\d*)\s*g\b',
          caseSensitive: false);

      var match = reg.firstMatch(text);
      if (match != null) {
        results[key] = parseValue(match.group(1)!) ?? 0.0;
      }
    });

    // Intercettiamo stabilmente mcg dopo la normalizzazione guidata dal JSON
    final supplementReg =
        RegExp(r'(\d+[.,]?\d*)\s*(mg|mcg)\b', caseSensitive: false);

    Iterable<Match> supplementMatches = supplementReg.allMatches(text);
    for (var m in supplementMatches) {
      double? val = parseValue(m.group(1)!);
      String currentUnit = m.group(2)!;

      if (val != null) {
        if (currentUnit.toLowerCase() == 'mcg') {
          // Gestione ordinata dei microgrammi standardizzati
        }
      }
    }

    final alcReg =
        RegExp(r'(?:alc|vol)\.?\s*(\d+[.,]?\d*)\s*%?', caseSensitive: false);
    var alcMatch = alcReg.firstMatch(text);
    if (alcMatch != null) {
      results['alcol'] = parseValue(alcMatch.group(1)!) ?? 0.0;
    }

    return results;
  }

  String? _findBarcodeInText(String text) {
    String cleanText = text.replaceAll(RegExp(r'[il|!L\/]'), '');

    final RegExp looseRegExp = RegExp(r'\b\d[\d\s]{6,16}\d\b');
    Iterable<Match> matches = looseRegExp.allMatches(cleanText);

    for (var match in matches) {
      String candidate = match.group(0)!.replaceAll(RegExp(r'\s+'), '');

      if ((candidate.length == 8 ||
              candidate.length == 12 ||
              candidate.length == 13) &&
          _isValidEAN(candidate)) {
        print("✅ [BARCODE DEBUG]: Agganciato: $candidate");
        return candidate;
      }

      if (candidate.length == 12) {
        List<String> commonPrefixes = ['0', '8', '1'];
        for (var prefix in commonPrefixes) {
          String fixed = prefix + candidate;
          if (_isValidEAN(fixed)) {
            print("🔧 [BARCODE DEBUG]: RIPARAZIONE RIUSCITA! Prefisso '$prefix' aggiunto: $fixed");
            return fixed;
          }
        }
      }

      print("⚠️ [BARCODE DEBUG]: Scartato -> '$candidate' (L: ${candidate.length})");
    }
    return null;
  }

  String _sanitizeNumericString(String input) {
    String clean = input.replaceAll(RegExp(r'\s+'), '');
    return clean.replaceAll(RegExp(r'[il|!L\/]'), '');
  }

  bool _isValidEAN(String code) {
    try {
      int sum = 0;
      List<int> digits = code.split('').map(int.parse).toList();
      int checkDigit = digits.removeLast();
      List<int> reversedDigits = digits.reversed.toList();
      for (int i = 0; i < reversedDigits.length; i++) {
        sum += reversedDigits[i] * (i % 2 == 0 ? 3 : 1);
      }
      return (10 - (sum % 10)) % 10 == checkDigit;
    } catch (e) {
      return false;
    }
  }
}
