import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'vision_provider.dart';

class GeminiProvider implements VisionProvider {
  final String _apiKey;
  late final GenerativeModel _model;

  GeminiProvider({required String apiKey}) : _apiKey = apiKey.trim() {
    print("DEBUG: GeminiProvider pronto. Lunghezza chiave: ${_apiKey.length}");

    _model = GenerativeModel(
      model: 'gemini-3.8-flash',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.0,
        topP: 0.1,
        topK: 1,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>?> analyze(Uint8List bytes, String prompt) async {
    if (_apiKey.length < 30) {
      print("❌ Chiave troppo corta o non caricata correttamente!");
      return null;
    }

    final content = [
      Content.multi([
        TextPart(prompt),
        DataPart('image/jpeg', bytes),
      ])
    ];

    try {
      final response = await _model.generateContent(content);
      final text = response.text;

      if (text != null) {
        print("DEBUG Raw Response:\n$text");

        // Cerchiamo il JSON dentro il tema
        int start = text.indexOf('{');
        int end = text.lastIndexOf('}');

        if (start != -1 && end != -1 && end > start) {
          String jsonPart = text.substring(start, end + 1);
          try {
            return jsonDecode(jsonPart) as Map<String, dynamic>;
          } catch (e) {
            print("❌ Errore nel parsing del JSON estratto: $e");
            return null;
          }
        } else {
          print("❌ Nessun JSON trovato nel testo di Gemini!");
          return null;
        }
      }
    } catch (e) {
      print("DEBUG Errore durante l'analisi: $e");
      rethrow;
    }
    return null;
  }
}
