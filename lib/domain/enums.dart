/// Rôles, statuts et types métier de la gestion de restaurant.
library;

enum UserRole { admin, server, cook, cashier, restaurant, courier, customer }

enum OrderType { dineIn, takeaway, delivery }

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  inDelivery,
  delivered,
  served,
  cancelled,
  paid,
}

enum TableStatus { free, occupied, reserved }

enum PaymentMethod { cash, mobileMoney, card }

enum StockDirection { inbound, outbound }

enum MenuKind { dish, drink, side }

enum AppFeature {
  dashboard,
  orders,
  createOrder,
  editPendingOrder,
  cancelOrder,
  kitchen,
  advanceKitchen,
  markServed,
  menuRead,
  menuWrite,
  tables,
  manageTables,
  paymentsRead,
  paymentsWrite,
  stock,
  reports,
  users,
  settings,
}

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
    UserRole.admin => 'Administrateur',
    UserRole.server => 'Réceptionniste / Serveur',
    UserRole.cook => 'Cuisinier',
    UserRole.cashier => 'Caissier',
    UserRole.restaurant => 'Restaurant',
    UserRole.courier => 'Livreur',
    UserRole.customer => 'Client',
  };
}

extension OrderTypeLabel on OrderType {
  String get label => switch (this) {
    OrderType.dineIn => 'Sur place',
    OrderType.takeaway => 'À emporter',
    OrderType.delivery => 'Livraison',
  };
}

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => 'En attente',
    OrderStatus.confirmed => 'Confirmée',
    OrderStatus.preparing => 'En préparation',
    OrderStatus.ready => 'Prête',
    OrderStatus.inDelivery => 'En livraison',
    OrderStatus.delivered => 'Livrée',
    OrderStatus.served => 'Servie / Livrée',
    OrderStatus.cancelled => 'Annulée',
    OrderStatus.paid => 'Payée',
  };

  bool get isOpen =>
      this != OrderStatus.cancelled &&
      this != OrderStatus.paid &&
      this != OrderStatus.delivered;
}

extension TableStatusLabel on TableStatus {
  String get label => switch (this) {
    TableStatus.free => 'Libre',
    TableStatus.occupied => 'Occupée',
    TableStatus.reserved => 'Réservée',
  };
}

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.cash => 'Espèces',
    PaymentMethod.mobileMoney => 'Mobile Money',
    PaymentMethod.card => 'Carte bancaire',
  };
}

extension MenuKindLabel on MenuKind {
  String get label => switch (this) {
    MenuKind.dish => 'Plat',
    MenuKind.drink => 'Boisson',
    MenuKind.side => 'Accompagnement',
  };
}

extension StockDirectionLabel on StockDirection {
  String get label => switch (this) {
    StockDirection.inbound => 'Entrée',
    StockDirection.outbound => 'Sortie',
  };
}
