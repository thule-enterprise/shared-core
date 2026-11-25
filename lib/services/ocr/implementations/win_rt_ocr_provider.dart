import 'dart:io';
import 'package:windows_foundation/windows_foundation.dart';
import 'package:windows_media/windows_media.dart';
import 'package:windows_storage/windows_storage.dart';
import 'package:windows_graphics/windows_graphics.dart';

import '../ocr_service.dart';
import '../../../models/ocr_models.dart';

class WinRTOcrProvider implements OCRService {
  @override
  String get providerName => 'Windows WinRT OCR';

  @override
  Future<bool> isAvailable() async {
    return Platform.isWindows;
  }

  @override
  Future<OCRResult> extractText(File imageFile) async {
    try {
      // 1. NORMALIZZAZIONE PER WINDOWS
      // Convertiamo i percorsi Dart (C:/...) in percorsi Windows standard (C:\...)
      // Usiamo il path assoluto per evitare che Windows si perda nei relativi
      final String winPath = imageFile.absolute.path.replaceAll('/', '\\');

      print('🖥️ WinRT OCR: Analisi file su path: $winPath');

      // 2. ACCESSO AL FILE
      // GetFileFromPathAsync è il punto dove prima ricevevi l'errore 0x80070002
      final storageFile = await StorageFile.getFileFromPathAsync(winPath);
      if (storageFile == null) {
        throw Exception("StorageFile non trovato al percorso: $winPath");
      }

      // 3. APERTURA STREAM
      final stream = await storageFile.openAsync(FileAccessMode.read);
      if (stream == null) {
        throw Exception("Impossibile aprire lo stream dell'immagine");
      }

      // 4. DECODIFICA IMMAGINE
      final decoder = await BitmapDecoder.createAsync(stream);
      if (decoder == null) {
        throw Exception("Impossibile creare il decoder per l'immagine");
      }

      // 5. GENERAZIONE SOFTWARE BITMAP
      final bitmap = await decoder.getSoftwareBitmapAsync();
      if (bitmap == null) {
        throw Exception("SoftwareBitmap nulla o non valida");
      }

      // 6. INIZIALIZZAZIONE MOTORE OCR NATIVO
      // Prende le lingue impostate sul tuo MiniPC (es. Italiano)
      final engine = OcrEngine.tryCreateFromUserProfileLanguages();
      if (engine == null) {
        throw Exception(
            "Motore OCR non disponibile o lingua non installata su Windows");
      }

      // 7. ESECUZIONE RICONOSCIMENTO
      final result = await engine.recognizeAsync(bitmap);
      if (result == null) {
        throw Exception("Il motore OCR non ha restituito alcun risultato");
      }

      // 8. RITORNO DEL RISULTATO
      print(
          '✅ WinRT OCR: Testo estratto con successo (Lunghezza: ${result.text.length})');
      print('🔍 TESTO GREZZO ESTRATTO: "${result.text}"');

      return OCRResult(
        fullText: result.text,
        confidence:
            1.0, // Il motore nativo non espone un valore numerico semplice qui
      );
    } catch (e) {
      // Se qualcosa va storto, stampiamo l'errore ma non blocchiamo l'app
      print('❌ Errore critico WinRT OCR: $e');
      return OCRResult(
        fullText: "Errore durante l'estrazione locale: ${e.toString()}",
        confidence: 0.0,
      );
    }
  }

  @override
  Future<void> dispose() async {}
}
