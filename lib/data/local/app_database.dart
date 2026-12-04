import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/security/password_hash.dart';
import '../../domain/enums.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Restaurants,
    StaffUsers,
    DishCategories,
    CatalogItems,
    MenuVariants,
    MenuExtras,
    FloorTables,
    SaleOrders,
    DeliveryAssignments,
    SaleLines,
    SalePayments,
    StockItems,
    StockMoves,
    RecipeLines,
    VenueSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static QueryExecutor _open() => driftDatabase(
        name: 'resto_gestion',
        web: DriftWebOptions(
          sqlite3Wasm: Uri.parse('sqlite3.wasm'),
          driftWorker: Uri.parse('drift_worker.js'),
        ),
      );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await migrator.createAll();
          await _seed();
        },
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.createTable(restaurants);
            await migrator.addColumn(staffUsers, staffUsers.restaurantId);
            await migrator.addColumn(staffUsers, staffUsers.available);
            await migrator.addColumn(dishCategories, dishCategories.restaurantId);
            await migrator.addColumn(catalogItems, catalogItems.restaurantId);
            await migrator.addColumn(saleOrders, saleOrders.restaurantId);
            await migrator.createTable(menuVariants);
            await migrator.createTable(menuExtras);
            await migrator.createTable(deliveryAssignments);
            await customStatement(
              'INSERT INTO restaurants (name, address, city, phone, created_at) '
              'VALUES (?, ?, ?, ?, ?)',
              [
                'Brasserie Lumière',
                '14 rue des Tilleuls',
                'Lyon',
                '04 72 00 18 40',
                DateTime.now().millisecondsSinceEpoch,
              ],
            );
            final id = await customSelect(
              'SELECT id FROM restaurants WHERE name = ? ORDER BY id LIMIT 1',
              variables: [Variable.withString('Brasserie Lumière')],
            ).getSingle();
            final restaurantId = id.read<int>('id');
            await customStatement(
              'UPDATE staff_users SET restaurant_id = ?',
              [restaurantId],
            );
            await customStatement(
              'UPDATE dish_categories SET restaurant_id = ?',
              [restaurantId],
            );
            await customStatement(
              'UPDATE catalog_items SET restaurant_id = ?',
              [restaurantId],
            );
            await customStatement(
              'UPDATE sale_orders SET restaurant_id = ?',
              [restaurantId],
            );
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seed() async {
    final now = DateTime.now();
    final restaurantId = await into(restaurants).insert(
      RestaurantsCompanion.insert(
        name: 'Brasserie Lumière',
        address: '14 rue des Tilleuls',
        city: const Value('Lyon'),
        phone: '04 72 00 18 40',
        createdAt: now,
      ),
    );
    await into(venueSettings).insert(
      VenueSettingsCompanion.insert(
        restaurantName: 'Brasserie Lumière',
        address: '14 rue des Tilleuls',
        city: 'Lyon',
        phone: '04 72 00 18 40',
        currency: 'EUR',
        taxRate: 10,
        footerNote:
            'Reçu de démonstration — aucun paiement réel n\'a été encaissé.',
        demoData: const Value(true),
      ),
    );

    Future<int> user(
      String name,
      String username,
      String password,
      UserRole role, {
      int? tenantId,
    }) {
      return into(staffUsers).insert(
        StaffUsersCompanion.insert(
          fullName: name,
          username: username,
          passwordHash: hashPassword(password),
          role: role.name,
          restaurantId: Value(tenantId),
          createdAt: now,
        ),
      );
    }

    final adminId = await user('Amina Diallo', 'admin', 'Admin123!', UserRole.admin, tenantId: restaurantId);
    final serverId = await user('Marc Lefèvre', 'serveur', 'Serveur123!', UserRole.server, tenantId: restaurantId);
    final cookId = await user('Paul Morel', 'cuisinier', 'Cuisine123!', UserRole.cook, tenantId: restaurantId);
    final cashierId = await user('Léa Bernard', 'caissier', 'Caisse123!', UserRole.cashier, tenantId: restaurantId);
    await user('Inès Martin', 'inactif', 'Inactif123!', UserRole.server, tenantId: restaurantId).then((id) async {
      await (update(staffUsers)..where((t) => t.id.equals(id))).write(
        const StaffUsersCompanion(active: Value(false)),
      );
    });
    await user(
      'Gestionnaire Démo',
      'restaurant',
      'Restaurant123!',
      UserRole.restaurant,
      tenantId: restaurantId,
    );
    await user(
      'Livreur Démo',
      'livreur',
      'Livreur123!',
      UserRole.courier,
      tenantId: restaurantId,
    );
    await user('Client Démo', 'client', 'Client123!', UserRole.customer);

    final categories = <String, int>{};
    final categoryNames = [
      'Entrées',
      'Plats principaux',
      'Desserts',
      'Boissons',
      'Accompagnements',
    ];
    for (var i = 0; i < categoryNames.length; i++) {
      categories[categoryNames[i]] = await into(dishCategories).insert(
        DishCategoriesCompanion.insert(
          restaurantId: Value(restaurantId),
          name: categoryNames[i],
          sortOrder: i,
        ),
      );
    }

    Future<int> item({
      required String category,
      required String name,
      required String description,
      required double price,
      required String imageKey,
      required MenuKind kind,
      bool available = true,
    }) {
      return into(catalogItems).insert(
        CatalogItemsCompanion.insert(
          restaurantId: Value(restaurantId),
          categoryId: categories[category]!,
          name: name,
          description: Value(description),
          price: price,
          available: Value(available),
          imageKey: Value(imageKey),
          kind: kind.name,
        ),
      );
    }

    final salade = await item(
      category: 'Entrées',
      name: 'Salade de chèvre chaud',
      description: 'Mesclun, chèvre, miel et noix. Donnée de démonstration.',
      price: 9.5,
      imageKey: 'salade',
      kind: MenuKind.dish,
    );
    final soupe = await item(
      category: 'Entrées',
      name: 'Soupe à l\'oignon',
      description: 'Bouillon gratiné, croûtons et comté.',
      price: 8,
      imageKey: 'soupe',
      kind: MenuKind.dish,
    );
    final tartare = await item(
      category: 'Entrées',
      name: 'Tartare de saumon',
      description: 'Saumon frais, citron, aneth et pain grillé.',
      price: 12,
      imageKey: 'saumon',
      kind: MenuKind.dish,
    );
    final steak = await item(
      category: 'Plats principaux',
      name: 'Entrecôte grillée',
      description: 'Entrecôte 220 g, beurre maître d\'hôtel.',
      price: 24,
      imageKey: 'steak',
      kind: MenuKind.dish,
    );
    final bar = await item(
      category: 'Plats principaux',
      name: 'Filet de bar',
      description: 'Bar rôti, beurre blanc et légumes.',
      price: 26.5,
      imageKey: 'poisson',
      kind: MenuKind.dish,
    );
    final canard = await item(
      category: 'Plats principaux',
      name: 'Magret de canard',
      description: 'Magret rosée, sauce au miel.',
      price: 23,
      imageKey: 'canard',
      kind: MenuKind.dish,
    );
    final risotto = await item(
      category: 'Plats principaux',
      name: 'Risotto aux champignons',
      description: 'Riz carnaroli, champignons et parmesan.',
      price: 18.5,
      imageKey: 'risotto',
      kind: MenuKind.dish,
    );
    final burger = await item(
      category: 'Plats principaux',
      name: 'Burger maison',
      description: 'Steak haché, cheddar, oignons confits.',
      price: 16,
      imageKey: 'burger',
      kind: MenuKind.dish,
    );
    final pizza = await item(
      category: 'Plats principaux',
      name: 'Pizza margherita',
      description: 'Tomate, mozzarella, basilic.',
      price: 14,
      imageKey: 'pizza',
      kind: MenuKind.dish,
      available: false,
    );
    final tarte = await item(
      category: 'Desserts',
      name: 'Tarte au citron',
      description: 'Crème citron et meringue.',
      price: 7.5,
      imageKey: 'citron',
      kind: MenuKind.dish,
    );
    final fondant = await item(
      category: 'Desserts',
      name: 'Fondant chocolat',
      description: 'Cœur coulant et glace vanille.',
      price: 8,
      imageKey: 'chocolat',
      kind: MenuKind.dish,
    );
    final creme = await item(
      category: 'Desserts',
      name: 'Crème brûlée',
      description: 'Vanille de Madagascar.',
      price: 7,
      imageKey: 'creme',
      kind: MenuKind.dish,
    );
    final cafe = await item(
      category: 'Boissons',
      name: 'Café expresso',
      description: 'Expresso serré.',
      price: 2.5,
      imageKey: 'cafe',
      kind: MenuKind.drink,
    );
    final vin = await item(
      category: 'Boissons',
      name: 'Verre de vin rouge',
      description: 'Côtes du Rhône, 12 cl.',
      price: 6,
      imageKey: 'vin',
      kind: MenuKind.drink,
    );
    final jus = await item(
      category: 'Boissons',
      name: 'Jus d\'orange pressé',
      description: 'Oranges pressées à la commande.',
      price: 4.5,
      imageKey: 'jus',
      kind: MenuKind.drink,
    );
    final eau = await item(
      category: 'Boissons',
      name: 'Eau minérale',
      description: '50 cl, plate ou gazeuse.',
      price: 3,
      imageKey: 'eau',
      kind: MenuKind.drink,
    );
    final frites = await item(
      category: 'Accompagnements',
      name: 'Frites maison',
      description: 'Pommes de terre fraîches.',
      price: 4,
      imageKey: 'frites',
      kind: MenuKind.side,
    );
    final legumes = await item(
      category: 'Accompagnements',
      name: 'Légumes de saison',
      description: 'Poêlée du jour.',
      price: 4.5,
      imageKey: 'legumes',
      kind: MenuKind.side,
    );
    await item(
      category: 'Accompagnements',
      name: 'Pain et beurre',
      description: 'Pain de campagne.',
      price: 2,
      imageKey: 'pain',
      kind: MenuKind.side,
    );
    await into(menuVariants).insert(
      MenuVariantsCompanion.insert(
        menuItemId: steak,
        name: '180 g',
        price: 21,
      ),
    );
    await into(menuVariants).insert(
      MenuVariantsCompanion.insert(
        menuItemId: steak,
        name: '300 g',
        price: 30,
      ),
    );
    await into(menuExtras).insert(
      MenuExtrasCompanion.insert(menuItemId: burger, name: 'Bacon', price: 2),
    );

    final tableIds = <int, int>{};
    const capacities = [2, 2, 4, 4, 4, 4, 6, 6, 2, 8, 4, 2];
    const statuses = [
      TableStatus.occupied,
      TableStatus.free,
      TableStatus.occupied,
      TableStatus.free,
      TableStatus.occupied,
      TableStatus.reserved,
      TableStatus.free,
      TableStatus.occupied,
      TableStatus.free,
      TableStatus.free,
      TableStatus.reserved,
      TableStatus.free,
    ];
    for (var n = 1; n <= 12; n++) {
      tableIds[n] = await into(floorTables).insert(
        FloorTablesCompanion.insert(
          number: n,
          capacity: capacities[n - 1],
          status: statuses[n - 1].name,
        ),
      );
    }

    Future<int> ingredient(String name, String unit, double qty, double alert) {
      return into(stockItems).insert(
        StockItemsCompanion.insert(
          name: name,
          unit: unit,
          quantity: qty,
          alertThreshold: alert,
        ),
      );
    }

    final boeuf = await ingredient('Entrecôte', 'kg', 6.4, 2);
    final saumon = await ingredient('Saumon frais', 'kg', 1.2, 1.5);
    final magret = await ingredient('Magret de canard', 'pièce', 8, 3);
    final champignons = await ingredient('Champignons', 'kg', 2.4, 1);
    final pain = await ingredient('Pain', 'pièce', 18, 6);
    final citron = await ingredient('Citrons', 'kg', 0.4, 1);
    final chocolat = await ingredient('Chocolat', 'kg', 1.8, 0.8);
    final cafeGrain = await ingredient('Café en grains', 'kg', 3.2, 1);
    final vinStock = await ingredient('Vin rouge', 'bouteille', 14, 6);
    final orange = await ingredient('Oranges', 'kg', 4, 2);
    final pdt = await ingredient('Pommes de terre', 'kg', 12, 4);
    final saladeStock = await ingredient('Mesclun', 'kg', 1.1, 0.8);

    Future<void> recipe(int menuId, int ingredientId, double qty) {
      return into(recipeLines).insert(
        RecipeLinesCompanion.insert(
          menuItemId: menuId,
          ingredientId: ingredientId,
          quantity: qty,
        ),
      );
    }

    await recipe(steak, boeuf, 0.22);
    await recipe(tartare, saumon, 0.12);
    await recipe(tartare, pain, 0.2);
    await recipe(canard, magret, 1);
    await recipe(risotto, champignons, 0.15);
    await recipe(salade, saladeStock, 0.08);
    await recipe(frites, pdt, 0.25);
    await recipe(tarte, citron, 0.08);
    await recipe(fondant, chocolat, 0.06);
    await recipe(cafe, cafeGrain, 0.012);
    await recipe(vin, vinStock, 0.17);
    await recipe(jus, orange, 0.25);

    await into(stockMoves).insert(
      StockMovesCompanion.insert(
        ingredientId: citron,
        direction: StockDirection.outbound.name,
        quantity: 0.6,
        reason: 'Préparation pâtisserie — donnée de démonstration',
        createdAt: now.subtract(const Duration(hours: 5)),
        userId: Value(cookId),
      ),
    );
    await into(stockMoves).insert(
      StockMovesCompanion.insert(
        ingredientId: pdt,
        direction: StockDirection.inbound.name,
        quantity: 10,
        reason: 'Livraison du matin — donnée de démonstration',
        createdAt: now.subtract(const Duration(hours: 8)),
        userId: Value(adminId),
      ),
    );

    Future<int> order({
      required String number,
      required OrderType type,
      int? tableNumber,
      required OrderStatus status,
      required int author,
      required DateTime created,
      double discount = 0,
      String notes = '',
      String customer = '',
      String address = '',
      bool stockApplied = false,
      required List<({int item, String name, double price, int qty, String notes})> lines,
    }) async {
      final id = await into(saleOrders).insert(
        SaleOrdersCompanion.insert(
          restaurantId: Value(restaurantId),
          number: number,
          type: type.name,
          tableId: Value(tableNumber == null ? null : tableIds[tableNumber]),
          status: status.name,
          discountPercent: Value(discount),
          notes: Value(notes),
          customerName: Value(customer),
          deliveryAddress: Value(address),
          createdBy: author,
          createdAt: created,
          updatedAt: created,
          stockApplied: Value(stockApplied),
        ),
      );
      for (final line in lines) {
        await into(saleLines).insert(
          SaleLinesCompanion.insert(
            orderId: id,
            menuItemId: line.item,
            itemName: line.name,
            unitPrice: line.price,
            quantity: line.qty,
            notes: Value(line.notes),
          ),
        );
      }
      return id;
    }

    final day = DateTime(now.year, now.month, now.day);
    String stamp(DateTime d) =>
        '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

    await order(
      number: 'CMD-${stamp(day)}-001',
      type: OrderType.dineIn,
      tableNumber: 1,
      status: OrderStatus.preparing,
      author: serverId,
      created: now.subtract(const Duration(minutes: 35)),
      notes: 'Sans oignons pour la salade.',
      stockApplied: true,
      lines: [
        (item: salade, name: 'Salade de chèvre chaud', price: 9.5, qty: 2, notes: 'Sans noix'),
        (item: steak, name: 'Entrecôte grillée', price: 24, qty: 2, notes: 'Cuisson saignante'),
        (item: frites, name: 'Frites maison', price: 4, qty: 2, notes: ''),
        (item: vin, name: 'Verre de vin rouge', price: 6, qty: 2, notes: ''),
      ],
    );
    await order(
      number: 'CMD-${stamp(day)}-002',
      type: OrderType.dineIn,
      tableNumber: 3,
      status: OrderStatus.pending,
      author: serverId,
      created: now.subtract(const Duration(minutes: 12)),
      customer: 'Table famille',
      lines: [
        (item: soupe, name: 'Soupe à l\'oignon', price: 8, qty: 1, notes: ''),
        (item: burger, name: 'Burger maison', price: 16, qty: 2, notes: 'Un sans cheddar'),
        (item: jus, name: 'Jus d\'orange pressé', price: 4.5, qty: 2, notes: ''),
      ],
    );
    final confirmed = await order(
      number: 'CMD-${stamp(day)}-003',
      type: OrderType.dineIn,
      tableNumber: 5,
      status: OrderStatus.confirmed,
      author: serverId,
      created: now.subtract(const Duration(minutes: 8)),
      stockApplied: true,
      lines: [
        (item: tartare, name: 'Tartare de saumon', price: 12, qty: 1, notes: ''),
        (item: bar, name: 'Filet de bar', price: 26.5, qty: 1, notes: 'Sauce à part'),
        (item: eau, name: 'Eau minérale', price: 3, qty: 1, notes: 'Gazeuse'),
      ],
    );
    final ready = await order(
      number: 'CMD-${stamp(day)}-004',
      type: OrderType.takeaway,
      status: OrderStatus.ready,
      author: serverId,
      created: now.subtract(const Duration(minutes: 25)),
      customer: 'Camille R.',
      stockApplied: true,
      lines: [
        (item: risotto, name: 'Risotto aux champignons', price: 18.5, qty: 1, notes: ''),
        (item: cafe, name: 'Café expresso', price: 2.5, qty: 1, notes: ''),
      ],
    );
    final served = await order(
      number: 'CMD-${stamp(day)}-005',
      type: OrderType.dineIn,
      tableNumber: 8,
      status: OrderStatus.served,
      author: serverId,
      created: now.subtract(const Duration(hours: 1, minutes: 10)),
      discount: 10,
      stockApplied: true,
      notes: 'Anniversaire, réduction accordée.',
      lines: [
        (item: canard, name: 'Magret de canard', price: 23, qty: 2, notes: ''),
        (item: legumes, name: 'Légumes de saison', price: 4.5, qty: 2, notes: ''),
        (item: tarte, name: 'Tarte au citron', price: 7.5, qty: 2, notes: ''),
      ],
    );
    final paid = await order(
      number: 'CMD-${stamp(day)}-006',
      type: OrderType.delivery,
      status: OrderStatus.paid,
      author: serverId,
      created: now.subtract(const Duration(hours: 2)),
      customer: 'Nadia K.',
      address: '8 quai Saint-Vincent, Lyon',
      stockApplied: true,
      lines: [
        (item: burger, name: 'Burger maison', price: 16, qty: 1, notes: ''),
        (item: frites, name: 'Frites maison', price: 4, qty: 1, notes: ''),
        (item: fondant, name: 'Fondant chocolat', price: 8, qty: 1, notes: ''),
      ],
    );
    await order(
      number: 'CMD-${stamp(day)}-007',
      type: OrderType.dineIn,
      tableNumber: 2,
      status: OrderStatus.cancelled,
      author: serverId,
      created: now.subtract(const Duration(hours: 3)),
      notes: 'Client parti avant envoi en cuisine.',
      lines: [
        (item: pizza, name: 'Pizza margherita', price: 14, qty: 1, notes: ''),
      ],
    );

    final yesterday = day.subtract(const Duration(days: 1, hours: -13));
    final paidYesterday = await order(
      number: 'CMD-${stamp(yesterday)}-014',
      type: OrderType.dineIn,
      status: OrderStatus.paid,
      author: serverId,
      created: yesterday,
      stockApplied: true,
      lines: [
        (item: steak, name: 'Entrecôte grillée', price: 24, qty: 3, notes: ''),
        (item: vin, name: 'Verre de vin rouge', price: 6, qty: 3, notes: ''),
        (item: creme, name: 'Crème brûlée', price: 7, qty: 2, notes: ''),
      ],
    );
    final weekAgo = day.subtract(const Duration(days: 6, hours: -19));
    final paidWeek = await order(
      number: 'CMD-${stamp(weekAgo)}-003',
      type: OrderType.takeaway,
      status: OrderStatus.paid,
      author: cashierId,
      created: weekAgo,
      stockApplied: true,
      customer: 'Julien P.',
      lines: [
        (item: soupe, name: 'Soupe à l\'oignon', price: 8, qty: 2, notes: ''),
        (item: cafe, name: 'Café expresso', price: 2.5, qty: 2, notes: ''),
      ],
    );

    Future<void> pay(int orderId, PaymentMethod method, double amount, DateTime at) {
      final ref = 'REC-${at.millisecondsSinceEpoch.toString().substring(6)}';
      return into(salePayments).insert(
        SalePaymentsCompanion.insert(
          orderId: orderId,
          method: method.name,
          amount: amount,
          cashierId: cashierId,
          createdAt: at,
          reference: ref,
        ),
      );
    }

    await pay(served, PaymentMethod.card, 30, now.subtract(const Duration(minutes: 20)));
    await pay(paid, PaymentMethod.mobileMoney, 28, now.subtract(const Duration(hours: 1, minutes: 40)));
    await pay(paidYesterday, PaymentMethod.cash, 104, yesterday.add(const Duration(hours: 1)));
    await pay(paidWeek, PaymentMethod.card, 21, weekAgo.add(const Duration(minutes: 20)));
    await pay(ready, PaymentMethod.cash, 10, now.subtract(const Duration(minutes: 5)));

    // La commande confirmée sert d'exemple de file cuisine.
    await (update(saleOrders)..where((t) => t.id.equals(confirmed))).write(
      SaleOrdersCompanion(updatedAt: Value(now.subtract(const Duration(minutes: 6)))),
    );
  }
}
