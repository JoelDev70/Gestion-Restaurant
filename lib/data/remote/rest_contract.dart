/// Contrat prévu pour une API REST ultérieure.
/// Aucune méthode n'est branchée : l'application persiste uniquement en local.
abstract class RestaurantRestApi {
  Uri? get baseUrl;

  Future<void> pushOrder(int orderId);

  Future<void> pullCatalog();
}

class UnconfiguredRestApi implements RestaurantRestApi {
  UnconfiguredRestApi({this.baseUrl});

  @override
  final Uri? baseUrl;

  @override
  Future<void> pushOrder(int orderId) async {
    throw StateError(
      'API REST non configurée. Définissez une URL avant de synchroniser la commande $orderId.',
    );
  }

  @override
  Future<void> pullCatalog() async {
    throw StateError('API REST non configurée. Le catalogue reste local.');
  }
}
