import 'package:intl/intl.dart';

/// Stati possibili di una scansione
enum ScanStatus { success, partial, failure, noConnection }

/// Contenitore generico per i risultati di scansione
class ScanResult<T> {
  final T? data;                // L'oggetto tipizzato (es. FoodProduct)
  final ScanStatus status;      // Stato dell'operazione
  final String? rawOcrText;     // Testo grezzo (vitale per VHS e etichette vecchie)
  final String? barcode;        // Barcode/ISBN rilevato
  final String timestamp;       // Marcatura temporale per log e cronologia
  final String? errorMessage;   // Messaggio d'errore localizzato

  ScanResult({
    this.data,
    required this.status,
    this.rawOcrText,
    this.barcode,
    this.errorMessage,
  }) : timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

  bool get hasData => data != null;
}
