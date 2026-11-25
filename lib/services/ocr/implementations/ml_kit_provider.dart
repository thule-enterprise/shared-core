import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../ocr_service.dart'; // Sali di uno per l'interfaccia
import '../../../models/ocr_models.dart'; // Sali di tre per i modelli globali
import '../logic/ocr_cleaner.dart'; // Sali di uno e entra in logic
import '../logic/spatial_reconstructor.dart';

class MLKitOCRProvider implements OCRService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  @override
  String get providerName => 'ML Kit';

  @override
  Future<bool> isAvailable() async {
    // ML Kit è il default su Android/iOS (Tablet)
    return Platform.isAndroid || Platform.isIOS;
  }

  @override
  Future<OCRResult> extractText(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizedText = await _recognizer.processImage(inputImage);

return OCRResult(
      fullText: OCRCleaner.sanitize(recognizedText.text),
      blocks: recognizedText.blocks.map((block) {
        // Mappiamo le coordinate del Rect di ML Kit verso il nostro OCRBlock (OCRWord)
        return OCRBlock(
          text: OCRCleaner.sanitize(block.text),
          x: block.boundingBox.left,
          y: block.boundingBox.top,
          width: block.boundingBox.width,
          height: block.boundingBox.height,
          boundingBox: block.boundingBox, // Manteniamo l'originale per compatibilità
          lines: block.lines.map((l) => l.text).toList(),
        );
      }).toList(),
      // rawWords può essere popolato con la stessa lista se vuoi iniziare a usare lo SpatialReconstructor
      rawWords: [],
    );
  }

  @override
  Future<void> dispose() async => await _recognizer.close();
}
