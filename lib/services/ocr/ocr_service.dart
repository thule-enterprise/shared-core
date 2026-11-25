import 'dart:io';
import '../../models/ocr_models.dart';

abstract class OCRService {
  /// Nome identificativo del provider (es: 'ML Kit', 'Tesseract')
  String get providerName;

  /// Verifica se il servizio è utilizzabile sulla piattaforma corrente
  Future<bool> isAvailable();

  /// Estrae il testo dall'immagine e restituisce un risultato normalizzato
  Future<OCRResult> extractText(File imageFile);

  /// Chiude eventuali risorse/motori
  Future<void> dispose();
}
