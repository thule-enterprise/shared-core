import 'dart:convert';
import 'package:http/http.dart' as http;

/// Rappresenta le informazioni essenziali di un modello restituito da OpenRouter.
class OpenRouterModelInfo {
  final String id; // Es: "anthropic/claude-3.5-sonnet"
  final String name; // Es: "Anthropic: Claude 3.5 Sonnet"
  final bool supportsVision;

  const OpenRouterModelInfo({
    required this.id,
    required this.name,
    required this.supportsVision,
  });

  factory OpenRouterModelInfo.fromJson(Map<String, dynamic> json) {
    final architecture = json['architecture'] as Map<String, dynamic>?;
    final modality = architecture?['modality'] as String? ?? '';

    // Verifica se il modello accetta immagini in input (es. "text+image->text")
    final hasVision = modality.contains('image') || modality.contains('multimodal');

    return OpenRouterModelInfo(
      id: json['id'] ?? '',
      name: json['name'] ?? json['id'] ?? '',
      supportsVision: hasVision,
    );
  }
}

class OpenRouterService {
  static const String _modelsEndpoint = 'https://openrouter.ai/api/v1/models';

  /// Interroga l'API di OpenRouter e restituisce la lista ordinata dei soli modelli Vision[cite: 1].
  static Future<List<OpenRouterModelInfo>> fetchVisionModels({
    String siteUrl = 'https://netmassimo.com',
    String siteName = 'Ingredients Analyzer App',
  }) async {
    try {
      final response = await http.get(
        Uri.parse(_modelsEndpoint),
        headers: {
          'HTTP-Referer': siteUrl,
          'X-Title': siteName,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List<dynamic> modelsJson = data['data'] ?? [];

        final models = modelsJson
            .map((json) => OpenRouterModelInfo.fromJson(json))
            .where((model) => model.supportsVision)
            .toList();

        // Ordiniamo per nome per un'esperienza utente migliore nella UI[cite: 1]
        models.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

        return models;
      } else {
        print("❌ Errore HTTP recupero modelli OpenRouter: ${response.statusCode}");
      }
    } catch (e) {
      print("❌ Errore durante la chiamata API a OpenRouter: $e");
    }
    return [];
  }
}
