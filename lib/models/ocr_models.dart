import 'dart:ui';

class OCRWord {
  final String text;
  final double x;
  final double y;
  final double width;
  final double height;
  final Rect? boundingBox;
  final List<String> lines;

  OCRWord({
    required this.text,
    this.x = 0.0,
    this.y = 0.0,
    this.width = 0.0,
    this.height = 0.0,
    this.boundingBox,
    this.lines = const [],
  });
}

typedef OCRBlock = OCRWord;

class OCRResponse {
  final String fullText;
  final List<String> logicalLines;
  final List<OCRWord> rawWords;
  final List<OCRWord> blocks;
  final double? confidence;
  // --- AGGIUNTA: Il campo per il barcode ricostruito ---
  final String? reconstructedBarcode;

  OCRResponse({
    required this.fullText,
    this.logicalLines = const [],
    this.rawWords = const [],
    this.blocks = const [],
    this.confidence,
    this.reconstructedBarcode, // <--- AGGIUNTA AL COSTRUTTORE
  });

  factory OCRResponse.empty() => OCRResponse(fullText: '');
}

typedef OCRResult = OCRResponse;
