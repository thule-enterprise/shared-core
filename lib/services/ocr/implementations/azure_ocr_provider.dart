import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_core/services/secure_storage_service.dart'; // Import dello storage sicuro nativo
import '../ocr_service.dart';
import '../../../models/ocr_models.dart';

class AzureOCRProvider implements OCRService {
  // L'endpoint può rimanere configurato centralmente, la chiave passa allo storage sicuro
  final String _endpoint = "https://risorseocr.cognitiveservices.azure.com/";

  @override
  String get providerName => "Azure Cloud OCR (v3.2 API)";

  @override
  Future<OCRResult> extractText(
    File imageFile, {
    bool Function()? onCheckCancel,
    Function()? onPolling,
  }) async {
    final sw = Stopwatch()..start();
    print("--- [DEBUG SESSION] Invio ad Azure v3.2 ---");

    try {
      // 0. Controllo preventivo: inutile caricare i byte se l'utente ha già chiuso
      if (onCheckCancel?.call() ?? false) return OCRResult.empty();

      // 1. RECUPERO ASINCRONO DELLA CHIAVE CRITTOGRAFATA HARDWARE
      final secureKey = await SecureStorageService.getAzureKey() ?? '';
      if (secureKey.trim().isEmpty) {
        print("❌ ERRORE: Chiave Azure OCR non configurata nello storage sicuro.");
        return OCRResult.empty();
      }

      final bytes = await imageFile.readAsBytes();

      // 2. TIMEOUT DI RETE (Upload) - Utilizza secureKey al posto della vecchia costante
      final postRes = await http.post(
        Uri.parse('$_endpoint/vision/v3.2/read/analyze'),
        headers: {
          'Ocp-Apim-Subscription-Key': secureKey,
          'Content-Type': 'application/octet-stream',
        },
        body: bytes,
      ).timeout(const Duration(seconds: 30));

      if (postRes.statusCode != 202) {
        print("LOG: POST Rifiutata (${postRes.statusCode}): ${postRes.body}");
        return OCRResult.empty();
      }

      final opLocation = postRes.headers['operation-location'];
      if (opLocation == null) return OCRResult.empty();

      print("LOG: Upload completato in ${sw.elapsedMilliseconds}ms. Inizio Polling...");

      // 3. TIMEOUT DI ELABORAZIONE (Polling)
      String status = 'running';
      Map<String, dynamic> results = {};

      while (sw.elapsed.inSeconds < 60) {
        // --- IL CUORE DELL'ANNULLAMENTO ---
        if (onCheckCancel?.call() ?? false) {
          print("LOG: [${sw.elapsed.inSeconds}s] Interruzione richiesta dall'utente. Esco.");
          return OCRResult.empty();
        }

        // Notifica alla UI che siamo vivi e stiamo aspettando il cloud
        onPolling?.call();

        final getRes = await http.get(
          Uri.parse(opLocation),
          headers: {'Ocp-Apim-Subscription-Key': secureKey},
        );

        results = jsonDecode(getRes.body);
        status = results['status'] ?? 'failed';

        print("LOG: [${sw.elapsed.inSeconds}s] Status Azure: $status");

        if (status == 'succeeded') {
          final List<OCRBlock> wordBlocks = [];
          final List<String> allLines = [];
          String? reconstructedBarcode;

          final List<dynamic> flatLines = [];
          for (var page in results['analyzeResult']['readResults']) {
            for (var line in page['lines']) {
              flatLines.add(line);
            }
          }
          reconstructedBarcode = _reconstructBarcodeFromGeometry(flatLines);

          for (var page in results['analyzeResult']['readResults']) {
            final double imgWidth = (page['width'] as num).toDouble();
            final double imgHeight = (page['height'] as num).toDouble();

            for (var line in page['lines']) {
              final String text = line['text'] as String;
              allLines.add(text);

              final List<dynamic> box = line['boundingBox'];

              // NORMALIZZAZIONE GEOMETRICA
              final double x = (box[0] as num).toDouble() / imgWidth;
              final double y = (box[1] as num).toDouble() / imgHeight;
              final double w = ((box[2] as num).toDouble() - (box[0] as num).toDouble()) / imgWidth;
              final double h = ((box[5] as num).toDouble() - (box[1] as num).toDouble()) / imgHeight;

              wordBlocks.add(OCRBlock(
                text: text,
                x: x,
                y: y,
                width: w,
                height: h,
              ));
            }
          }
          print("--- [FINE] Successo Totale: ${sw.elapsedMilliseconds}ms ---");
          return OCRResult(
            fullText: allLines.join('\n'),
            blocks: wordBlocks,
            logicalLines: allLines,
            reconstructedBarcode: reconstructedBarcode,
          );
        }

        if (status == 'failed') {
          print("LOG: Azure ha restituito FAILED.");
          break;
        }

        // Nessun ciclo di retry forzato o infinito: attesa cooperativa di 2 secondi
        await Future.delayed(const Duration(seconds: 2));
      }

      if (sw.elapsed.inSeconds >= 60) print("--- [TIMEOUT 60s] Polling interrotto ---");
      return OCRResult.empty();

    } on TimeoutException {
      print("❌ ERRORE: Timeout di rete durante l'upload (30s).");
      return OCRResult.empty();
    } catch (e, st) {
      print("❌ ERRORE CRITICO: $e\n$st");
      return OCRResult.empty();
    } finally {
      sw.stop();
    }
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> isAvailable() async => true;

  // --- ALGORITMO DI RICOSTRUZIONE SPAZIALE (Mantenuto intatto e blindato) ---
  String? _reconstructBarcodeFromGeometry(List<dynamic> azureLines) {
    print("--- [DEBUG RICOSTRUZIONE SPAZIALE] ---");

    final Map<int, List<Map<String, dynamic>>> rows = {};
    const int yTolerance = 25;

    for (var line in azureLines) {
      final List<dynamic> box = line['boundingBox'];
      final int xCoord = (box[0] as num).toInt();
      final int yCoord = (box[1] as num).toInt();
      final String text = line['text'] as String;

      int key = rows.keys.firstWhere(
        (k) => (k - yCoord).abs() <= yTolerance,
        orElse: () => yCoord
      );

      rows.putIfAbsent(key, () => []);
      rows[key]!.add({'x': xCoord, 'text': text});
    }

    final List<({String text, int y})> candidates = [];

    rows.forEach((y, pieces) {
      pieces.sort((a, b) => (a['x'] as int).compareTo(b['x'] as int));
      String fullRow = pieces.map((p) => p['text'] as String).join(" ");

      String digits = fullRow.replaceAll(RegExp(r'\D'), '');

      // Verifica Amazon rigorosa: deve essere un token isolato di 10 caratteri alfanumerici che inizia con X o B
      bool isAmazonCandidate = RegExp(r'\b[XB][A-Z0-9]{9}\b').hasMatch(fullRow.replaceAll(" ", ""));

      if (isAmazonCandidate) {
        print("  [RIGA Y:$y] Amazon/Alfanumerico: $fullRow");
        candidates.add((text: fullRow, y: y));
      } else if (digits.length >= 7) {
        print("  [RIGA Y:$y] Digits: $digits (Orig: '$fullRow')");
        candidates.add((text: fullRow, y: y));
      }
    });

    if (candidates.isEmpty) return null;

    // --- PRIORITÀ 1: EAN-13 (BLINDATO CONTRO COINCIDENZE DI DATE/ORARI) ---
    List<String> validEan13 = [];
    for (var c in candidates) {
      // Pulizia preventiva dei quantitativi/unita' di misura per isolare le cifre reali del barcode
      String cleanedText = c.text.replaceAll(RegExp(r'\b\d+([.,]\d+)?\s*(g|kg|ml|cl|l|℮)\b', caseSensitive: false), ' ');

      // Estraiamo solo blocchi di cifre consecutive puliti o spaziati
      final RegExp numericBlockRegex = RegExp(r'\b\d{13,14}\b|\b\d{1,7}\s+\d{6,12}\b');
      final matches = numericBlockRegex.allMatches(cleanedText);

      for (var match in matches) {
        String cleanBlock = match.group(0)!.replaceAll(RegExp(r'\s+'), '');
        // Gestiamo eventuali zeri iniziali o formati a 14 cifre (GTIN)
        if (cleanBlock.length == 14) cleanBlock = cleanBlock.substring(1);

        if (cleanBlock.length == 13 && _checkEanChecksum(cleanBlock)) {
          validEan13.add(cleanBlock);
        }
      }

      // Paracadute legacy controllato per EAN-13
      if (validEan13.isEmpty && !cleanedText.contains('/') && !cleanedText.contains(':')) {
        String onlyNums = cleanedText.replaceAll(RegExp(r'\D'), '');
        if (onlyNums.length >= 13) {
          for (int i = 0; i <= onlyNums.length - 13; i++) {
            String sub = onlyNums.substring(i, i + 13);
            if (_checkEanChecksum(sub)) {
              validEan13.add(sub);
              break;
            }
          }
        }
      }
    }
    if (validEan13.isNotEmpty) {
      print("LOG_VALID_EAN13_FOUND: ${validEan13.last}");
      return validEan13.last;
    }

    // --- PRIORITÀ 2: CODICI AMAZON (BLINDATI CON BOUNDARY \b) ---
    for (var c in candidates) {
      final amazonMatch = RegExp(r'\b([XB][A-Z0-9]{9})\b').firstMatch(c.text.replaceAll(" ", ""));
      if (amazonMatch != null) {
        String cleanAmazon = amazonMatch.group(1)!;
        print("LOG_VALID_AMAZON_FOUND: $cleanAmazon");
        return cleanAmazon;
      }
    }

    // --- PRIORITÀ 3: EAN-8 (BLINDATO & SUPPORTO SPAZI) ---
    List<String> validEan8 = [];
    for (var c in candidates) {
      bool isPhoneContext = c.text.contains(RegExp(r'\+|Tel|Tel\.|Tel:|\+41'));

      String cleanedText = c.text.replaceAll(RegExp(r'\b\d+([.,]\d+)?\s*(g|kg|ml|cl|l|℮)\b', caseSensitive: false), ' ');

      // Estrazione mirata di blocchi da 8 cifre contigue o 4+4 cifre separate da spazio
      final RegExp numericBlock8Regex = RegExp(r'\b\d{8}\b|\b\d{4}\s+\d{4}\b');
      final matches8 = numericBlock8Regex.allMatches(cleanedText);

      for (var match in matches8) {
        String cleanBlock = match.group(0)!.replaceAll(RegExp(r'\s+'), '');
        if (_checkEanChecksum(cleanBlock)) {
          if (isPhoneContext) {
            print("LOG_EAN8_DISCARDED_PHONE_CONTEXT: $cleanBlock");
            continue;
          }
          validEan8.add(cleanBlock);
        }
      }

      // Paracadute legacy controllato per EAN-8
      if (validEan8.isEmpty && !cleanedText.contains('/') && !cleanedText.contains(':')) {
        String onlyNums = cleanedText.replaceAll(RegExp(r'\D'), '');
        if (onlyNums.length >= 8) {
          for (int i = 0; i <= onlyNums.length - 8; i++) {
            String sub = onlyNums.substring(i, i + 8);
            if (_checkEanChecksum(sub)) {
              if (isPhoneContext) {
                print("LOG_EAN8_DISCARDED_PHONE_CONTEXT: $sub");
                continue;
              }
              validEan8.add(sub);
            }
          }
        }
      }
    }
    if (validEan8.isNotEmpty) {
      print("LOG_VALID_EAN8_FOUND: ${validEan8.last}");
      return validEan8.last;
    }

    // --- PRIORITÀ 4: PRODOTTI FRESCHI ---
    for (var c in candidates) {
      String digits = c.text.replaceAll(RegExp(r'\D'), '');
      if (digits.startsWith('2') && digits.length >= 7) {
        print("LOG_FRESH_CODE_FOUND: $digits");
        return digits;
      }
    }

    // FALLBACK
    candidates.sort((a, b) => b.text.length.compareTo(a.text.length));
    return candidates.first.text.replaceAll(RegExp(r'\D'), '');
  }

  bool _checkEanChecksum(String code) {
    if (code.length != 13 && code.length != 8) return false;
    int sum = 0;
    for (int i = 0; i < code.length - 1; i++) {
      int digit = int.parse(code[i]);
      if (code.length == 13) {
        sum += (i % 2 == 0) ? digit : digit * 3;
      } else {
        sum += (i % 2 == 0) ? digit * 3 : digit;
      }
    }
    int check = (10 - (sum % 10)) % 10;
    return check == int.parse(code[code.length - 1]);
  }
}
