import 'dart:io';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class SensorService {
  // Motori ML Kit configurati per prestazioni ottimali
  final BarcodeScanner _barcodeScanner = BarcodeScanner();
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Analisi Combinata: Barcode + OCR in parallelo.
  /// Fondamentale per casi come le VHS (dove il barcode manca)
  /// o i Libri (dove servono entrambi).
  Future<({String? barcode, String? text})> performRawScan(File image) async {
    final inputImage = InputImage.fromFile(image);

    try {
      // Future.wait esegue entrambi i processi contemporaneamente
      final results = await Future.wait([
        _barcodeScanner.processImage(inputImage),
        _textRecognizer.processImage(inputImage),
      ]);

      final List<Barcode> barcodes = results[0] as List<Barcode>;
      final RecognizedText recognizedText = results[1] as RecognizedText;

      return (
        barcode: barcodes.isNotEmpty ? barcodes.first.displayValue : null,
        text: recognizedText.text.isNotEmpty ? recognizedText.text : null,
      );
    } catch (e) {
      // In caso di errore (es. immagine corrotta), restituiamo nulli
      // per permettere all'app di gestire il fallimento con grazia.
      print("CORE_ERROR: Errore durante la scansione ML Kit -> $e");
      return (barcode: null, text: null);
    }
  }

  /// Libera le risorse dei motori.
  /// Da chiamare sempre quando lo scanner viene chiuso.
  void dispose() {
    _barcodeScanner.close();
    _textRecognizer.close();
  }
}
