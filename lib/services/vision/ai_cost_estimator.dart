import 'ai_model_config.dart';

class AICostEstimator {
  /// Restituisce la stima formattata sincronicamente ($0.001 / <$0.001)
  static String estimateCallCost({
    required String modelId,
    int estimatedInputTokens = 1000,
    int estimatedOutputTokens = 500,
  }) {
    final config = AIModelRegistry.get(modelId);
    final costUSD = config.calculateCost(estimatedInputTokens, estimatedOutputTokens);

    if (costUSD < 0.001) {
      return '<\$0.001';
    }
    return '\$${costUSD.toStringAsFixed(3)}';
  }

  /// Restituisce il nome amichevole del modello
  static String getFriendlyModelName(String modelId) {
    return AIModelRegistry.get(modelId).displayName;
  }
}
