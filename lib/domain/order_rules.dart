import 'enums.dart';
import 'models.dart';

/// Arrondi monétaire à deux décimales.
double roundMoney(double value) => (value * 100).roundToDouble() / 100;

class OrderTotals {
  const OrderTotals({
    required this.subtotal,
    required this.discountAmount,
    required this.total,
    required this.paid,
    required this.remaining,
  });

  final double subtotal;
  final double discountAmount;
  final double total;
  final double paid;
  final double remaining;

  static OrderTotals compute({
    required List<OrderLine> lines,
    required double discountPercent,
    required double paid,
  }) {
    final subtotal = roundMoney(
      lines.fold<double>(0, (sum, line) => sum + line.unitPrice * line.quantity),
    );
    final percent = discountPercent.clamp(0, 100).toDouble();
    final discountAmount = roundMoney(subtotal * percent / 100);
    final total = roundMoney(subtotal - discountAmount);
    final settled = roundMoney(paid);
    final remaining = roundMoney((total - settled).clamp(0, double.infinity));
    return OrderTotals(
      subtotal: subtotal,
      discountAmount: discountAmount,
      total: total,
      paid: settled,
      remaining: remaining,
    );
  }
}

/// Part de TVA incluse dans un montant TTC.
double includedTax(double totalTtc, double taxRatePercent) {
  if (taxRatePercent <= 0) return 0;
  return roundMoney(totalTtc * taxRatePercent / (100 + taxRatePercent));
}

class OrderWorkflow {
  static const Map<OrderStatus, Set<OrderStatus>> transitions = {
    OrderStatus.pending: {OrderStatus.confirmed, OrderStatus.cancelled},
    OrderStatus.confirmed: {OrderStatus.preparing, OrderStatus.cancelled},
    OrderStatus.preparing: {OrderStatus.ready, OrderStatus.cancelled},
    OrderStatus.ready: {
      OrderStatus.served,
      OrderStatus.inDelivery,
      OrderStatus.cancelled,
    },
    OrderStatus.inDelivery: {OrderStatus.delivered, OrderStatus.cancelled},
    OrderStatus.delivered: {OrderStatus.paid},
    OrderStatus.served: {OrderStatus.paid},
    OrderStatus.cancelled: {},
    OrderStatus.paid: {},
  };

  static bool canTransition(OrderStatus from, OrderStatus to) =>
      transitions[from]?.contains(to) ?? false;

  /// Le passage à « Payée » est réservé à l'enregistrement d'un paiement soldé.
  static bool roleAllows(UserRole role, OrderStatus from, OrderStatus to) {
    if (!canTransition(from, to)) return false;
    if (to == OrderStatus.paid) return false;
    if (role == UserRole.admin) return true;
    if (role == UserRole.restaurant) return to != OrderStatus.paid;
    if (role == UserRole.courier) {
      return from == OrderStatus.inDelivery && to == OrderStatus.delivered;
    }
    if (from == OrderStatus.confirmed && to == OrderStatus.preparing) {
      return role == UserRole.cook;
    }
    if (from == OrderStatus.preparing && to == OrderStatus.ready) {
      return role == UserRole.cook;
    }
    if (from == OrderStatus.ready && to == OrderStatus.served) {
      return role == UserRole.server;
    }
    if (to == OrderStatus.cancelled || to == OrderStatus.confirmed) {
      return role == UserRole.server;
    }
    return false;
  }

  static bool canEditLines(OrderStatus status) => status == OrderStatus.pending;

  static bool canTakePayment(OrderStatus status) =>
      status == OrderStatus.ready ||
      status == OrderStatus.served ||
      status == OrderStatus.delivered;
}

class StockAlert {
  static bool isLow(double quantity, double threshold) => quantity <= threshold;
}
