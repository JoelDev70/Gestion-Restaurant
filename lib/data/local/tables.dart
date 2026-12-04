import 'package:drift/drift.dart';

@DataClassName('RestaurantRow')
class Restaurants extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get address => text()();
  TextColumn get city => text().withDefault(const Constant(''))();
  TextColumn get phone => text()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('StaffUserRow')
class StaffUsers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fullName => text()();
  TextColumn get username => text().unique()();
  TextColumn get passwordHash => text()();
  TextColumn get role => text()();
  IntColumn get restaurantId =>
      integer().nullable().references(Restaurants, #id)();
  BoolColumn get available => boolean().withDefault(const Constant(true))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('DishCategoryRow')
class DishCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get restaurantId =>
      integer().nullable().references(Restaurants, #id)();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer()();
}

@DataClassName('CatalogItemRow')
class CatalogItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get restaurantId =>
      integer().nullable().references(Restaurants, #id)();
  IntColumn get categoryId => integer().references(DishCategories, #id)();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  RealColumn get price => real()();
  BoolColumn get available => boolean().withDefault(const Constant(true))();
  TextColumn get imageKey => text().withDefault(const Constant(''))();
  TextColumn get kind => text()();
}

@DataClassName('MenuVariantRow')
class MenuVariants extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuItemId => integer().references(CatalogItems, #id)();
  TextColumn get name => text()();
  RealColumn get price => real()();
}

@DataClassName('MenuExtraRow')
class MenuExtras extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuItemId => integer().references(CatalogItems, #id)();
  TextColumn get name => text()();
  RealColumn get price => real()();
}

@DataClassName('FloorTableRow')
class FloorTables extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get number => integer().unique()();
  IntColumn get capacity => integer()();
  TextColumn get status => text()();
}

@DataClassName('SaleOrderRow')
class SaleOrders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get restaurantId =>
      integer().nullable().references(Restaurants, #id)();
  TextColumn get number => text().unique()();
  TextColumn get type => text()();
  IntColumn get tableId => integer().nullable().references(FloorTables, #id)();
  TextColumn get status => text()();
  RealColumn get discountPercent => real().withDefault(const Constant(0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get customerName => text().withDefault(const Constant(''))();
  TextColumn get deliveryAddress => text().withDefault(const Constant(''))();
  IntColumn get createdBy => integer().references(StaffUsers, #id)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get stockApplied => boolean().withDefault(const Constant(false))();
}

@DataClassName('SaleLineRow')
class SaleLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(SaleOrders, #id)();
  IntColumn get menuItemId => integer()();
  TextColumn get itemName => text()();
  RealColumn get unitPrice => real()();
  IntColumn get quantity => integer()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

@DataClassName('SalePaymentRow')
class SalePayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(SaleOrders, #id)();
  TextColumn get method => text()();
  RealColumn get amount => real()();
  IntColumn get cashierId => integer().references(StaffUsers, #id)();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get reference => text()();
}

@DataClassName('StockItemRow')
class StockItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get unit => text()();
  RealColumn get quantity => real()();
  RealColumn get alertThreshold => real()();
}

@DataClassName('StockMoveRow')
class StockMoves extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get ingredientId => integer().references(StockItems, #id)();
  TextColumn get direction => text()();
  RealColumn get quantity => real()();
  TextColumn get reason => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get userId => integer().nullable().references(StaffUsers, #id)();
}

@DataClassName('RecipeLineRow')
class RecipeLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuItemId => integer().references(CatalogItems, #id)();
  IntColumn get ingredientId => integer().references(StockItems, #id)();
  RealColumn get quantity => real()();
}

@DataClassName('DeliveryAssignmentRow')
class DeliveryAssignments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(SaleOrders, #id)();
  IntColumn get courierId => integer().references(StaffUsers, #id)();
  DateTimeColumn get assignedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
}

@DataClassName('VenueSettingRow')
class VenueSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get restaurantName => text()();
  TextColumn get address => text()();
  TextColumn get city => text()();
  TextColumn get phone => text()();
  TextColumn get currency => text()();
  RealColumn get taxRate => real()();
  TextColumn get footerNote => text()();
  BoolColumn get demoData => boolean().withDefault(const Constant(true))();
}
