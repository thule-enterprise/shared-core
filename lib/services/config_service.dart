import 'dart:convert';
import 'package:flutter/services.dart';

class DomainEvaluation {
  final String detectedDomain;
  final int confidenceScore;
  final bool isPertinent;

  DomainEvaluation({
    required this.detectedDomain,
    required this.confidenceScore,
    required this.isPertinent,
  });
}

class ConfigService {
  static final ConfigService _instance = ConfigService._internal();
  factory ConfigService() => _instance;
  ConfigService._internal();

  final Map<String, String> _globalReplacements = {};
  final List<Map<String, dynamic>> _patterns = [];
  final Map<String, dynamic> _domainLogic = {};
  final Map<String, dynamic> _contextRules = {};

  // Strutture V2.0 per i Brand e i Trigger Tecnici Industriali
  final Map<String, dynamic> _brandsMaster = {};
  final List<String> _foodIndicators = [];

  bool _isLoaded = false;
  bool _debugMode = true;

  bool get isLoaded => _isLoaded;

  /// Espone le regole di contesto per la raffinazione semantica (fallback su _domainLogic se _contextRules è vuota)
  Map<String, dynamic> get contextRules => _contextRules.isNotEmpty ? _contextRules : _domainLogic;

  /// Espone i brand decodificati verso il BrandManager dell'app specifica
  Map<String, dynamic> get brandsMaster => _brandsMaster;

  void setDebugMode(bool enabled) {
    _debugMode = enabled;
  }

  /// 🌟 METODO PER L'INIEZIONE DEL SANITIZER (Invocato da main.dart)
  void injectSanitizer(Map<String, dynamic> sanitizerData) {
    if (sanitizerData['replacements'] != null && sanitizerData['replacements'] is Map) {
      final Map<dynamic, dynamic> reps = sanitizerData['replacements'];
      reps.forEach((key, value) {
        _globalReplacements[key.toString()] = value.toString();
      });
    }

    if (sanitizerData['patterns'] != null && sanitizerData['patterns'] is List) {
      final List<dynamic> pats = sanitizerData['patterns'];
      for (var p in pats) {
        if (p is Map) {
          _patterns.add({
            'find': p['find'].toString(),
            'replace': p['replace'].toString(),
            'caseSensitive': p['caseSensitive'] ?? true,
          });
        }
      }
    }

    if (_debugMode) {
      print('[CONFIG][SANITIZER] Iniettate regole di sanificazione. Replacements correnti: ${_globalReplacements.length}, Patterns correnti: ${_patterns.length}');
    }
  }

  /// 🌟 METODO PER L'INIEZIONE DELLE REGOLE DI CONTESTO (Invocato da main.dart)
  void injectContextRules(Map<String, dynamic> rules) {
    rules.forEach((key, value) {
      if (_contextRules.containsKey(key) && _contextRules[key] is Map && value is Map) {
        (_contextRules[key] as Map).addAll(value as Map);
      } else {
        _contextRules[key] = value;
      }
    });

    if (_debugMode) {
      print('[CONFIG][CONTEXT] Iniettate regole di contesto. Domini/Regole correnti: ${_contextRules.keys.toList()}');
    }
  }

  /// 🌟 METODO DI INIEZIONE MULTILINGUA PROTETTIVO
  void injectDomainLogic(Map<String, Map<String, int>> cumulativeLogic) {
    cumulativeLogic.forEach((domainKey, triggersMap) {

      // 1. Inizializzazione protetta del dominio
      if (!_domainLogic.containsKey(domainKey)) {
        int initialBias = 0;
        int initialThreshold = 50;

        if (domainKey == 'food') {
          initialBias = 25;
          initialThreshold = 50;
        }

        _domainLogic[domainKey] = {
          'bias': initialBias,
          'threshold': initialThreshold,
          'triggers': <String, int>{},
          'conditional_triggers': <String, dynamic>{}
        };
      }

      // 2. CONSERVAZIONE DEI PARAMETRI STRUTTURALI
      final int existingBias = _domainLogic[domainKey]['bias'] ?? 0;
      final int existingThreshold = _domainLogic[domainKey]['threshold'] ?? 50;

      _domainLogic[domainKey]['bias'] = existingBias;
      _domainLogic[domainKey]['threshold'] = existingThreshold;

      // 3. Unione dei trigger standard
      final Map<String, int> currentTriggers =
          Map<String, int>.from(_domainLogic[domainKey]['triggers'] ?? {});

      triggersMap.forEach((word, weight) {
        if (currentTriggers.containsKey(word)) {
          if (weight > currentTriggers[word]!) {
            currentTriggers[word] = weight;
          }
        } else {
          currentTriggers[word] = weight;
        }
      });

      _domainLogic[domainKey]['triggers'] = currentTriggers;
    });

    if (_debugMode) {
      print('[CONFIG][MULTILINGUAL] Iniettata logica cumulativa nel motore semantico core. Domini aggiornati: ${_domainLogic.keys.toList()}');
      _domainLogic.forEach((domain, data) {
        print('[CONFIG][DEBUG_PARAMETRI] Dominio: $domain -> Bias: ${data['bias']}, Threshold: ${data['threshold']}');
      });
    }
  }

  /// 🌟 METODO DI INIEZIONE CONDIZIONALE SPECULARE (Per attivare gli ausiliari)
  void injectConditionalLogic(Map<String, Map<String, dynamic>> cumulativeConditional) {
    cumulativeConditional.forEach((domainKey, conditionalMap) {

      // 1. Inizializzazione protetta del dominio se non esiste
      if (!_domainLogic.containsKey(domainKey)) {
        int initialBias = 0;
        int initialThreshold = 50;

        if (domainKey == 'food') {
          initialBias = 25;
          initialThreshold = 50;
        }

        _domainLogic[domainKey] = {
          'bias': initialBias,
          'threshold': initialThreshold,
          'triggers': <String, int>{},
          'conditional_triggers': <String, dynamic>{}
        };
      }

      // 2. CONSERVAZIONE DEI PARAMETRI STRUTTURALI
      final int existingBias = _domainLogic[domainKey]['bias'] ?? 0;
      final int existingThreshold = _domainLogic[domainKey]['threshold'] ?? 50;

      _domainLogic[domainKey]['bias'] = existingBias;
      _domainLogic[domainKey]['threshold'] = existingThreshold;

      // 3. Unione dei trigger condizionali (Ausiliari)
      final Map<String, dynamic> currentConditionals =
          Map<String, dynamic>.from(_domainLogic[domainKey]['conditional_triggers'] ?? {});

      conditionalMap.forEach((key, value) {
        currentConditionals[key] = value;
      });

      _domainLogic[domainKey]['conditional_triggers'] = currentConditionals;
    });

    if (_debugMode) {
      print('[CONFIG][MULTILINGUAL] Iniettata logica CONDIZIONALE cumulativa nel motore core.');
      _domainLogic.forEach((domain, data) {
        final Map? conds = data['conditional_triggers'] as Map?;
        print('[CONFIG][DEBUG_AUSILIARI] Dominio: $domain -> Regole condizionali attive: ${conds?.length ?? 0}');
      });
    }
  }

  /// Caricamento sequenziale: unisce gli asset strutturali fissi con quelli dinamici/nazionali
  Future<void> initialize({
    required List<String> appAssets,
    List<String> dynamicCoreAssets = const [],
  }) async {
    // 1. Lista fissa e legittima degli asset strutturali dello Shared Core
    final List<String> fixedCoreAssets = const [
      'assets/data/core.json',
    ];

    // 2. Unione dei file fissi del core con quelli dinamici/nazionali (es. it.json, en.json)
    final List<String> totalCoreAssets = [
      ...fixedCoreAssets,
      ...dynamicCoreAssets,
    ];

    // 3. Ciclo di caricamento degli asset del Core (con prefisso del package)
    for (String path in totalCoreAssets) {
      try {
        final String response =
            await rootBundle.loadString('packages/shared_core/$path');
        _mergeConfig(json.decode(response));
        if (_debugMode) print('[CONFIG][VERBOSE] Caricato asset Core: $path');
      } catch (e) {
        print('[CONFIG][ERROR] Errore asset Core $path: $e');
      }
    }

    // 4. Ciclo di caricamento degli asset dell'App (caricamento diretto)
    for (String path in appAssets) {
      try {
        final String response = await rootBundle.loadString(path);
        _mergeConfig(json.decode(response));
        if (_debugMode) print('[CONFIG][VERBOSE] Caricato asset App: $path');
      } catch (e) {
        print('[CONFIG][ERROR] Errore asset App $path: $e');
      }
    }

    _isLoaded = true;
    if (_debugMode)
      print('[CONFIG][VERBOSE] Inizializzazione completata con successo.');
  }

  /// UNICA LOGICA DI MERGE CENTRALIZZATA
  void _mergeConfig(Map<String, dynamic> data) {
    if (data.containsKey('domain_logic') && data['domain_logic']['media'] != null) {
      print('[DEBUG_LOAD_RAW] Dati incoming per dominio "media": ${data['domain_logic']['media']['conditional_triggers']}');
    } else {
      print('[DEBUG_LOAD_RAW] Dati "media" non trovati in questo file JSON.');
    }

    if (_debugMode)
      print('[CONFIG][DEBUG] Avviato _mergeConfig. Chiavi trovate nel JSON: ${data.keys.join(', ')}');

    // 1. Merge del Sanitizer
    final sanitizer = data['global_sanitizer'];
    if (sanitizer != null) {
      injectSanitizer(sanitizer);
    }

    // 2. Merge della Logica di Dominio
    if (data['domain_logic'] != null) {
      Map<String, dynamic> domainLogicData = Map<String, dynamic>.from(data['domain_logic']);

      domainLogicData.forEach((domainKey, value) {
        print('[DEBUG_FILE_CONTENT] Analisi chiavi per $domainKey: ${value.keys.toList()}');

        if (!_domainLogic.containsKey(domainKey)) {
          _domainLogic[domainKey] = {
            'bias': value['bias'] ?? 0,
            'threshold': value['threshold'] ?? 50,
            'triggers': value['triggers'] != null
                ? Map<String, int>.from(value['triggers'])
                : <String, int>{},
            'conditional_triggers': value['conditional_triggers'] != null
                ? Map<String, dynamic>.from(value['conditional_triggers'])
                : <String, dynamic>{},
          };
        } else {
          final Map<String, dynamic> existingDomain = _domainLogic[domainKey];

          if (value['triggers'] != null) {
            final incomingTriggers = Map<String, int>.from(value['triggers']);
            if (incomingTriggers.isNotEmpty) {
              if (existingDomain['triggers'] == null) {
                existingDomain['triggers'] = <String, int>{};
              }
              (existingDomain['triggers'] as Map).addAll(incomingTriggers);
            }
          }

          if (value['conditional_triggers'] != null) {
            final incomingConditionals = Map<String, dynamic>.from(value['conditional_triggers']);

            if (incomingConditionals.isNotEmpty) {
              if (existingDomain['conditional_triggers'] == null) {
                existingDomain['conditional_triggers'] = <String, dynamic>{};
              }

              final existingMap = existingDomain['conditional_triggers'] as Map;
              incomingConditionals.forEach((key, val) {
                if (existingMap.containsKey(key)) {
                  print('[DEBUG_COLLISION] ⚠️ ATTENZIONE: Chiave "$key" sovrascritta nel dominio $domainKey!');
                }
              });

              existingMap.addAll(incomingConditionals);
            }
          }
        }

        // 2.5. MERGE CHIRURGICO DI CONTEXT_RULES
        if (value['context_rules'] != null) {
          final incomingContextRules = Map<String, dynamic>.from(value['context_rules']);
          if (incomingContextRules.isNotEmpty) {
            if (!_contextRules.containsKey(domainKey)) {
              _contextRules[domainKey] = <String, dynamic>{};
            }
            (_contextRules[domainKey] as Map).addAll(incomingContextRules);

            if (_debugMode) {
              print('[CONFIG][CONTEXT] Caricate context_rules per "$domainKey": ${incomingContextRules.keys.toList()}');
            }
          }
        }
      });
    }

    // 3. INTERCETTAZIONE DEI BRAND
    final brandClassification = data['brand_classification'];
    if (brandClassification is Map) {
      brandClassification.forEach((categoryKey, value) {
        _brandsMaster[categoryKey] = value;
      });
      if (_debugMode) {
        print(
            '[CONFIG][DEBUG] Brand Master V2.0 caricato! Categorie in memoria: ${_brandsMaster.keys.join(', ')}');
      }
    } else if (data['brands_master'] != null &&
        data['brands_master']['brand_classification'] is Map) {
      final Map<String, dynamic> alternativeClassification =
          data['brands_master']['brand_classification'];
      alternativeClassification.forEach((categoryKey, value) {
        _brandsMaster[categoryKey] = value;
      });
    }

    // 4. INTERCETTAZIONE DEGLI INDICATORI TECNICI INDUSTRIALI
    if (data['industrial_technical_triggers'] != null &&
        data['industrial_technical_triggers']['food_indicators'] != null) {
      final List<dynamic> indicators =
          data['industrial_technical_triggers']['food_indicators'];
      int aggiunti = 0;
      for (var ind in indicators) {
        final String cleanInd = ind.toString().toLowerCase().trim();
        if (!_foodIndicators.contains(cleanInd)) {
          _foodIndicators.add(cleanInd);
          aggiunti++;
        }
      }
      if (_debugMode)
        print(
            '[CONFIG][DEBUG] Caricati $aggiunti nuovi indicatori tecnici industriali nel paracadute.');
    }
  }

  // --- UTILITIES DI NORMALIZZAZIONE E REGEX ---

/// Costruisce una RegExp sicura per OCR che gestisce simboli (%),
  /// unità dopo numeri (20g) e termini standard senza falsi positivi.
  RegExp _buildOcrPattern(String term) {
    final String clean = term.trim();
    if (clean.isEmpty) return RegExp(r'^$');

    return RegExp(
      r'(?<![a-zA-Z])' + RegExp.escape(clean) + r'(?![a-zA-Z])',
      caseSensitive: false,
    );
  }

/// NORMALIZZAZIONE PREVENTIVA
  String normalizeOcrText(String text) {
    if (text.isEmpty) return text;
    String normalized = text;
    normalized = normalized.replaceAll('℃', '°C');
    normalized = normalized
        .replaceAllMapped(RegExp(r'''([\[\(\{\}\)\]\:\,\.\@\-\!\?\;\"\'«»\/\\凸])'''), (match) {
      return ' ${match.group(1)} ';
    });
    return normalized.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// SANIFICAZIONE FINALE
  String sanitize(String text) {
    if (text.isEmpty) return text;
    String result = text;

    _globalReplacements.forEach((key, value) {
      result = result.replaceAll(key, value);
    });

    for (var pattern in _patterns) {
      final regExp = RegExp(
        pattern['find']!,
        caseSensitive: pattern['caseSensitive'] as bool,
      );

      result = result.replaceAllMapped(regExp, (match) {
        String replacement = pattern['replace']!;
        // Sostituzione inversa dei gruppi catturati per evitare collisioni ($1 vs $10)
        for (int i = match.groupCount; i >= 1; i--) {
          replacement = replacement.replaceAll('\$$i', match.group(i) ?? '');
        }
        return replacement;
      });
    }

    return result.trim();
  }

/// VALUTATORE DEL CONTESTO SEMANTICO
  DomainEvaluation evaluateContext(String text, String currentAppDomain) {
    if (text.isEmpty) {
      return DomainEvaluation(
          detectedDomain: currentAppDomain,
          confidenceScore: 0,
          isPertinent: true);
    }

    final String processedText = sanitize(normalizeOcrText(text));
    final String cleanText = processedText.toLowerCase();
    final String flatCleanText =
        cleanText.replaceAll('\n', ' ').replaceAll('\r', ' ');

    Map<String, int> scores = {};

    if (_debugMode) {
      print(
          '[DEBUG_FASE_1] ==================================================');
      print(
          '[DEBUG_FASE_1] Contenuto totale chiavi _domainLogic: ${_domainLogic.keys.toList()}');
    }

    _domainLogic.forEach((domainKey, logic) {
      final String domain = domainKey;
      final String shortDomain = domainKey.split('_')[0];

      int score = scores[domain] ??
          ((domain == currentAppDomain || shortDomain == currentAppDomain)
              ? (logic['bias'] ?? 0)
              : 0);

      // --- 1A. VALUTAZIONE TRIGGERS SEMPLICI ---
      var triggersRaw = logic['triggers'];
      if (triggersRaw is Map) {
        Map<String, dynamic> triggers = Map<String, dynamic>.from(triggersRaw);
        triggers.forEach((word, weight) {
          final String cleanWord = word.toLowerCase().trim();
          if (cleanWord.isEmpty || cleanWord.startsWith('//')) return;

          final strictRegex = _buildOcrPattern(cleanWord);
          final bool isMatched = cleanText.contains(strictRegex);

          if (isMatched) {
            score += (weight as int);
            if (_debugMode) {
              print('[OCR_LOG][VERBOSE] Trigger attivato: "$word" (+${weight}) nel dominio $domainKey');
            }
          }
        });
      }

      // --- 1B. VALUTAZIONE CONDITIONAL TRIGGERS ---
      var conditionalsRaw = logic['conditional_triggers'];

      if (conditionalsRaw is Map) {
        Map<String, dynamic> conditionals = Map<String, dynamic>.from(conditionalsRaw);
        conditionals.forEach((mainKey, ruleData) {
          if (ruleData is! Map) return;

          final List<dynamic> ancillariesRaw = ruleData['ancillaries_or'] ?? [];
          final int bonus = ruleData['bonus'] as int? ?? 0;

          final String cleanMainKey = mainKey.toLowerCase().trim();
          final bool isExplicitKeyword = !cleanMainKey.contains('_');

          if (isExplicitKeyword) {
            final mainKeyRegex = _buildOcrPattern(cleanMainKey);
            if (!cleanText.contains(mainKeyRegex)) {
              return;
            }
          }

          bool contextVerified = false;
          for (var ancillary in ancillariesRaw) {
            final String cleanAncillary = ancillary.toString().toLowerCase().trim();
            if (cleanAncillary.isEmpty) continue;

            final ancillaryRegex = _buildOcrPattern(cleanAncillary);
            if (cleanText.contains(ancillaryRegex)) {
              contextVerified = true;
              break;
            }
          }

          if (contextVerified) {
            score += bonus;
            if (_debugMode) {
              print('[DEBUG_FASE_1] [MATCH_CONDIZIONALE] Attivata chiave "$mainKey" con bonus +$bonus su dominio $domainKey');
            }
          }
        });
      }

      // --- 1C. VALUTAZIONE CONTEXT RULES ---
      var contextRulesRaw = logic['context_rules'] ?? _contextRules[domainKey];
      if (contextRulesRaw is Map) {
        Map<String, dynamic> contextRules = Map<String, dynamic>.from(contextRulesRaw);
        contextRules.forEach((ruleKey, ruleDataRaw) {
          if (ruleDataRaw is! Map) return;
          Map<String, dynamic> ruleData = Map<String, dynamic>.from(ruleDataRaw);

          final List<dynamic> primaryList = ruleData['primary'] as List<dynamic>? ?? [];
          final List<dynamic> ancillariesList = ruleData['ancillaries_or'] as List<dynamic>? ?? [];
          final List<dynamic> ignoreList = ruleData['ignore_if'] as List<dynamic>? ?? [];
          final int bonus = ruleData['bonus'] as int? ?? 0;

          bool primaryMatched = primaryList.isEmpty;
          for (var p in primaryList) {
            final String cleanP = p.toString().toLowerCase().trim();
            if (cleanP.isEmpty) continue;
            final pRegex = _buildOcrPattern(cleanP);
            if (cleanText.contains(pRegex) || flatCleanText.contains(cleanP)) {
              primaryMatched = true;
              break;
            }
          }

          if (!primaryMatched) return;

          bool ancillaryMatched = ancillariesList.isEmpty;
          for (var a in ancillariesList) {
            final String cleanA = a.toString().toLowerCase().trim();
            if (cleanA.isEmpty) continue;
            final aRegex = _buildOcrPattern(cleanA);
            if (cleanText.contains(aRegex) || flatCleanText.contains(cleanA)) {
              ancillaryMatched = true;
              break;
            }
          }

          if (!ancillaryMatched) return;

          bool isIgnored = false;
          for (var i in ignoreList) {
            final String cleanI = i.toString().toLowerCase().trim();
            if (cleanI.isEmpty) continue;
            if (cleanText.contains(cleanI)) {
              isIgnored = true;
              break;
            }
          }

          if (isIgnored) return;

          score += bonus;
          if (_debugMode) {
            print('[DEBUG_FASE_1] [MATCH_CONTEXT_RULE] Attivata regola contestuale "$ruleKey" con bonus +$bonus su dominio $domainKey');
          }
        });
      }

      scores[domain] = score;
    });

    // --- FASE 2: PARACADUTE TECNICO INDUSTRIALE ---
    for (String indicator in _foodIndicators) {
      if (cleanText.contains(indicator)) {
        scores['food'] = (scores['food'] ?? 0) + 35;
      }
    }

    // --- FASE 3: BRAND MASTER DINAMICO ---
    if (_brandsMaster.isNotEmpty) {
      _brandsMaster.forEach((categoryKey, brandsList) {
        if (brandsList is List) {
          for (var brandItem in brandsList) {
            if (brandItem is Map) {
              final String brandName = brandItem['name']?.toString() ?? '';
              final String cleanBrand = brandName.toLowerCase().trim();
              if (cleanBrand.isEmpty) continue;

              final List aliases = brandItem['aliases'] ?? [];
              final List<String> allTokens = [
                cleanBrand,
                ...aliases.map((a) => a.toString().toLowerCase().trim())
              ];

              bool brandFound = false;
              for (var token in allTokens) {
                if (token.isEmpty) continue;
                if (token.length <= 6) {
                  brandFound = flatCleanText
                      .contains(_buildOcrPattern(token));
                } else {
                  brandFound = flatCleanText.contains(token);
                }
                if (brandFound) break;
              }

              if (brandFound) {
                final String targetDomain = (brandItem['target_domain'] ?? '').toString().trim();
                final int boost = (brandItem['boost'] as int?) ?? 0;

                if (targetDomain.isNotEmpty && boost != 0) {
                  scores[targetDomain] = (scores[targetDomain] ?? 0) + boost;
                  if (_debugMode) {
                    print('[OCR_LOG][BRAND_MATCH] Appplicato Boost Brand "${brandItem['name']}": +$boost a "$targetDomain"');
                  }
                }

                if (brandItem.containsKey('food_penalty')) {
                  scores['food'] = (scores['food'] ?? 0) + (brandItem['food_penalty'] as int);
                }
                if (brandItem.containsKey('books_penalty')) {
                  scores['books'] = (scores['books'] ?? 0) + (brandItem['books_penalty'] as int);
                }

                if (brandItem.containsKey('base_food_boost')) {
                  scores['food'] = (scores['food'] ?? 0) + (brandItem['base_food_boost'] as int);
                }
                if (brandItem.containsKey('base_books_boost')) {
                  scores['books'] = (scores['books'] ?? 0) + (brandItem['base_books_boost'] as int);
                }
              }
            }
          }
        }
      });
    }

    // --- FASE 4: FILTRI DI COESISTENZA E ISBN ---
    bool hasIsbnBarcode = cleanText.contains(RegExp(r'\b(978|979)\d{10}\b'));

    if (scores.containsKey('books') && !hasIsbnBarcode) {
      bool hasFoodContext = cleanText.contains('€') ||
          cleanText.contains('kg') ||
          _foodIndicators.any((ind) => cleanText.contains(ind));
      if (hasFoodContext) {
        scores['books'] = ((scores['books'] ?? 0) * 0.1).round();
      }
    }

    if (hasIsbnBarcode) {
      scores['books'] = (scores['books'] ?? 0) + 500;
    }

    // --- FASE 5: DETERMINAZIONE DEL VINCITORE ---
    String winner = 'unknown';
    int maxScore = -999;

    scores.forEach((domain, s) {
      if (s > maxScore) {
        maxScore = s;
        winner = domain;
      }
    });

    bool isPertinent = winner == currentAppDomain ||
        maxScore < (_domainLogic[winner]?['threshold'] ?? 50);

    if (_debugMode) {
      print('[OCR_LOG][VERBOSE] Punteggi stabili calcolati: $scores');
    }

    return DomainEvaluation(
      detectedDomain: winner,
      confidenceScore: maxScore,
      isPertinent: isPertinent,
    );
  }
}
