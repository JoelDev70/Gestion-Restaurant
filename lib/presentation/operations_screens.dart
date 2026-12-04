import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../core/format/money_format.dart';
import '../data/restaurant_repository.dart';
import '../domain/enums.dart';
import '../domain/models.dart';
import '../domain/order_rules.dart';
import '../domain/permissions.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({
    super.key,
    required this.repository,
    required this.account,
  });
  final RestaurantRepository repository;
  final StaffAccount account;
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        widget.repository.orders(),
        widget.repository.payments(),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snapshot.data![0] as List<CustomerOrder>;
        final payable = orders
            .where((order) => OrderWorkflow.canTakePayment(order.status))
            .toList();
        final canPay = canUse(widget.account.role, AppFeature.paymentsWrite);
        final payments = snapshot.data![1] as List<PaymentRecord>;
        return ListView(
          children: [
            Text('À encaisser', style: Theme.of(context).textTheme.titleLarge),
            for (final order in payable)
              Card(
                child: ListTile(
                  title: Text(order.number),
                  subtitle: Text(
                    'Restant : ${formatMoney(order.totals.remaining)}',
                  ),
                  trailing: canPay
                      ? FilledButton(
                          onPressed: () => _pay(order),
                          child: const Text('Encaisser'),
                        )
                      : null,
                ),
              ),
            const SizedBox(height: 16),
            Text('Historique', style: Theme.of(context).textTheme.titleLarge),
            for (final payment in payments)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text(
                    '${payment.orderNumber} • ${formatMoney(payment.amount)}',
                  ),
                  subtitle: Text(
                    '${payment.method.label} • ${payment.cashierName} • ${formatDateTime(payment.createdAt)}',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _pay(CustomerOrder order) async {
    final controller = TextEditingController(
      text: order.totals.remaining.toStringAsFixed(2),
    );
    PaymentMethod method = PaymentMethod.cash;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Paiement ${order.number}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<PaymentMethod>(
                initialValue: method,
                items: PaymentMethod.values
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() => method = value!),
              ),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Montant'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.repository.takePayment(
                    order: order,
                    method: method,
                    amount: double.parse(controller.text),
                    cashier: widget.account,
                  );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  setState(() {});
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(SnackBar(content: Text(error.toString())));
                }
              },
              child: const Text('Valider'),
            ),
          ],
        ),
      ),
    );
  }
}

class StockScreen extends StatefulWidget {
  const StockScreen({
    super.key,
    required this.repository,
    required this.account,
  });
  final RestaurantRepository repository;
  final StaffAccount account;
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<IngredientStock>>(
      future: widget.repository.stock(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final stock = snapshot.data!;
        return ListView(
          children: [
            for (final item in stock)
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.inventory_2,
                    color: item.isLow ? Colors.red : Colors.green,
                  ),
                  title: Text(item.name),
                  subtitle: Text(
                    'Stock : ${item.quantity} ${item.unit} • seuil ${item.alertThreshold} ${item.unit}',
                  ),
                  trailing: item.isLow
                      ? const Chip(
                          label: Text('Alerte'),
                          backgroundColor: Color(0xFFFFE0E0),
                        )
                      : null,
                  onTap: () => _movement(item),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _movement(IngredientStock item) async {
    final quantity = TextEditingController();
    final reason = TextEditingController();
    StockDirection direction = StockDirection.inbound;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<StockDirection>(
                segments: const [
                  ButtonSegment(
                    value: StockDirection.inbound,
                    label: Text('Entrée'),
                  ),
                  ButtonSegment(
                    value: StockDirection.outbound,
                    label: Text('Sortie'),
                  ),
                ],
                selected: {direction},
                onSelectionChanged: (value) =>
                    setDialogState(() => direction = value.first),
              ),
              TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantité'),
              ),
              TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Motif'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(quantity.text);
                if (amount == null || amount <= 0) return;
                await widget.repository.stockMove(
                  ingredientId: item.id,
                  direction: direction,
                  quantity: amount,
                  reason: reason.text,
                  user: widget.account,
                );
                if (context.mounted) Navigator.pop(context);
                setState(() {});
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.repository});
  final RestaurantRepository repository;
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CustomerOrder>>(
      future: widget.repository.orders(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final paid = snapshot.data!
            .where((order) => order.status == OrderStatus.paid)
            .toList();
        final revenue = paid.fold<double>(
          0,
          (sum, order) => sum + order.totals.total,
        );
        final spots = paid.reversed
            .take(7)
            .toList()
            .asMap()
            .entries
            .map(
              (entry) => FlSpot(entry.key.toDouble(), entry.value.totals.total),
            )
            .toList();
        return ListView(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final metricWidth = constraints.maxWidth < 520
                        ? (constraints.maxWidth - 12) / 2
                        : 180.0;
                    return Wrap(
                      alignment: WrapAlignment.spaceAround,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: metricWidth,
                          child: _metric(
                            'Chiffre d’affaires',
                            formatMoney(revenue),
                          ),
                        ),
                        SizedBox(
                          width: metricWidth,
                          child: _metric('Commandes payées', '${paid.length}'),
                        ),
                        SizedBox(
                          width: metricWidth,
                          child: _metric(
                            'Ticket moyen',
                            formatMoney(
                              paid.isEmpty ? 0 : revenue / paid.length,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: SizedBox(
                height: 280,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: spots.isEmpty
                      ? const Center(child: Text('Aucune vente payée'))
                      : LineChart(
                          LineChartData(
                            lineBarsData: [
                              LineChartBarData(
                                spots: spots,
                                isCurved: true,
                                color: Theme.of(context).colorScheme.primary,
                                barWidth: 3,
                                dotData: const FlDotData(show: true),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _metric(String label, String value) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      Text(label),
    ],
  );
}

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key, required this.repository});
  final RestaurantRepository repository;
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<StaffAccount>>(
      future: repository.users(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          children: snapshot.data!
              .map(
                (user) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(user.fullName.characters.first),
                    ),
                    title: Text(user.fullName),
                    subtitle: Text('${user.username} • ${user.role.label}'),
                    trailing: Chip(
                      label: Text(user.active ? 'Actif' : 'Inactif'),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.repository});
  final RestaurantRepository repository;
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<VenueProfile>(
      future: repository.venue(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final venue = snapshot.data!;
        return ListView(
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.store),
                title: Text(venue.restaurantName),
                subtitle: Text(
                  '${venue.address}, ${venue.city}\n${venue.phone}',
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.euro),
                title: Text('Devise : ${venue.currency}'),
                subtitle: Text('TVA : ${venue.taxRate.toStringAsFixed(0)} %'),
              ),
            ),
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Mode démonstration'),
                subtitle: Text(
                  'Les données sont enregistrées localement sur cet appareil.',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
