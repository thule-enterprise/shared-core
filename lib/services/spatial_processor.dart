import '../models/ocr_models.dart';

class SpatialProcessor {
  // 1.5% dell'altezza immagine come soglia per la stessa riga
  static const double lineThreshold = 0.008;

  List<List<OCRBlock>> groupBlocksIntoLines(List<OCRBlock> blocks) {
    if (blocks.isEmpty) return [];

    // 1. Ordina per Y (Dall'alto al basso)
    final sorted = List<OCRBlock>.from(blocks)
      ..sort((a, b) => a.y.compareTo(b.y));

    List<List<OCRBlock>> structuredLines = [];
    List<OCRBlock> currentLine = [];

    for (var block in sorted) {
      if (currentLine.isEmpty) {
        currentLine.add(block);
        continue;
      }

      // Calcoliamo il centro verticale del blocco corrente e dell'ultimo della riga
      final double currentCenterY = block.y + (block.height / 2);
      final double lastCenterY = currentLine.last.y + (currentLine.last.height / 2);

      if ((currentCenterY - lastCenterY).abs() < lineThreshold) {
        currentLine.add(block);
      } else {
        // La riga è finita: ordiniamola da sinistra a destra (X)
        currentLine.sort((a, b) => a.x.compareTo(b.x));
        structuredLines.add(List.from(currentLine));
        currentLine = [block];
      }
    }

    if (currentLine.isNotEmpty) {
      currentLine.sort((a, b) => a.x.compareTo(b.x));
      structuredLines.add(currentLine);
    }

    return structuredLines;
  }
}
