import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const String _azureKey = 'api_key_azure_ocr';
  static const String _geminiKey = 'api_key_gemini_llm';
  static const String _azureEndpointKey = 'azure_ocr_endpoint';
  static const String _openRouterKey = 'api_key_openrouter_llm'; // <--- Nuova costante

  // --- AZURE OCR KEY METHODS ---
  static Future<void> saveAzureKey(String key) async {
    await _storage.write(key: _azureKey, value: key.trim());
  }

  static Future<String?> getAzureKey() async {
    return await _storage.read(key: _azureKey);
  }

  static Future<void> deleteAzureKey() async {
    await _storage.delete(key: _azureKey);
  }

  // --- AZURE OCR ENDPOINT METHODS ---
  static Future<void> saveAzureEndpoint(String endpoint) async {
    await _storage.write(key: _azureEndpointKey, value: endpoint.trim());
  }

  static Future<String?> getAzureEndpoint() async {
    return await _storage.read(key: _azureEndpointKey);
  }

  static Future<void> deleteAzureEndpoint() async {
    await _storage.delete(key: _azureEndpointKey);
  }

  // --- GEMINI LLM METHODS ---
  static Future<void> saveGeminiKey(String key) async {
    await _storage.write(key: _geminiKey, value: key.trim());
  }

  static Future<String?> getGeminiKey() async {
    return await _storage.read(key: _geminiKey);
  }

  static Future<void> deleteGeminiKey() async {
    await _storage.delete(key: _geminiKey);
  }

  // --- OPENROUTER LLM METHODS ---
  static Future<void> saveOpenRouterKey(String key) async {
    await _storage.write(key: _openRouterKey, value: key.trim());
  }

  static Future<String?> getOpenRouterKey() async {
    return await _storage.read(key: _openRouterKey);
  }

  static Future<void> deleteOpenRouterKey() async {
    await _storage.delete(key: _openRouterKey);
  }

  // --- CLEAR ALL ---
  static Future<void> clearAllKeys() async {
    await _storage.deleteAll();
  }
}
