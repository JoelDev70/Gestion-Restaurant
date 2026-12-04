import 'package:drift/drift.dart';

import '../core/security/password_hash.dart';
import '../domain/enums.dart';
import '../domain/models.dart';
import '../domain/order_rules.dart';
import '../domain/permissions.dart';
import 'local/app_database.dart';

class RestaurantRepository {
  RestaurantRepository(this.db);

  final AppDatabase db;
  StaffAccount? currentAccount;
  int? selectedRestaurantId;

  Future<void> startSession(StaffAccount account) async {
    currentAccount = account;
    selectedRestaurantId = account.restaurantId;
    if (selectedRestaurantId == null) {
      final first =
          await (db.select(db.restaurants)
                ..orderBy([(t) => OrderingTerm.asc(t.id)])
                ..limit(1))
              .getSingleOrNull();
      selectedRestaurantId = first?.id;
    }
  }

  Future<void> selectRestaurant(int restaurantId) async {
    if (currentAccount?.role != UserRole.customer) {
      throw StateError('Seul un client peut choisir un restaurant.');
    }
    final restaurant = await (db.select(
      db.restaurants,
    )..where((t) => t.id.equals(restaurantId))).getSingleOrNull();
    if (restaurant == null) throw ArgumentError('Restaurant introuvable.');
    selectedRestaurantId = restaurantId;
  }

  int? _readRestaurantId(int? requestedId) {
    final account = currentAccount;
    final tenantId = requestedId ?? selectedRestaurantId;
    if (account != null &&
        account.role != UserRole.customer &&
        tenantId != account.restaurantId) {
      throw StateError('Accès limité aux données de votre restaurant.');
    }
    return tenantId;
  }

  Future<StaffAccount?> authenticate(String username, String password) async {
    final row =
        await (db.select(db.staffUsers)..where(
              (t) =>
                  t.username.equals(username.trim().toLowerCase()) &
                  t.active.equals(true),
            ))
            .getSingleOrNull();
    if (row == null || !passwordMatches(password, row.passwordHash)) {
      return null;
    }
    return StaffAccount(
      id: row.id,
      fullName: row.fullName,
      username: row.username,
      role: UserRole.values.byName(row.role),
      active: row.active,
      createdAt: row.createdAt,
      restaurantId: row.restaurantId,
      available: row.available,
    );
  }

  Future<List<RestaurantProfile>> restaurants() async {
    final rows = await (db.select(
      db.restaurants,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
    return rows
        .map(
          (row) => RestaurantProfile(
            id: row.id,
            name: row.name,
            address: row.address,
            city: row.city,
            phone: row.phone,
          ),
        )
        .toList();
  }

  Future<StaffAccount> registerRestaurant({
    required String restaurantName,
    required String address,
    required String phone,
    required String fullName,
    required String username,
    required String password,
  }) async {
    _validateRegistration(fullName, username, password);
    if (restaurantName.trim().isEmpty ||
        address.trim().isEmpty ||
        phone.trim().isEmpty) {
      throw ArgumentError('Renseignez le nom, l’adresse et le téléphone.');
    }
    return db.transaction(() async {
      final now = DateTime.now();
      final restaurantId = await db
          .into(db.restaurants)
          .insert(
            RestaurantsCompanion.insert(
              name: restaurantName.trim(),
              address: address.trim(),
              phone: phone.trim(),
              createdAt: now,
            ),
          );
      final userId = await _insertAccount(
        fullName: fullName,
        username: username,
        password: password,
        role: UserRole.restaurant,
        restaurantId: restaurantId,
        createdAt: now,
      );
      for (final (index, name) in [
        'Entrées',
        'Plats principaux',
        'Desserts',
        'Boissons',
        'Accompagnements',
      ].indexed) {
        await db
            .into(db.dishCategories)
            .insert(
              DishCategoriesCompanion.insert(
                restaurantId: Value(restaurantId),
                name: name,
                sortOrder: index,
              ),
            );
      }
      return StaffAccount(
        id: userId,
        fullName: fullName.trim(),
        username: username.trim().toLowerCase(),
        role: UserRole.restaurant,
        active: true,
        createdAt: now,
        restaurantId: restaurantId,
      );
    });
  }

  Future<StaffAccount> registerCustomer({
    required String fullName,
    required String username,
    required String password,
  }) async {
    _validateRegistration(fullName, username, password);
    final now = DateTime.now();
    final userId = await _insertAccount(
      fullName: fullName,
      username: username,
      password: password,
      role: UserRole.customer,
      createdAt: now,
    );
    return StaffAccount(
      id: userId,
      fullName: fullName.trim(),
      username: username.trim().toLowerCase(),
      role: UserRole.customer,
      active: true,
      createdAt: now,
    );
  }

  Future<StaffAccount> registerCourier({
    required String fullName,
    required String username,
    required String password,
    required int restaurantId,
  }) async {
    _validateRegistration(fullName, username, password);
    final restaurant = await (db.select(
      db.restaurants,
    )..where((t) => t.id.equals(restaurantId))).getSingleOrNull();
    if (restaurant == null) throw ArgumentError('Restaurant introuvable.');
    final now = DateTime.now();
    final userId = await _insertAccount(
      fullName: fullName,
      username: username,
      password: password,
      role: UserRole.courier,
      restaurantId: restaurantId,
      createdAt: now,
    );
    return StaffAccount(
      id: userId,
      fullName: fullName.trim(),
      username: username.trim().toLowerCase(),
      role: UserRole.courier,
      active: true,
      createdAt: now,
      restaurantId: restaurantId,
    );
  }

  void _validateRegistration(
    String fullName,
    String username,
    String password,
  ) {
    if (fullName.trim().isEmpty || username.trim().isEmpty) {
      throw ArgumentError('Le nom et l’identifiant sont obligatoires.');
    }
    if (password.length < 8) {
      throw ArgumentError(
        'Le mot de passe doit contenir au moins 8 caractères.',
      );
    }
  }

  Future<int> _insertAccount({
    required String fullName,
    required String username,
    required String password,
    required UserRole role,
    required DateTime createdAt,
    int? restaurantId,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final duplicate = await (db.select(
      db.staffUsers,
    )..where((t) => t.username.equals(normalizedUsername))).getSingleOrNull();
    if (duplicate != null) {
      throw ArgumentError('Cet identifiant est déjà utilisé.');
    }
    return db
        .into(db.staffUsers)
        .insert(
          StaffUsersCompanion.insert(
            fullName: fullName.trim(),
            username: normalizedUsername,
            passwordHash: hashPassword(password),
            role: role.name,
            restaurantId: Value(restaurantId),
            createdAt: createdAt,
          ),
        );
  }

  Future<VenueProfile> venue() async {
    final restaurantId = _readRestaurantId(selectedRestaurantId);
    final restaurant = restaurantId == null
        ? null
        : await (db.select(
            db.restaurants,
          )..where((t) => t.id.equals(restaurantId))).getSingleOrNull();
    final settings = await db.select(db.venueSettings).getSingleOrNull();
    return VenueProfile(
      restaurantName: restaurant?.name ?? settings?.restaurantName ?? '',
      address: restaurant?.address ?? settings?.address ?? '',
      city: restaurant?.city ?? settings?.city ?? '',
      phone: restaurant?.phone ?? settings?.phone ?? '',
      currency: settings?.currency ?? 'EUR',
      taxRate: settings?.taxRate ?? 0,
      footerNote: settings?.footerNote ?? '',
      demoData: settings?.demoData ?? false,
    );
  }

  Future<List<MenuCategory>> categories({int? restaurantId}) async {
    final tenantId = _readRestaurantId(restaurantId);
    if (tenantId == null) return [];
    final rows =
        await (db.select(db.dishCategories)
              ..where((t) => t.restaurantId.equals(tenantId))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    return rows
        .map(
          (row) => MenuCategory(
            id: row.id,
            name: row.name,
            sortOrder: row.sortOrder,
          ),
        )
        .toList();
  }

  Future<List<CatalogItem>> catalog({int? restaurantId}) async {
    final tenantId = _readRestaurantId(restaurantId);
    if (tenantId == null) return [];
    final query = db.select(db.catalogItems).join([
      innerJoin(
        db.dishCategories,
        db.dishCategories.id.equalsExp(db.catalogItems.categoryId),
      ),
    ])..where(db.catalogItems.restaurantId.equals(tenantId));
    final rows = await query.get();
    final items = <CatalogItem>[];
    for (final row in rows) {
      final item = row.readTable(db.catalogItems);
      final category = row.readTable(db.dishCategories);
      final variants = await (db.select(
        db.menuVariants,
      )..where((t) => t.menuItemId.equals(item.id))).get();
      final extras = await (db.select(
        db.menuExtras,
      )..where((t) => t.menuItemId.equals(item.id))).get();
      items.add(
        CatalogItem(
          id: item.id,
          categoryId: item.categoryId,
          categoryName: category.name,
          name: item.name,
          description: item.description,
          price: item.price,
          available: item.available,
          imageKey: item.imageKey,
          kind: MenuKind.values.byName(item.kind),
          restaurantId: item.restaurantId,
          variants: variants
              .map(
                (variant) => MenuVariant(
                  id: variant.id,
                  name: variant.name,
                  price: variant.price,
                ),
              )
              .toList(),
          extras: extras
              .map(
                (extra) => MenuExtra(
                  id: extra.id,
                  name: extra.name,
                  price: extra.price,
                ),
              )
              .toList(),
        ),
      );
    }
    return items;
  }

  int _managerRestaurantId() {
    final account = currentAccount;
    if (account == null ||
        (account.role != UserRole.restaurant &&
            account.role != UserRole.admin) ||
        account.restaurantId == null) {
      throw StateError('Accès réservé à la gestion de votre restaurant.');
    }
    return account.restaurantId!;
  }

  Future<int> addCategory(String name) async {
    final restaurantId = _managerRestaurantId();
    if (name.trim().isEmpty) {
      throw ArgumentError('Le nom de catégorie est requis.');
    }
    final current = await categories(restaurantId: restaurantId);
    return db
        .into(db.dishCategories)
        .insert(
          DishCategoriesCompanion.insert(
            restaurantId: Value(restaurantId),
            name: name.trim(),
            sortOrder: current.length,
          ),
        );
  }

  Future<void> renameCategory(int id, String name) async {
    final restaurantId = _managerRestaurantId();
    if (name.trim().isEmpty) {
      throw ArgumentError('Le nom de catégorie est requis.');
    }
    final category =
        await (db.select(db.dishCategories)..where(
              (t) => t.id.equals(id) & t.restaurantId.equals(restaurantId),
            ))
            .getSingleOrNull();
    if (category == null) throw ArgumentError('Catégorie introuvable.');
    await (db.update(db.dishCategories)..where((t) => t.id.equals(id))).write(
      DishCategoriesCompanion(name: Value(name.trim())),
    );
  }

  Future<void> deleteCategory(int id) async {
    final restaurantId = _managerRestaurantId();
    final category =
        await (db.select(db.dishCategories)..where(
              (t) => t.id.equals(id) & t.restaurantId.equals(restaurantId),
            ))
            .getSingleOrNull();
    if (category == null) throw ArgumentError('Catégorie introuvable.');
    final products = await (db.select(
      db.catalogItems,
    )..where((t) => t.categoryId.equals(id))).get();
    if (products.isNotEmpty) {
      throw StateError(
        'Supprimez ou déplacez les produits de cette catégorie.',
      );
    }
    await (db.delete(db.dishCategories)..where((t) => t.id.equals(id))).go();
  }

  Future<int> saveCatalogItem({
    int? id,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required MenuKind kind,
    required bool available,
    required List<({String name, double price})> variants,
    required List<({String name, double price})> extras,
  }) async {
    final restaurantId = _managerRestaurantId();
    if (name.trim().isEmpty || !price.isFinite || price < 0) {
      throw ArgumentError('Nom requis et prix positif.');
    }
    final category =
        await (db.select(db.dishCategories)..where(
              (t) =>
                  t.id.equals(categoryId) & t.restaurantId.equals(restaurantId),
            ))
            .getSingleOrNull();
    if (category == null) throw ArgumentError('Catégorie invalide.');
    for (final option in [...variants, ...extras]) {
      if (option.name.trim().isEmpty ||
          !option.price.isFinite ||
          option.price < 0) {
        throw ArgumentError(
          'Chaque taille ou supplément doit avoir un nom et un prix positif.',
        );
      }
    }
    return db.transaction(() async {
      final itemId = id == null
          ? await db
                .into(db.catalogItems)
                .insert(
                  CatalogItemsCompanion.insert(
                    restaurantId: Value(restaurantId),
                    categoryId: categoryId,
                    name: name.trim(),
                    description: Value(description.trim()),
                    price: price,
                    available: Value(available),
                    kind: kind.name,
                  ),
                )
          : await (db.update(db.catalogItems)..where(
                  (t) => t.id.equals(id) & t.restaurantId.equals(restaurantId),
                ))
                .write(
                  CatalogItemsCompanion(
                    categoryId: Value(categoryId),
                    name: Value(name.trim()),
                    description: Value(description.trim()),
                    price: Value(price),
                    available: Value(available),
                    kind: Value(kind.name),
                  ),
                )
                .then((_) => id);
      if (id != null) {
        final existing =
            await (db.select(db.catalogItems)..where(
                  (t) => t.id.equals(id) & t.restaurantId.equals(restaurantId),
                ))
                .getSingleOrNull();
        if (existing == null) throw ArgumentError('Produit introuvable.');
        await (db.delete(
          db.menuVariants,
        )..where((t) => t.menuItemId.equals(itemId))).go();
        await (db.delete(
          db.menuExtras,
        )..where((t) => t.menuItemId.equals(itemId))).go();
      }
      for (final variant in variants) {
        await db
            .into(db.menuVariants)
            .insert(
              MenuVariantsCompanion.insert(
                menuItemId: itemId,
                name: variant.name.trim(),
                price: variant.price,
              ),
            );
      }
      for (final extra in extras) {
        await db
            .into(db.menuExtras)
            .insert(
              MenuExtrasCompanion.insert(
                menuItemId: itemId,
                name: extra.name.trim(),
                price: extra.price,
              ),
            );
      }
      return itemId;
    });
  }

  Future<void> deleteCatalogItem(int id) async {
    final restaurantId = _managerRestaurantId();
    final item =
        await (db.select(db.catalogItems)..where(
              (t) => t.id.equals(id) & t.restaurantId.equals(restaurantId),
            ))
            .getSingleOrNull();
    if (item == null) throw ArgumentError('Produit introuvable.');
    await db.transaction(() async {
      await (db.delete(
        db.recipeLines,
      )..where((t) => t.menuItemId.equals(id))).go();
      await (db.delete(
        db.menuVariants,
      )..where((t) => t.menuItemId.equals(id))).go();
      await (db.delete(
        db.menuExtras,
      )..where((t) => t.menuItemId.equals(id))).go();
      await (db.delete(db.catalogItems)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<List<DiningTable>> tables() async {
    final rows = await (db.select(
      db.floorTables,
    )..orderBy([(t) => OrderingTerm.asc(t.number)])).get();
    final result = <DiningTable>[];
    for (final row in rows) {
      final open =
          await (db.select(db.saleOrders)
                ..where(
                  (t) =>
                      t.tableId.equals(row.id) &
                      t.status.isNotIn([
                        OrderStatus.cancelled.name,
                        OrderStatus.paid.name,
                      ]),
                )
                ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
                ..limit(1))
              .getSingleOrNull();
      result.add(
        DiningTable(
          id: row.id,
          number: row.number,
          capacity: row.capacity,
          status: TableStatus.values.byName(row.status),
          openOrderId: open?.id,
          openOrderNumber: open?.number,
        ),
      );
    }
    return result;
  }

  Future<List<CustomerOrder>> orders() async {
    final query = db.select(db.saleOrders);
    final account = currentAccount;
    if (account == null) return [];
    if (account.role == UserRole.customer) {
      query.where((t) => t.createdBy.equals(account.id));
    } else if (account.role == UserRole.courier) {
      final assignments = await (db.select(
        db.deliveryAssignments,
      )..where((t) => t.courierId.equals(account.id))).get();
      final orderIds = assignments.map((assignment) => assignment.orderId);
      if (orderIds.isEmpty) return [];
      query.where((t) => t.id.isIn(orderIds));
    } else if (account.restaurantId != null) {
      query.where((t) => t.restaurantId.equals(account.restaurantId!));
    } else {
      return [];
    }
    query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    final result = <CustomerOrder>[];
    for (final row in rows) {
      result.add(await _orderFromRow(row));
    }
    return result;
  }

  Future<CustomerOrder?> orderById(int id) async {
    final row = await (db.select(
      db.saleOrders,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row != null && !await _canAccessOrder(row)) return null;
    return row == null ? null : _orderFromRow(row);
  }

  Future<bool> _canAccessOrder(SaleOrderRow order) async {
    final account = currentAccount;
    if (account == null) return false;
    if (account.role == UserRole.customer) return order.createdBy == account.id;
    if (account.role == UserRole.courier) {
      final assignment =
          await (db.select(db.deliveryAssignments)..where(
                (t) =>
                    t.orderId.equals(order.id) & t.courierId.equals(account.id),
              ))
              .getSingleOrNull();
      return assignment != null;
    }
    return account.restaurantId != null &&
        order.restaurantId == account.restaurantId;
  }

  Future<CustomerOrder> _orderFromRow(SaleOrderRow row) async {
    final lineRows = await (db.select(
      db.saleLines,
    )..where((t) => t.orderId.equals(row.id))).get();
    final paymentRows = await (db.select(
      db.salePayments,
    )..where((t) => t.orderId.equals(row.id))).get();
    final author = await (db.select(
      db.staffUsers,
    )..where((t) => t.id.equals(row.createdBy))).getSingle();
    DiningTable? table;
    if (row.tableId != null) {
      final tableRow = await (db.select(
        db.floorTables,
      )..where((t) => t.id.equals(row.tableId!))).getSingleOrNull();
      if (tableRow != null) {
        table = DiningTable(
          id: tableRow.id,
          number: tableRow.number,
          capacity: tableRow.capacity,
          status: TableStatus.values.byName(tableRow.status),
        );
      }
    }
    final paid = paymentRows.fold<double>(0, (sum, p) => sum + p.amount);
    final assignment = await (db.select(
      db.deliveryAssignments,
    )..where((t) => t.orderId.equals(row.id))).getSingleOrNull();
    final courier = assignment == null
        ? null
        : await (db.select(
            db.staffUsers,
          )..where((t) => t.id.equals(assignment.courierId))).getSingleOrNull();
    return CustomerOrder(
      id: row.id,
      number: row.number,
      type: OrderType.values.byName(row.type),
      status: OrderStatus.values.byName(row.status),
      tableId: table?.id,
      tableNumber: table?.number,
      discountPercent: row.discountPercent,
      notes: row.notes,
      customerName: row.customerName,
      deliveryAddress: row.deliveryAddress,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      createdByName: author.fullName,
      paidAmount: paid,
      stockApplied: row.stockApplied,
      restaurantId: row.restaurantId,
      courierId: assignment?.courierId,
      courierName: courier?.fullName,
      lines: lineRows
          .map(
            (line) => OrderLine(
              id: line.id,
              menuItemId: line.menuItemId,
              name: line.itemName,
              unitPrice: line.unitPrice,
              quantity: line.quantity,
              notes: line.notes,
            ),
          )
          .toList(),
    );
  }

  Future<int> createOrder({
    required StaffAccount author,
    required OrderType type,
    required int? tableId,
    required List<OrderDraftLine> lines,
    required double discountPercent,
    required String notes,
    required String customerName,
    required String deliveryAddress,
  }) async {
    if (lines.isEmpty) throw ArgumentError('Ajoutez au moins un article.');
    final restaurantId = selectedRestaurantId;
    if (restaurantId == null) throw StateError('Aucun restaurant sélectionné.');
    if (currentAccount?.id != author.id ||
        (author.role != UserRole.customer &&
            author.restaurantId != restaurantId)) {
      throw StateError('Vous ne pouvez pas commander auprès de ce restaurant.');
    }
    if (type == OrderType.dineIn && tableId == null) {
      throw ArgumentError(
        'Choisissez une table pour une commande sur place.',
      );
    }
    if (type != OrderType.dineIn && tableId != null) {
      throw ArgumentError(
        'Une table ne peut être associée qu’à une commande sur place.',
      );
    }
    if (type == OrderType.delivery &&
        deliveryAddress.trim().isEmpty) {
      throw ArgumentError('L’adresse de livraison est obligatoire.');
    }
    if (author.role == UserRole.customer && discountPercent != 0) {
      throw ArgumentError('Un client ne peut pas appliquer de réduction.');
    }
    if (!discountPercent.isFinite ||
        discountPercent < 0 ||
        discountPercent > 100) {
      throw ArgumentError('La réduction doit être comprise entre 0 et 100 %.');
    }
    if (lines.any(
      (line) => line.quantity <= 0 || !line.unitPrice.isFinite,
    )) {
      throw ArgumentError('La quantité doit être supérieure à zéro.');
    }
    return db.transaction(() async {
      if (tableId != null) {
        final table = await (db.select(db.floorTables)..where(
              (t) =>
                  t.id.equals(tableId) &
                  t.status.equals(TableStatus.free.name),
            ))
            .getSingleOrNull();
        if (table == null) {
          throw StateError('La table sélectionnée n’est plus libre.');
        }
      }
      final verifiedLines = <({int itemId, String name, double price})>[];
      for (final line in lines) {
        final item =
            await (db.select(db.catalogItems)..where(
                  (t) =>
                      t.id.equals(line.menuItemId) &
                      t.restaurantId.equals(restaurantId) &
                      t.available.equals(true),
                ))
                .getSingleOrNull();
        if (item == null) {
          throw ArgumentError(
            'Un produit n’est plus disponible dans ce restaurant.',
          );
        }
        final variant = line.variantId == null
            ? null
            : await (db.select(db.menuVariants)
                  ..where(
                    (t) =>
                        t.id.equals(line.variantId!) &
                        t.menuItemId.equals(item.id),
                  ))
                .getSingleOrNull();
        if (line.variantId != null && variant == null) {
          throw ArgumentError('La taille sélectionnée n’est plus disponible.');
        }
        final extraIds = line.extraIds.toSet();
        if (extraIds.length != line.extraIds.length) {
          throw ArgumentError(
            'Un supplément ne peut pas être sélectionné deux fois.',
          );
        }
        final extras = extraIds.isEmpty
            ? <MenuExtraRow>[]
            : await (db.select(db.menuExtras)
                  ..where(
                    (t) =>
                        t.id.isIn(extraIds) & t.menuItemId.equals(item.id),
                  ))
                .get();
        if (extras.length != extraIds.length) {
          throw ArgumentError(
            'Un supplément sélectionné n’est plus disponible.',
          );
        }
        final unitPrice = (variant?.price ?? item.price) +
            extras.fold<double>(0, (sum, extra) => sum + extra.price);
        if ((line.unitPrice - unitPrice).abs() > 0.001) {
          throw ArgumentError(
            'Le prix d’un produit a changé. Rechargez le menu.',
          );
        }
        final name =
            '${item.name}'
            '${variant == null ? '' : ' (${variant.name})'}'
            '${extras.isEmpty ? '' : ' + ${extras.map((extra) => extra.name).join(', ')}'}';
        verifiedLines.add((itemId: item.id, name: name, price: unitPrice));
      }
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
      final count = await db
          .customSelect("SELECT COUNT(*) AS n FROM sale_orders")
          .getSingle();
      final sequence = ((count.data['n'] as int?) ?? 0) + 1;
      final id = await db
          .into(db.saleOrders)
          .insert(
            SaleOrdersCompanion.insert(
              restaurantId: Value(restaurantId),
              number: 'CMD-$stamp-${sequence.toString().padLeft(3, '0')}',
              type: type.name,
              tableId: Value(tableId),
              status: OrderStatus.pending.name,
              discountPercent: Value(discountPercent),
              notes: Value(notes),
              customerName: Value(customerName),
              deliveryAddress: Value(deliveryAddress),
              createdBy: author.id,
              createdAt: now,
              updatedAt: now,
            ),
          );
      for (var index = 0; index < lines.length; index++) {
        final line = lines[index];
        final verified = verifiedLines[index];
        await db
            .into(db.saleLines)
            .insert(
              SaleLinesCompanion.insert(
                orderId: id,
                menuItemId: verified.itemId,
                itemName: verified.name,
                unitPrice: verified.price,
                quantity: line.quantity,
                notes: Value(line.notes),
              ),
            );
      }
      if (tableId != null) {
        await (db.update(
          db.floorTables,
        )..where((t) => t.id.equals(tableId))).write(
          FloorTablesCompanion(status: Value(TableStatus.occupied.name)),
        );
      }
      return id;
    });
  }

  Future<void> transitionOrder(int orderId, OrderStatus status) async {
    final order = await (db.select(
      db.saleOrders,
    )..where((t) => t.id.equals(orderId))).getSingleOrNull();
    if (order == null || !await _canAccessOrder(order)) {
      throw StateError('Commande introuvable ou accès refusé.');
    }
    final from = OrderStatus.values.byName(order.status);
    final account = currentAccount!;
    if (!OrderWorkflow.roleAllows(account.role, from, status)) {
      throw StateError('Transition de commande non autorisée.');
    }
    if (status == OrderStatus.inDelivery) {
      final assignment = await (db.select(
        db.deliveryAssignments,
      )..where((t) => t.orderId.equals(orderId))).getSingleOrNull();
      if (assignment == null) {
        throw StateError('Assignez un livreur avant le départ en livraison.');
      }
    }
    await db.transaction(() async {
      await (db.update(
        db.saleOrders,
      )..where((t) => t.id.equals(orderId))).write(
        SaleOrdersCompanion(
          status: Value(status.name),
          updatedAt: Value(DateTime.now()),
        ),
      );
      if (account.role == UserRole.courier && status == OrderStatus.delivered) {
        await (db.update(db.deliveryAssignments)..where(
              (t) => t.orderId.equals(orderId) & t.courierId.equals(account.id),
            ))
            .write(
              DeliveryAssignmentsCompanion(completedAt: Value(DateTime.now())),
            );
        await (db.update(db.staffUsers)..where((t) => t.id.equals(account.id)))
            .write(const StaffUsersCompanion(available: Value(true)));
      }
      if (status == OrderStatus.cancelled) {
        if (order.tableId != null) {
          await (db.update(
            db.floorTables,
          )..where((t) => t.id.equals(order.tableId!))).write(
            FloorTablesCompanion(status: Value(TableStatus.free.name)),
          );
        }
        if (from == OrderStatus.inDelivery) {
          final assignment = await (db.select(
            db.deliveryAssignments,
          )..where((t) => t.orderId.equals(orderId))).getSingleOrNull();
          if (assignment != null) {
            await (db.update(db.staffUsers)
                  ..where((t) => t.id.equals(assignment.courierId)))
                .write(const StaffUsersCompanion(available: Value(true)));
            await (db.delete(
              db.deliveryAssignments,
            )..where((t) => t.id.equals(assignment.id))).go();
          }
        }
      }
    });
  }

  Future<List<StaffAccount>> availableCouriers() async {
    final restaurantId = _managerRestaurantId();
    final rows =
        await (db.select(db.staffUsers)
              ..where(
                (t) =>
                    t.restaurantId.equals(restaurantId) &
                    t.role.equals(UserRole.courier.name) &
                    t.active.equals(true) &
                    t.available.equals(true),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.fullName)]))
            .get();
    return rows
        .map(
          (row) => StaffAccount(
            id: row.id,
            fullName: row.fullName,
            username: row.username,
            role: UserRole.courier,
            active: row.active,
            createdAt: row.createdAt,
            restaurantId: row.restaurantId,
            available: row.available,
          ),
        )
        .toList();
  }

  Future<void> assignCourier(int orderId, int courierId) async {
    final restaurantId = _managerRestaurantId();
    final order =
        await (db.select(db.saleOrders)..where(
              (t) => t.id.equals(orderId) & t.restaurantId.equals(restaurantId),
            ))
            .getSingleOrNull();
    if (order == null ||
        order.type != OrderType.delivery.name ||
        !{
          OrderStatus.ready.name,
          OrderStatus.inDelivery.name,
        }.contains(order.status)) {
      throw StateError('Seule une livraison prête peut être assignée.');
    }
    final courier =
        await (db.select(db.staffUsers)..where(
              (t) =>
                  t.id.equals(courierId) &
                  t.restaurantId.equals(restaurantId) &
                  t.role.equals(UserRole.courier.name) &
                  t.active.equals(true),
            ))
            .getSingleOrNull();
    if (courier == null) throw ArgumentError('Livreur invalide.');
    final previous = await (db.select(
      db.deliveryAssignments,
    )..where((t) => t.orderId.equals(orderId))).getSingleOrNull();
    if (previous?.courierId == courierId) return;
    if (!courier.available) {
      throw StateError('Ce livreur n’est pas disponible.');
    }
    await db.transaction(() async {
      if (previous != null) {
        await (db.update(db.staffUsers)
              ..where((t) => t.id.equals(previous.courierId)))
            .write(const StaffUsersCompanion(available: Value(true)));
        await (db.delete(
          db.deliveryAssignments,
        )..where((t) => t.id.equals(previous.id))).go();
      }
      await db
          .into(db.deliveryAssignments)
          .insert(
            DeliveryAssignmentsCompanion.insert(
              orderId: orderId,
              courierId: courierId,
              assignedAt: DateTime.now(),
            ),
          );
      await (db.update(db.staffUsers)..where((t) => t.id.equals(courierId)))
          .write(const StaffUsersCompanion(available: Value(false)));
      await (db.update(
        db.saleOrders,
      )..where((t) => t.id.equals(orderId))).write(
        SaleOrdersCompanion(
          status: Value(OrderStatus.inDelivery.name),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<void> setTableStatus(int tableId, TableStatus status) async {
    await (db.update(db.floorTables)..where((t) => t.id.equals(tableId))).write(
      FloorTablesCompanion(status: Value(status.name)),
    );
  }

  Future<List<IngredientStock>> stock() async {
    final rows = await (db.select(
      db.stockItems,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
    return rows
        .map(
          (row) => IngredientStock(
            id: row.id,
            name: row.name,
            unit: row.unit,
            quantity: row.quantity,
            alertThreshold: row.alertThreshold,
          ),
        )
        .toList();
  }

  Future<void> stockMove({
    required int ingredientId,
    required StockDirection direction,
    required double quantity,
    required String reason,
    required StaffAccount user,
  }) async {
    await db.transaction(() async {
      await db
          .into(db.stockMoves)
          .insert(
            StockMovesCompanion.insert(
              ingredientId: ingredientId,
              direction: direction.name,
              quantity: quantity,
              reason: reason,
              createdAt: DateTime.now(),
              userId: Value(user.id),
            ),
          );
      final item = await (db.select(
        db.stockItems,
      )..where((t) => t.id.equals(ingredientId))).getSingle();
      final next = direction == StockDirection.inbound
          ? item.quantity + quantity
          : item.quantity - quantity;
      await (db.update(db.stockItems)..where((t) => t.id.equals(ingredientId)))
          .write(StockItemsCompanion(quantity: Value(next)));
    });
  }

  Future<List<PaymentRecord>> payments() async {
    final account = currentAccount;
    if (account == null ||
        account.restaurantId == null ||
        account.role == UserRole.customer ||
        account.role == UserRole.courier) {
      return [];
    }
    final query = db.select(db.salePayments).join([
      innerJoin(
        db.saleOrders,
        db.saleOrders.id.equalsExp(db.salePayments.orderId),
      ),
      innerJoin(
        db.staffUsers,
        db.staffUsers.id.equalsExp(db.salePayments.cashierId),
      ),
    ])..where(db.saleOrders.restaurantId.equals(account.restaurantId!));
    final rows = await query.get();
    return rows.map((row) {
      final payment = row.readTable(db.salePayments);
      final order = row.readTable(db.saleOrders);
      final cashier = row.readTable(db.staffUsers);
      return PaymentRecord(
        id: payment.id,
        orderId: payment.orderId,
        orderNumber: order.number,
        method: PaymentMethod.values.byName(payment.method),
        amount: payment.amount,
        createdAt: payment.createdAt,
        cashierName: cashier.fullName,
        reference: payment.reference,
      );
    }).toList();
  }

  Future<void> takePayment({
    required CustomerOrder order,
    required PaymentMethod method,
    required double amount,
    required StaffAccount cashier,
  }) async {
    final account = currentAccount;
    if (account == null ||
        account.id != cashier.id ||
        !canUse(account.role, AppFeature.paymentsWrite)) {
      throw StateError('Vous n’êtes pas autorisé à encaisser cette commande.');
    }
    await db.transaction(() async {
      final currentOrder = await orderById(order.id);
      if (currentOrder == null) {
        throw StateError('Commande introuvable ou accès refusé.');
      }
      if (!OrderWorkflow.canTakePayment(currentOrder.status)) {
        throw StateError('Cette commande ne peut pas être encaissée.');
      }
      if (!amount.isFinite ||
          amount <= 0 ||
          amount > currentOrder.totals.remaining + 0.001) {
        throw ArgumentError(
          'Le montant doit être supérieur à zéro et ne pas dépasser le reste dû.',
        );
      }
      final now = DateTime.now();
      await db
          .into(db.salePayments)
          .insert(
            SalePaymentsCompanion.insert(
              orderId: order.id,
              method: method.name,
              amount: amount,
              cashierId: cashier.id,
              createdAt: now,
              reference: 'REC-${now.millisecondsSinceEpoch}',
            ),
          );
      final refreshed = await orderById(order.id);
      if (refreshed != null && refreshed.totals.remaining <= 0.001) {
        await (db.update(
          db.saleOrders,
        )..where((t) => t.id.equals(order.id))).write(
          SaleOrdersCompanion(
            status: Value(OrderStatus.paid.name),
            updatedAt: Value(DateTime.now()),
          ),
        );
        if (refreshed.tableId != null) {
          await setTableStatus(refreshed.tableId!, TableStatus.free);
        }
      }
    });
  }

  Future<List<StaffAccount>> users() async {
    final restaurantId = _managerRestaurantId();
    final rows =
        await (db.select(db.staffUsers)
              ..where((t) => t.restaurantId.equals(restaurantId))
              ..orderBy([(t) => OrderingTerm.asc(t.fullName)]))
            .get();
    return rows
        .map(
          (row) => StaffAccount(
            id: row.id,
            fullName: row.fullName,
            username: row.username,
            role: UserRole.values.byName(row.role),
            active: row.active,
            createdAt: row.createdAt,
            restaurantId: row.restaurantId,
            available: row.available,
          ),
        )
        .toList();
  }
}
