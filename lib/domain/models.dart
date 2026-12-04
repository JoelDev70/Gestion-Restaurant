import 'enums.dart';
import 'order_rules.dart';

class StaffAccount {
  const StaffAccount({
    required this.id,
    required this.fullName,
    required this.username,
    required this.role,
    required this.active,
    required this.createdAt,
    this.restaurantId,
    this.available = true,
  });

  final int id;
  final String fullName;
  final String username;
  final UserRole role;
  final bool active;
  final DateTime createdAt;
  final int? restaurantId;
  final bool available;
}

class RestaurantProfile {
  const RestaurantProfile({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.phone,
  });

  final int id;
  final String name;
  final String address;
  final String city;
  final String phone;
}

class MenuCategory {
  const MenuCategory({
    required this.id,
    required this.name,
    required this.sortOrder,
  });

  final int id;
  final String name;
  final int sortOrder;
}

class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.name,
    required this.description,
    required this.price,
    required this.available,
    required this.imageKey,
    required this.kind,
    this.restaurantId,
    this.variants = const [],
    this.extras = const [],
  });

  final int id;
  final int categoryId;
  final String categoryName;
  final String name;
  final String description;
  final double price;
  final bool available;
  final String imageKey;
  final MenuKind kind;
  final int? restaurantId;
  final List<MenuVariant> variants;
  final List<MenuExtra> extras;
}

class MenuVariant {
  const MenuVariant({
    required this.id,
    required this.name,
    required this.price,
  });

  final int id;
  final String name;
  final double price;
}

class MenuExtra {
  const MenuExtra({required this.id, required this.name, required this.price});

  final int id;
  final String name;
  final double price;
}

class DiningTable {
  const DiningTable({
    required this.id,
    required this.number,
    required this.capacity,
    required this.status,
    this.openOrderId,
    this.openOrderNumber,
  });

  final int id;
  final int number;
  final int capacity;
  final TableStatus status;
  final int? openOrderId;
  final String? openOrderNumber;
}

class OrderLine {
  const OrderLine({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.notes,
  });

  final int id;
  final int menuItemId;
  final String name;
  final double unitPrice;
  final int quantity;
  final String notes;

  double get lineTotal => unitPrice * quantity;

  OrderLine copyWith({int? quantity, String? notes}) => OrderLine(
    id: id,
    menuItemId: menuItemId,
    name: name,
    unitPrice: unitPrice,
    quantity: quantity ?? this.quantity,
    notes: notes ?? this.notes,
  );
}

class OrderDraftLine {
  const OrderDraftLine({
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    this.notes = '',
    this.variantId,
    this.extraIds = const [],
  });

  final int menuItemId;
  final String name;
  final double unitPrice;
  final int quantity;
  final String notes;
  final int? variantId;
  final List<int> extraIds;

  OrderLine toLine() => OrderLine(
    id: 0,
    menuItemId: menuItemId,
    name: name,
    unitPrice: unitPrice,
    quantity: quantity,
    notes: notes,
  );
}

class CustomerOrder {
  const CustomerOrder({
    required this.id,
    required this.number,
    required this.type,
    required this.status,
    required this.discountPercent,
    required this.notes,
    required this.customerName,
    required this.deliveryAddress,
    required this.createdAt,
    required this.updatedAt,
    required this.createdByName,
    required this.lines,
    required this.paidAmount,
    this.tableId,
    this.tableNumber,
    this.stockApplied = false,
    this.restaurantId,
    this.courierId,
    this.courierName,
  });

  final int id;
  final String number;
  final OrderType type;
  final OrderStatus status;
  final int? tableId;
  final int? tableNumber;
  final double discountPercent;
  final String notes;
  final String customerName;
  final String deliveryAddress;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdByName;
  final List<OrderLine> lines;
  final double paidAmount;
  final bool stockApplied;
  final int? restaurantId;
  final int? courierId;
  final String? courierName;

  OrderTotals get totals => OrderTotals.compute(
    lines: lines,
    discountPercent: discountPercent,
    paid: paidAmount,
  );
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.method,
    required this.amount,
    required this.createdAt,
    required this.cashierName,
    required this.reference,
  });

  final int id;
  final int orderId;
  final String orderNumber;
  final PaymentMethod method;
  final double amount;
  final DateTime createdAt;
  final String cashierName;
  final String reference;
}

class IngredientStock {
  const IngredientStock({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.alertThreshold,
  });

  final int id;
  final String name;
  final String unit;
  final double quantity;
  final double alertThreshold;

  bool get isLow => quantity <= alertThreshold;
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.direction,
    required this.quantity,
    required this.reason,
    required this.createdAt,
    required this.userName,
  });

  final int id;
  final int ingredientId;
  final String ingredientName;
  final StockDirection direction;
  final double quantity;
  final String reason;
  final DateTime createdAt;
  final String userName;
}

class RecipeComponent {
  const RecipeComponent({
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.quantity,
  });

  final int ingredientId;
  final String ingredientName;
  final String unit;
  final double quantity;
}

class VenueProfile {
  const VenueProfile({
    required this.restaurantName,
    required this.address,
    required this.city,
    required this.phone,
    required this.currency,
    required this.taxRate,
    required this.footerNote,
    required this.demoData,
  });

  final String restaurantName;
  final String address;
  final String city;
  final String phone;
  final String currency;
  final double taxRate;
  final String footerNote;
  final bool demoData;
}

class DailySalesPoint {
  const DailySalesPoint({
    required this.day,
    required this.revenue,
    required this.orderCount,
  });

  final DateTime day;
  final double revenue;
  final int orderCount;
}

class DishRanking {
  const DishRanking({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final int quantity;
  final double revenue;
}

class ActivityEvent {
  const ActivityEvent({
    required this.title,
    required this.subtitle,
    required this.at,
  });

  final String title;
  final String subtitle;
  final DateTime at;
}

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.ordersToday,
    required this.waiting,
    required this.preparing,
    required this.completed,
    required this.cancelledToday,
    required this.revenueToday,
    required this.occupiedTables,
    required this.freeTables,
    required this.reservedTables,
    required this.topDishes,
    required this.weekSales,
    required this.recent,
  });

  final int ordersToday;
  final int waiting;
  final int preparing;
  final int completed;
  final int cancelledToday;
  final double revenueToday;
  final int occupiedTables;
  final int freeTables;
  final int reservedTables;
  final List<DishRanking> topDishes;
  final List<DailySalesPoint> weekSales;
  final List<ActivityEvent> recent;
}

class ReportSnapshot {
  const ReportSnapshot({
    required this.from,
    required this.to,
    required this.revenue,
    required this.orderCount,
    required this.cancelledCount,
    required this.averageTicket,
    required this.daily,
    required this.topDishes,
    required this.paymentMix,
    required this.history,
  });

  final DateTime from;
  final DateTime to;
  final double revenue;
  final int orderCount;
  final int cancelledCount;
  final double averageTicket;
  final List<DailySalesPoint> daily;
  final List<DishRanking> topDishes;
  final Map<PaymentMethod, double> paymentMix;
  final List<CustomerOrder> history;
}

class ReceiptView {
  const ReceiptView({
    required this.venue,
    required this.order,
    required this.payments,
  });

  final VenueProfile venue;
  final CustomerOrder order;
  final List<PaymentRecord> payments;
}
