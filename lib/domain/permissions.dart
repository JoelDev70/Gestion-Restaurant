import 'enums.dart';

/// Droits accordés à chaque rôle. L'interface et les écritures s'y réfèrent.
bool canUse(UserRole role, AppFeature feature) {
  const all = AppFeature.values;
  if (role == UserRole.admin) return all.contains(feature);

  const server = {
    AppFeature.dashboard,
    AppFeature.orders,
    AppFeature.createOrder,
    AppFeature.editPendingOrder,
    AppFeature.cancelOrder,
    AppFeature.markServed,
    AppFeature.menuRead,
    AppFeature.tables,
    AppFeature.manageTables,
    AppFeature.paymentsRead,
  };
  const cook = {
    AppFeature.dashboard,
    AppFeature.orders,
    AppFeature.kitchen,
    AppFeature.advanceKitchen,
    AppFeature.menuRead,
  };
  const cashier = {
    AppFeature.dashboard,
    AppFeature.orders,
    AppFeature.menuRead,
    AppFeature.paymentsRead,
    AppFeature.paymentsWrite,
    AppFeature.reports,
  };
  const restaurant = {
    AppFeature.dashboard,
    AppFeature.orders,
    AppFeature.kitchen,
    AppFeature.advanceKitchen,
    AppFeature.menuRead,
    AppFeature.menuWrite,
    AppFeature.users,
    AppFeature.settings,
  };
  const courier = {AppFeature.orders};

  return switch (role) {
    UserRole.admin => true,
    UserRole.server => server.contains(feature),
    UserRole.cook => cook.contains(feature),
    UserRole.cashier => cashier.contains(feature),
    UserRole.restaurant => restaurant.contains(feature),
    UserRole.courier => courier.contains(feature),
    UserRole.customer => false,
  };
}

String homePathFor(UserRole role) => switch (role) {
      UserRole.cook => '/cuisine',
      UserRole.cashier => '/paiements',
      UserRole.customer => '/restaurants',
      UserRole.courier => '/commandes',
      _ => '/tableau-de-bord',
    };

/// Associe une route à la fonctionnalité requise. Null = accessible dès qu'on est connecté.
AppFeature? featureForPath(String path) {
  if (path.startsWith('/tableau-de-bord')) return AppFeature.dashboard;
  if (path.startsWith('/commandes')) return AppFeature.orders;
  if (path.startsWith('/cuisine')) return AppFeature.kitchen;
  if (path.startsWith('/carte')) return AppFeature.menuRead;
  if (path.startsWith('/tables')) return AppFeature.tables;
  if (path.startsWith('/paiements')) return AppFeature.paymentsRead;
  if (path.startsWith('/stocks')) return AppFeature.stock;
  if (path.startsWith('/rapports')) return AppFeature.reports;
  if (path.startsWith('/utilisateurs')) return AppFeature.users;
  if (path.startsWith('/reglages')) return AppFeature.settings;
  return null;
}
