import 'package:image/image.dart' as img;

enum BarcodeOrientationHint { horizontal, vertical, none }

class BarcodeGeometrySensor {
  // Soglia di attivazione: quante transizioni "ritmiche" ci aspettiamo
  // per sospettare la presenza di un barcode
  static const int transitionThreshold = 30;

  static BarcodeOrientationHint estimate(img.Image image) {
    // 1. Applichiamo il resize a 1024px come pattuito per non perdere dettagli
    final resized = img.copyResize(image, width: 1024);

    int verticalHits = 0;
    int horizontalHits = 0;

    // 2. Scansione Orizzontale (cerca barcode VERTICALI)
    // Usiamo passi più fitti (15 linee) per non mancare il barcode
    for (int y = resized.height ~/ 15;
        y < resized.height;
        y += resized.height ~/ 15) {
      if (_hasBarcodePattern(resized, y, isHorizontalScan: true)) {
        verticalHits++;
      }
    }

    // 3. Scansione Verticale (cerca barcode ORIZZONTALI)
    for (int x = resized.width ~/ 15;
        x < resized.width;
        x += resized.width ~/ 15) {
      if (_hasBarcodePattern(resized, x, isHorizontalScan: false)) {
        horizontalHits++;
      }
    }

    print(
        '📊 [SENSOR DEBUG] Hits -> Verticali: $verticalHits, Orizzontali: $horizontalHits');

    // Se abbiamo almeno 3 colpi verticali, è un sospetto sufficiente per tentare il Pivot
    // Ignoriamo la competizione con gli orizzontali, perché il Pivot è il nostro paracadute.
    if (verticalHits >= 3) {
      return BarcodeOrientationHint.vertical;
    }

    return BarcodeOrientationHint.none;
  }

  static bool _hasBarcodePattern(img.Image image, int offset,
      {required bool isHorizontalScan}) {
    int transitions = 0;
    int? lastBit;
    const int luminanceThreshold = 128;
    const int minTransitions = 20; // Soglia abbassata per l'orzo

    int length = isHorizontalScan ? image.width : image.height;

    for (int i = 0; i < length; i++) {
      final pixel = isHorizontalScan
          ? image.getPixel(i, offset)
          : image.getPixel(offset, i);

      // Supporto per la nuova libreria Image (pixel.r, g, b)
      double luma = (pixel.r * 0.299 + pixel.g * 0.587 + pixel.b * 0.114);
      int currentBit = luma < luminanceThreshold ? 0 : 1;

      if (lastBit != null && currentBit != lastBit) {
        transitions++;
      }
      lastBit = currentBit;
    }

    return transitions >= minTransitions && transitions < 150;
  }
}
