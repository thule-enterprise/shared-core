import 'package:shared_preferences/shared_preferences.dart';

class AppPreferencesService {
  static const String _openRouterModelKey = 'openrouter_selected_model';
  static const String _activeProviderKey = 'active_vision_provider';

  /// Salva lo slug del modello OpenRouter selezionato.
  static Future<void> saveOpenRouterModel(String modelSlug) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_openRouterModelKey, modelSlug);
  }

  /// Recupera lo slug del modello salvato. Ritorna `null` se non è ancora stato salvato nulla.
  static Future<String?> getOpenRouterModel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_openRouterModelKey);
  }

  /// Salva il provider attivo ('gemini' oppure 'openRouter').
  static Future<void> saveActiveProvider(String providerName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeProviderKey, providerName);
  }

  /// Recupera il provider attivo. Di default restituisce 'gemini'.
  static Future<String> getActiveProvider() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeProviderKey) ?? 'gemini';
  }

  /// Recupera il modello selezionato in base al provider specificato ('openRouter' o 'gemini').
  static Future<String> getSelectedModelForProvider(String provider) async {
    if (provider == 'openRouter') {
      final model = await getOpenRouterModel();
      return model ?? 'default_openrouter';
    }
    // Per Gemini restituiamo l'identificatore standard
    return 'gemini_default';
  }
}
