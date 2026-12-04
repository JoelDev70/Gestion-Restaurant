import 'package:flutter/material.dart';

import '../core/format/money_format.dart';
import '../data/restaurant_repository.dart';
import '../domain/enums.dart';
import '../domain/models.dart';
import '../domain/order_rules.dart';
import '../domain/permissions.dart';
import 'create_order_dialog.dart';
import 'feature_screens.dart';

export 'feature_screens.dart';
export 'operations_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.repository});
  final RestaurantRepository repository;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Future<_DashboardData> _load() async {
    final all = await widget.repository.orders();
    final tables = await widget.repository.tables();
    final now = DateTime.now();
    final today = all
        .where(
          (order) =>
              order.createdAt.year == now.year &&
              order.createdAt.month == now.month &&
              order.createdAt.day == now.day,
        )
        .toList();
    final counts = <String, int>{};
    for (final order in today) {
      for (final line in order.lines) {
        counts[line.name] = (counts[line.name] ?? 0) + line.quantity;
      }
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return _DashboardData(today, tables, top.take(5).toList());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DashboardData>(
      future: _load(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final waiting = data.orders
            .where(
              (order) =>
                  order.status == OrderStatus.pending ||
                  order.status == OrderStatus.confirmed,
            )
            .length;
        final preparing = data.orders
            .where((order) => order.status == OrderStatus.preparing)
            .length;
        final completed = data.orders
            .where(
              (order) =>
                  order.status == OrderStatus.ready ||
                  order.status == OrderStatus.served,
            )
            .length;
        final revenue = data.orders
            .where((order) => order.status == OrderStatus.paid)
            .fold<double>(0, (sum, order) => sum + order.totals.total);
        final occupied = data.tables
            .where((table) => table.status == TableStatus.occupied)
            .length;
        final cards = [
          ('Commandes du jour', '${data.orders.length}', Icons.receipt_long),
          ('En attente', '$waiting', Icons.schedule),
          ('En préparation', '$preparing', Icons.soup_kitchen),
          ('Terminées', '$completed', Icons.task_alt),
          ('CA payé', formatMoney(revenue), Icons.payments),
          ('Tables occupées', '$occupied', Icons.table_restaurant),
        ];
        return ListView(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: cards
                  .map(
                    (card) => SizedBox(
                      width: 210,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                card.$3,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      card.$1,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    Text(
                                      card.$2,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plats les plus demandés',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    if (data.top.isEmpty)
                      const Text('Aucune vente enregistrée aujourd’hui.')
                    else
                      for (final dish in data.top)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(child: Text(dish.key)),
                              Text(
                                '${dish.value}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DashboardData {
  const _DashboardData(this.orders, this.tables, this.top);
  final List<CustomerOrder> orders;
  final List<DiningTable> tables;
  final List<MapEntry<String, int>> top;
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    required this.repository,
    required this.account,
  });
  final RestaurantRepository repository;
  final StaffAccount account;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<CustomerOrder>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.orders();
  }

  void _reload() => setState(() {
    _future = widget.repository.orders();
  });

  Future<void> _assignCourier(CustomerOrder order) async {
    final courier = await showDialog<StaffAccount>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assigner un livreur'),
        content: SizedBox(
          width: 360,
          child: FutureBuilder<List<StaffAccount>>(
            future: widget.repository.availableCouriers(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text(snapshot.error.toString());
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.isEmpty) {
                return const Text(
                  'Aucun livreur disponible pour ce restaurant.',
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: snapshot.data!
                    .map(
                      (courier) => ListTile(
                        leading: const Icon(Icons.delivery_dining),
                        title: Text(courier.fullName),
                        subtitle: Text(courier.username),
                        onTap: () => Navigator.pop(context, courier),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
    if (courier == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.assignCourier(order.id, courier.id);
      _reload();
    } catch (error) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Text('Commandes', style: Theme.of(context).textTheme.headlineSmall),
            if (canUse(widget.account.role, AppFeature.createOrder))
              FilledButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => CreateOrderDialog(
                    repository: widget.repository,
                    account: widget.account,
                    onCreated: _reload,
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Nouvelle commande'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: FutureBuilder<List<CustomerOrder>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Impossible de charger les commandes : '
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Réessayer'),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final orders = snapshot.data!;
              if (orders.isEmpty) {
                return const Center(child: Text('Aucune commande.'));
              }
              return ListView.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(order.tableNumber?.toString() ?? 'E'),
                      ),
                      title: Text(
                        order.number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: compact
                            ? Theme.of(context).textTheme.bodySmall
                            : null,
                      ),
                      subtitle: Text(
                        '${order.type.label} • ${order.status.label} • ${formatMoney(order.totals.total)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if ((widget.account.role == UserRole.restaurant ||
                                  widget.account.role == UserRole.admin) &&
                              order.type == OrderType.delivery &&
                              (order.status == OrderStatus.ready ||
                                  order.status == OrderStatus.inDelivery))
                            IconButton(
                              tooltip: order.courierName == null
                                  ? 'Assigner un livreur'
                                  : 'Réassigner à un livreur',
                              onPressed: () => _assignCourier(order),
                              icon: const Icon(Icons.delivery_dining),
                            ),
                          PopupMenuButton<OrderStatus>(
                            enabled:
                                order.status != OrderStatus.cancelled &&
                                order.status != OrderStatus.paid,
                            onSelected: (status) async {
                              if (!OrderWorkflow.roleAllows(
                                widget.account.role,
                                order.status,
                                status,
                              )) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Transition non autorisée pour ce rôle.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                await widget.repository.transitionOrder(
                                  order.id,
                                  status,
                                );
                                _reload();
                              } catch (error) {
                                if (messenger.mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(error.toString())),
                                  );
                                }
                              }
                            },
                            itemBuilder: (_) => OrderStatus.values
                                .where(
                                  (status) =>
                                      OrderWorkflow.canTransition(
                                        order.status,
                                        status,
                                      ) &&
                                      !(status == OrderStatus.inDelivery &&
                                          (widget.account.role ==
                                                  UserRole.restaurant ||
                                              widget.account.role ==
                                                  UserRole.admin)),
                                )
                                .map(
                                  (status) => PopupMenuItem(
                                    value: status,
                                    child: Text(status.label),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => OrderDetailsDialog(order: order),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
