import '../../../models/ocr_models.dart';

class SpatialReconstructor {
  /// Applica la "Fascia di Tolleranza Y" (30% dell'altezza font)
  /// per raggruppare le parole in righe coerenti.
  static List<String> buildLogicalLines(List<OCRWord> words) {
    if (words.isEmpty) return [];

    // 1. Ordina per altezza (Y)
    words.sort((a, b) => a.y.compareTo(b.y));

    List<List<OCRWord>> rows = [];
    List<OCRWord> currentRow = [words.first];
    rows.add(currentRow);

    for (int i = 1; i < words.length; i++) {
      final current = words[i];
      final lastInRow = currentRow.last;

      double verticalDelta = (current.y - lastInRow.y).abs();
      double tolerance = lastInRow.height * 0.3;

      if (verticalDelta < tolerance) {
        currentRow.add(current);
      } else {
        currentRow = [current];
        rows.add(currentRow);
      }
    }

    // 2. Ordina orizzontalmente (X) ogni riga e unisce il testo
    return rows.map((row) {
      row.sort((a, b) => a.x.compareTo(b.x));
      return row.map((w) => w.text).join(' ').trim();
    }).toList();
  }
}
