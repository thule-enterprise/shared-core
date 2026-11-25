import 'dart:typed_data';

abstract class VisionProvider {
  Future<Map<String, dynamic>?> analyze(Uint8List imageBytes, String prompt);
}
