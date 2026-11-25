import 'package:shared_core/models/ocr_models.dart';
import '../../spatial_processor.dart'; // Importa il nuovo service
import 'ocr_cleaner.dart';

class OCRProcessor {

static Map<String, dynamic> process(OCRResult rawData) {
    // 1. Inizializziamo lo SpatialProcessor
    final spatial = SpatialProcessor();

    // 2. Analisi Spaziale
    final structuredLines = spatial.groupBlocksIntoLines(rawData.blocks);

    // 3. Ricostruiamo il Testo
    final reconstructedText = structuredLines.map((line) {
      return line.map((block) => block.text).join(" ");
    }).join("\n");

    // --- FIX CHIRURGICO (NORMALIZZAZIONE A MCG) ---
    String textToSanitize = reconstructedText
        .replaceAll('\u00B5', 'mcg')
        .replaceAll('\u03BC', 'mcg')
        .replaceAll('ug', 'mcg')
        .replaceAll('u8', 'mcg');

    // 4. Sanificazione Globale
    final cleanFullText = OCRCleaner.sanitize(textToSanitize);

    // 5. Estrazione Valore Primario (RIPRISTINATO)
    double? primaryValue;
    final numericMatch = OCRCleaner.extractNumeric(cleanFullText);
    if (numericMatch != null) {
      primaryValue = numericMatch;
    }

    // 6. Preparazione blocchi per la UI (NORMALIZZATI)
    final cleanBlocks = rawData.blocks.map((block) {
      String blockText = block.text
          .replaceAll('\u00B5', 'mcg')
          .replaceAll('\u03BC', 'mcg')
          .replaceAll('ug', 'mcg')
          .replaceAll('u8', 'mcg');

      return {
        'text': OCRCleaner.sanitize(blockText),
        'x': block.x,
        'y': block.y,
        'w': block.width,
        'h': block.height,
      };
    }).toList();
    structuredLines.clear();
    return {
      'fullText': cleanFullText,
      'primaryValue': primaryValue,
      'blockCount': cleanBlocks.length,
      'isSuccess': cleanFullText.isNotEmpty,

      'blocks': cleanBlocks,
    };
  }
}
