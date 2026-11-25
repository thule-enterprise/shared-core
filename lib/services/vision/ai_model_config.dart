class AIModelConfig {
  final String id;
  final String displayName;
  final double costPer1kInputTokens;
  final double costPer1kOutputTokens;

  const AIModelConfig({
    required this.id,
    required this.displayName,
    required this.costPer1kInputTokens,
    required this.costPer1kOutputTokens,
  });

  /// Calcolo del costo stimato
  double calculateCost(int inputTokens, int outputTokens) {
    final inputCost = (inputTokens / 1000) * costPer1kInputTokens;
    final outputCost = (outputTokens / 1000) * costPer1kOutputTokens;
    return inputCost + outputCost;
  }
}

class AIModelRegistry {
  static const fallbackModel = AIModelConfig(
    id: 'unknown',
    displayName: 'AI Model',
    costPer1kInputTokens: 0.002,
    costPer1kOutputTokens: 0.002,
  );

  /// Registro centralizzato dei modelli supportati
  static final Map<String, AIModelConfig> _models = {
    'openai/gpt-5.6-terra-pro': const AIModelConfig(
      id: 'openai/gpt-5.6-terra-pro',
      displayName: 'GPT-5.6 Terra Pro',
      costPer1kInputTokens: 0.003,
      costPer1kOutputTokens: 0.015,
    ),
    'anthropic/claude-sonnet-5': const AIModelConfig(
      id: 'anthropic/claude-sonnet-5',
      displayName: 'Claude Sonnet 5',
      costPer1kInputTokens: 0.003,
      costPer1kOutputTokens: 0.015,
    ),
    'anthropic/claude-3.5-sonnet': const AIModelConfig(
      id: 'anthropic/claude-3.5-sonnet',
      displayName: 'Claude 3.5 Sonnet',
      costPer1kInputTokens: 0.003,
      costPer1kOutputTokens: 0.015,
    ),
    'gemini:gemini_default': const AIModelConfig(
      id: 'gemini:gemini_default',
      displayName: 'Gemini Flash',
      costPer1kInputTokens: 0.00015,
      costPer1kOutputTokens: 0.0006,
    ),
  };

  /// Recupera la configurazione o ne genera una al volo se sconosciuta
  static AIModelConfig get(String modelId) {
    if (_models.containsKey(modelId)) {
      return _models[modelId]!;
    }
    return _createDynamicFallback(modelId);
  }

  static AIModelConfig _createDynamicFallback(String modelId) {
    final cleanName = modelId.split('/').last.split(':').last.replaceAll('_', ' ').toUpperCase();
    return AIModelConfig(
      id: modelId,
      displayName: cleanName.isEmpty ? fallbackModel.displayName : cleanName,
      costPer1kInputTokens: fallbackModel.costPer1kInputTokens,
      costPer1kOutputTokens: fallbackModel.costPer1kOutputTokens,
    );
  }
}
