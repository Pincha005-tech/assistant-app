import '../data/local/models.dart';

/// Point d'entrée du futur modèle.
/// [isReady] reste faux tant qu'aucun fournisseur n'est branché.
/// Aucune implémentation ne doit inventer une réponse à la place du modèle.
abstract class AiClient {
  const AiClient();

  bool get isReady;

  Future<String> reply(List<StoredMessage> history);
}

class UnavailableAiClient extends AiClient {
  const UnavailableAiClient();

  @override
  bool get isReady => false;

  @override
  Future<String> reply(List<StoredMessage> history) {
    throw StateError('ai_not_connected');
  }
}
