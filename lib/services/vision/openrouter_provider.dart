import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'vision_provider.dart';

class OpenRouterModelConfig {
  final String slug;
  final bool supportsJsonMode;
  final bool supportsVision;

  const OpenRouterModelConfig({
    required this.slug,
    this.supportsJsonMode = false,
    this.supportsVision = true,
  });
}

class OpenRouterProvider implements VisionProvider {
  final String _apiKey;
  final OpenRouterModelConfig _config;
  final String _siteUrl;
  final String _siteName;

  OpenRouterProvider({
    required String apiKey,
    required OpenRouterModelConfig config,
    String siteUrl = 'https://www.thule.it',
    String siteName = 'Thule Scan: Food',
  })  : _apiKey = apiKey.trim(),
        _config = config,
        _siteUrl = siteUrl,
        _siteName = siteName;

  @override
  Future<Map<String, dynamic>?> analyze(Uint8List bytes, String prompt) async {
    if (_apiKey.length < 20) {
      print("❌ Chiave OpenRouter non valida!");
      return null;
    }

    final client = http.Client();
    final url = Uri.parse('https://openrouter.ai/api/v1/chat/completions');

    // Prepariamo il contenuto del messaggio
    final List<Map<String, dynamic>> userContent = [
      {"type": "text", "text": prompt}
    ];

    // Se il modello supporta la vision, aggiungiamo l'immagine
    if (_config.supportsVision) {
      final String base64Image = base64Encode(bytes);
      final String imageUrl = 'data:image/jpeg;base64,$base64Image';
      userContent.add({
        "type": "image_url",
        "image_url": {"url": imageUrl}
      });
    }

    // Prepariamo il corpo della richiesta
    final Map<String, dynamic> requestBody = {
      "model": _config.slug,
      "messages": [
        {
          "role": "user",
          "content": userContent,
        }
      ],
    };

    // Attiviamo il JSON mode solo se il modello lo supporta nativamente
    if (_config.supportsJsonMode) {
      requestBody["response_format"] = {"type": "json_object"};
    }

    try {
      final response = await client.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
          // Header dinamici passati dall'app
          'HTTP-Referer': _siteUrl,
          'X-Title': _siteName,
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final String text = data['choices'][0]['message']['content'];

        print("DEBUG Raw Response (OpenRouter - ${_config.slug}):\n$text");

        // Estrazione sicura del JSON (funziona anche se il modello restituisce markdown ```json ... ```)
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
        }
      } else {
        print("❌ Errore API OpenRouter: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("DEBUG Errore durante l'analisi su OpenRouter: $e");
    } finally {
      client.close(); // Chiusura sicura del client locale
    }
    return null;
  }
}
