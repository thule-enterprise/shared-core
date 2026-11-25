import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class VisionService {
  /// Invia l'immagine e il testo OCR a Gemini per l'interpretazione.
  /// Rispetta il principio: zero retry infiniti.
  Future<Map<String, dynamic>?> analyzeImage({
    required File image,
    required String prompt,
  }) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${ApiConfig.geminiModel}:generateContent?key=${ApiConfig.geminiApiKey}'
    );

    try {
      // Convertiamo l'immagine in Base64 per l'invio
      final imageBytes = await image.readAsBytes();
      final base64Image = base64Encode(imageBytes);

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": prompt},
                {
                  "inline_data": {
                    "mime_type": "image/jpeg",
                    "data": base64Image
                  }
                }
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("Errore API Gemini: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Errore connessione VisionService: $e");
      return null;
    }
  }
}
