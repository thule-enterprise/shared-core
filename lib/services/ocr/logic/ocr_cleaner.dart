class OCRCleaner {
  /// Pulisce il testo mantenendo la struttura leggibile.
  /// Ideale per: Nomi prodotti, Ingredienti, Indirizzi.
  static String sanitize(String input) {
    if (input.isEmpty) return '';

    return input
        .replaceAll(RegExp(r'\s+'), ' ')
        // Correzioni mirate vicino ai numeri (Lookahead/Lookbehind)
        .replaceAll(RegExp(r'(?<=\d)s|s(?=\d)', caseSensitive: false), '5')
        .replaceAll(RegExp(r'(?<=\d)o|o(?=\d)', caseSensitive: false), '0')
        // Normalizza decimali: "10 , 5" o "10,5" -> "10.5"
        .replaceAll(RegExp(r'(?<= \d)\s?,\s?(?=\d)'), '.')
        // Rimuove rumore grafico ma preserva punteggiatura utile
        .replaceAll(RegExp(r'[*_#|~]'), '')
        .trim();
  }

  /// Estrae il primo numero valido trovato in una stringa.
  /// Ideale per: Prezzi, Pesi (270g), Percentuali.
  static double? extractNumeric(String input) {
    if (input.isEmpty) return null;

    // 1. Pulizia preliminare specifica per numeri
    String clean = input
        .replaceAll(' ', '') // Rimuove spazi: "1 250" -> "1250"
        .replaceAll('O', '0').replaceAll('o', '0')
        .replaceAll('s', '5').replaceAll('S', '5')
        .replaceAll(',', '.'); // Forza il punto decimale

    // 2. Regex per trovare il primo numero (intero o decimale)
    final match = RegExp(r'\d+(\.\d+)?').firstMatch(clean);

    if (match != null) {
      return double.tryParse(match.group(0)!);
    }
    return null;
  }
}
