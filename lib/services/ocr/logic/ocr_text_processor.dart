class OcrTextProcessor {
  /// Estrae il peso (es: 82 g) dai log grezzi.
  static String? extractMeasurement(List<String> lines) {
    final RegExp weightRegex = RegExp(r'(\d{1,4})\s?(g|gr|grammi|kg|ml|℮)', caseSensitive: false);
    for (var line in lines) {
      final lowerLine = line.toLowerCase();
      if (lowerLine.contains('net') || lowerLine.contains('peso') || lowerLine.contains('gew')) {
        final match = weightRegex.firstMatch(line);
        if (match != null) return "${match.group(1)} ${match.group(2)}";
      }
    }
    return null;
  }

  /// Pulisce il testo dai rumori dell'OCR.
  static String cleanRawText(String text) {
    return text.replaceAll('|', '').replaceAll('---', '').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
