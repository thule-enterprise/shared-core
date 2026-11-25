import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/ocr_models.dart';
import 'barcode_geometry_sensor.dart';
import 'ocr_service.dart';
import 'ocr_smart_refiner.dart';

class ModernWindowsOCRService implements OCRService {
  static const _channel = MethodChannel('windows_ocr_plugin');

  @override
  String get providerName => 'Windows Ferrari AI (Vision)';

  @override
  Future<bool> isAvailable() async {
    return Platform.isWindows;
  }

  @override
  Future<OCRResult> extractText(File imageFile) async {
    File? tempFile; // Riferimento per la pulizia finale

    try {
      if (!await imageFile.exists()) {
        return OCRResult(fullText: 'ERRORE: File non trovato', confidence: 0.0);
      }

      final refiner = OcrSmartRefiner();

      // --- TENTATIVO 1: Standard (0° - Path Originale) ---
      print('🏎️ FERRARI: Tentativo 1 (0° via Path)...');
      dynamic response = await _channel.invokeMethod('extractText', {
        'path': imageFile.absolute.path.replaceAll('/', '\\'),
      });

      List<Map<dynamic, dynamic>> rawWords1 = response is List
          ? List<Map<dynamic, dynamic>>.from(response)
          : [];
      SmartProductData smartData = refiner.refine(rawWords1);

      // --- NUOVA LOGICA DI USCITA BLOCCANTE ---

      // 1. Se hai trovato il barcode, ESCI SUBITO (Vittoria)
      if (smartData.barcode != null) {
        return _finalizeResult(smartData, rawWords1);
      }

      // 2. Se NON c'è il barcode, chiediamo SEMPRE al sensore prima di arrenderci
      BarcodeOrientationHint hint = BarcodeOrientationHint.none;
      try {
        final bytes = await imageFile.readAsBytes();
        final imgForSensor = img.decodeImage(bytes);
        if (imgForSensor != null) {
          final resized = img.copyResize(imgForSensor, width: 1024);
          hint = BarcodeGeometrySensor.estimate(resized);
          print(hint == BarcodeOrientationHint.vertical
              ? '🎯 [SENSOR] Sospetto barcode verticale!'
              : 'ℹ️ [SENSOR] Nessun pattern ritmico verticale.');
        }
      } catch (e) {
        print('⚠️ Error sensore: $e');
      }

      // 3. Ora decidiamo se uscire o fare il PIVOT
      if (smartData.fullText.length > 60 &&
          hint == BarcodeOrientationHint.none) {
        print('🏁 Testo sufficiente e nessun barcode rilevato. Esco.');
        return _finalizeResult(smartData, rawWords1);
      }

      // --- TENTATIVO 2: PIVOT A 90° ---
      final originalBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(originalBytes);

      if (image != null) {
        // Ruotiamo l'immagine
        final rotated90 = img.copyRotate(image, angle: 90);
        final rotatedBytes =
            Uint8List.fromList(img.encodeJpg(rotated90, quality: 95));

        // Salviamo in un file temporaneo che il C++ possa leggere
        final tempDir = await getTemporaryDirectory();
        tempFile = File('${tempDir.path}\\ocr_pivot_temp.jpg');
        await tempFile.writeAsBytes(rotatedBytes);

        print('📂 [PIVOT] File temporaneo creato: ${tempFile.path}');

        // Chiamata al C++ usando il NUOVO PATH
        dynamic response90 = await _channel.invokeMethod('extractText', {
          'path': tempFile.path,
        });

        List<Map<dynamic, dynamic>> rawWords90 = response90 is List
            ? List<Map<dynamic, dynamic>>.from(response90)
            : [];
        SmartProductData smartData90 = refiner.refine(rawWords90);

        // SE IL PIVOT HA TROVATO IL BARCODE VERTICALE:
        if (smartData90.barcode != null) {
          print(
              '🎯 [PIVOT] Barcode verticale agganciato a 90°! Unisco i risultati.');
          await _cleanup(tempFile);

          // Essendo i campi final, istanziamo un nuovo oggetto SmartProductData
          // mantenendo il fullText ricco del Tentativo 1 e iniettando il barcode del pivot.
          final mergedData = SmartProductData(
            barcode: smartData90.barcode,
            productName: smartData.productName ?? smartData90.productName,
            fullText: smartData.fullText,
            nutrients: smartData.nutrients.isNotEmpty
                ? smartData.nutrients
                : smartData90.nutrients,
          );

          // Unione esplicita e sicura con cicli for tradizionali (evita qualsiasi errore di parsing o spread operator)

          var mergedWords = [...rawWords1, ...rawWords90];
          for (var w in rawWords1) {
            mergedWords.add(w);
          }
          for (var w in rawWords90) {
            mergedWords.add(w);
          }

          return _finalizeResult(mergedData, mergedWords);
        }

        // Caso in cui il pivot ha trovato più testo generale
        if (smartData90.fullText.length > smartData.fullText.length) {
          print('🎯 [PIVOT] Più testo rilevato a 90°!');
          await _cleanup(tempFile);
          return _finalizeResult(smartData90, rawWords90);
        }
      }

      await _cleanup(tempFile);
      return _finalizeResult(smartData, rawWords1);
    } on PlatformException catch (e) {
      await _cleanup(tempFile);
      print('❌ FERRARI: Errore di comunicazione: ${e.message}');
      return OCRResult(fullText: 'ERRORE: ${e.message}', confidence: 0.0);
    }
  }

  // --- HELPERS ---

  OCRResult _finalizeResult(SmartProductData data, List<Map<dynamic, dynamic>> rawWords) {
    print('🏁 FERRARI: Testo finale estratto.');
    print('--- CONTENUTO INIZIO ---');
    print(data.fullText);
    print('--- CONTENUTO FINE ---');

    // Mappa le parole grezze locali nei blocchi attesi da OCRResult
    List<OCRWord> wordBlocks = rawWords
        .map((w) => OCRWord(
              text: w['text']?.toString() ?? '',
              x: (w['x'] as num?)?.toDouble() ?? 0.0,
              y: (w['y'] as num?)?.toDouble() ?? 0.0,
              width: (w['width'] as num?)?.toDouble() ?? 0.0,
              height: (w['height'] as num?)?.toDouble() ?? 0.0,
            ))
        .toList();

    List<String> lines = data.fullText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return OCRResult(
      fullText: data.fullText,
      blocks: wordBlocks,
      logicalLines: lines,
      reconstructedBarcode: data.barcode,
      confidence: 1.0,
    );
  }

  Future<void> _cleanup(File? file) async {
    try {
      if (file != null && await file.exists()) {
        await file.delete();
        print('🧹 [PIVOT] Pulizia file temporaneo completata.');
      }
    } catch (e) {
      print('⚠️ [PIVOT] Errore durante la pulizia: $e');
    }
  }

  @override
  Future<void> dispose() async => {};
}
