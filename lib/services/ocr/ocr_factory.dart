import 'dart:io';
import 'ocr_service.dart';
import 'implementations/ml_kit_provider.dart';
import 'implementations/azure_ocr_provider.dart';
import 'modern_windows_ocr_service.dart';

class OCRFactory {
  static Future<OCRService?> create() async {
    if (Platform.isWindows) {
      final modernOCR = ModernWindowsOCRService();
      if (await modernOCR.isAvailable()) {
        print('🏎️ OCR Factory: Avviamento Motore Ferrari (Modern Service)...');
        return modernOCR;
      }
    }

    if (Platform.isAndroid || Platform.isIOS) {
      final mlKit = MLKitOCRProvider();
      if (await mlKit.isAvailable()) {
        print('🚀 OCR Factory: Selezionato ML Kit (Native Mobile)');
        return mlKit;
      }
    }

    final azure = AzureOCRProvider();
    if (await azure.isAvailable()) {
      print('☁️ OCR Factory: Fallback su Azure OCR');
      return azure;
    }

    print('⚠️ OCR Factory: Nessun provider compatibile trovato.');
    return null;
  }
}
