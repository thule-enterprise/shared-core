import 'dart:typed_data';
import '../secure_storage_service.dart';
import '../app_preferences_service.dart';
import 'vision_provider.dart';
import 'gemini_provider.dart';
import 'openrouter_provider.dart';
import 'open_router_service.dart';

enum AiProviderType { gemini, openRouter, openai, claude, local }

class DisabledVisionProvider implements VisionProvider {
  @override
  Future<Map<String, dynamic>?> analyze(Uint8List imageBytes, String prompt) async {
    print("INFO: Fase 2 saltata. Nessun LLM configurato o chiave assente.");
    return null;
  }
}

class ProviderFactory {

/// Restituisce l'ID/Slug del modello attualmente attivo nelle preferenze
  static Future<String> getActiveModelId() async {
    final activeProviderName = await AppPreferencesService.getActiveProvider();

    if (activeProviderName == 'openRouter') {
      final selectedModelSlug = await AppPreferencesService.getOpenRouterModel();
      if (selectedModelSlug != null && selectedModelSlug.isNotEmpty) {
        return selectedModelSlug;
      }
      return 'anthropic/claude-3.5-sonnet'; // Fallback OpenRouter
    }

    return 'gemini:gemini_default'; // Default Gemini
  }

  /// Crea il provider attualmente selezionato dalle preferenze dell'utente.
  static Future<VisionProvider> createActiveProvider({
    String siteUrl = 'https://www.thule.it',
    String siteName = 'Thule Scan: Food',
  }) async {
    final activeProviderName = await AppPreferencesService.getActiveProvider();
    final type = activeProviderName == 'openRouter'
        ? AiProviderType.openRouter
        : AiProviderType.gemini;

    return create(type, siteUrl: siteUrl, siteName: siteName);
  }
  static Future<VisionProvider> create(
    AiProviderType type, {
    String siteUrl = 'https://www.thule.it',
    String siteName = 'Thule Scan: Food',
  }) async {
    switch (type) {
      case AiProviderType.openRouter:
        final openRouterKey = await SecureStorageService.getOpenRouterKey() ?? '';
        if (openRouterKey.trim().isEmpty) {
          return DisabledVisionProvider();
        }

        // 1. Recupero dello slug del modello salvato dall'utente
        String? selectedModelSlug = await AppPreferencesService.getOpenRouterModel();

        // 2. Protezione prima esecuzione: se non è ancora stato salvato un modello,
        // interroghiamo l'API per prendere il primo modello Vision attivo e lo salviamo.
        if (selectedModelSlug == null || selectedModelSlug.isEmpty) {
          final models = await OpenRouterService.fetchVisionModels(
            siteUrl: siteUrl,
            siteName: siteName,
          );
          if (models.isNotEmpty) {
            selectedModelSlug = models.first.id;
            await AppPreferencesService.saveOpenRouterModel(selectedModelSlug);
          } else {
            // Fallback estremo in caso di assenza di rete al primo avvio
            selectedModelSlug = 'anthropic/claude-3.5-sonnet';
          }
        }

        return OpenRouterProvider(
          apiKey: openRouterKey,
          config: OpenRouterModelConfig(
            slug: selectedModelSlug,
            supportsJsonMode: true,
            supportsVision: true,
          ),
          siteUrl: siteUrl,
          siteName: siteName,
        );

      case AiProviderType.gemini:
      default:
        final geminiKey = await SecureStorageService.getGeminiKey() ?? '';
        if (geminiKey.trim().isEmpty) {
          return DisabledVisionProvider();
        }
        return GeminiProvider(apiKey: geminiKey);
    }
  }
}
