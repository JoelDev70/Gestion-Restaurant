import 'package:flutter/material.dart';

import '../core/format/money_format.dart';
import '../data/restaurant_repository.dart';
import '../domain/enums.dart';
import '../domain/models.dart';
import '../domain/order_rules.dart';

class CreateOrderDialog extends StatefulWidget {
  const CreateOrderDialog({
    super.key,
    required this.repository,
    required this.account,
    required this.onCreated,
  });
  final RestaurantRepository repository;
  final StaffAccount account;
  final VoidCallback onCreated;

  @override
  State<CreateOrderDialog> createState() => _CreateOrderDialogState();
}

class _CreateOrderDialogState extends State<CreateOrderDialog> {
  late OrderType type;
  int? tableId;
  late final TextEditingController customer;
  final address = TextEditingController();
  final notes = TextEditingController();
  final discount = TextEditingController(text: '0');
  final lines = <OrderDraftLine>[];
  late final Future<List<dynamic>> _orderData;

  @override
  void initState() {
    super.initState();
    type = widget.account.role == UserRole.customer
        ? OrderType.delivery
        : OrderType.dineIn;
    customer = TextEditingController(
      text: widget.account.role == UserRole.customer
          ? widget.account.fullName
          : '',
    );
    _orderData = Future.wait([
      widget.repository.catalog(),
      widget.repository.tables(),
    ]);
  }

  @override
  void dispose() {
    customer.dispose();
    address.dispose();
    notes.dispose();
    discount.dispose();
    super.dispose();
  }

  Future<void> _addItem(CatalogItem item) async {
    final selection = item.variants.isEmpty && item.extras.isEmpty
        ? const _ProductSelection()
        : await showDialog<_ProductSelection>(
            context: context,
            builder: (_) => _ProductOptionsDialog(item: item),
          );
    if (selection == null || !mounted) return;
    final extras = selection.extras;
    final variant = selection.variant;
    final unitPrice = (variant?.price ?? item.price) +
        extras.fold<double>(0, (sum, extra) => sum + extra.price);
    final name = '${item.name}'
        '${variant == null ? '' : ' (${variant.name})'}'
        '${extras.isEmpty ? '' : ' + ${extras.map((extra) => extra.name).join(', ')}'}';
    final extraIds = extras.map((extra) => extra.id).toList();
    setState(() {
      final index = lines.indexWhere(
        (line) =>
            line.menuItemId == item.id &&
            line.variantId == variant?.id &&
            line.extraIds.toSet().difference(extraIds.toSet()).isEmpty &&
            extraIds.toSet().difference(line.extraIds.toSet()).isEmpty,
      );
      if (index >= 0) {
        final line = lines[index];
        lines[index] = OrderDraftLine(
          menuItemId: line.menuItemId,
          name: line.name,
          unitPrice: line.unitPrice,
          quantity: line.quantity + 1,
          notes: line.notes,
          variantId: line.variantId,
          extraIds: line.extraIds,
        );
      } else {
        lines.add(OrderDraftLine(
          menuItemId: item.id,
          name: name,
          unitPrice: unitPrice,
          quantity: 1,
          variantId: variant?.id,
          extraIds: extraIds,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCustomer = widget.account.role == UserRole.customer;
    final compact = MediaQuery.sizeOf(context).width < 560;
    final orderTypes = isCustomer
        ? [OrderType.delivery, OrderType.takeaway]
        : OrderType.values;
    return AlertDialog(
      title: const Text('Nouvelle commande'),
      content: SizedBox(
        width: 620,
        child: FutureBuilder<List<dynamic>>(
          future: _orderData,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                'Impossible de charger le menu et les tables : '
                '${snapshot.error}',
              );
            }
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final catalog = (snapshot.data![0] as List<CatalogItem>).where((i) => i.available).toList();
            final tables = snapshot.data![1] as List<DiningTable>;
            final freeTables = tables
                .where((table) => table.status == TableStatus.free)
                .toList();
            final total = OrderTotals.compute(
              lines: lines.map((line) => line.toLine()).toList(),
              discountPercent: double.tryParse(discount.text) ?? 0,
              paid: 0,
            ).total;
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (compact)
                    DropdownButtonFormField<OrderType>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Type de commande'),
                      items: orderTypes
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => type = value);
                      },
                    )
                  else
                    SegmentedButton<OrderType>(
                      segments: orderTypes
                          .map(
                            (item) => ButtonSegment(
                              value: item,
                              label: Text(item.label),
                            ),
                          )
                          .toList(),
                      selected: {type},
                      onSelectionChanged: (value) =>
                          setState(() => type = value.first),
                    ),
                  const SizedBox(height: 12),
                  if (type == OrderType.dineIn)
                    freeTables.isEmpty
                        ? const Text('Aucune table libre.')
                        : DropdownButtonFormField<int>(
                            initialValue: tableId,
                            decoration: const InputDecoration(
                              labelText: 'Table',
                              border: OutlineInputBorder(),
                            ),
                            items: freeTables
                                .map(
                                  (table) => DropdownMenuItem(
                                    value: table.id,
                                    child: Text('Table ${table.number}'),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => tableId = value),
                          )
                  else
                    TextField(
                      controller: customer,
                      decoration: const InputDecoration(
                        labelText: 'Nom du client',
                        border: OutlineInputBorder(),
                      ),
                      enabled: !isCustomer,
                    ),
                  if (type == OrderType.delivery)
                    TextField(
                      controller: address,
                      decoration: const InputDecoration(
                        labelText: 'Adresse',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  TextField(
                    controller: notes,
                    decoration: const InputDecoration(
                      labelText: 'Remarque',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (compact)
                    for (final item in catalog)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(formatMoney(item.price)),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () => _addItem(item),
                      )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: catalog
                          .map(
                            (item) => ActionChip(
                              label: Text(
                                '${item.name} • ${formatMoney(item.price)}',
                              ),
                              onPressed: () => _addItem(item),
                            ),
                          )
                          .toList(),
                    ),
                  for (var i = 0; i < lines.length; i++)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(lines[i].name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => setState(() {
                              if (lines[i].quantity > 1) {
                                final line = lines[i];
                                lines[i] = OrderDraftLine(
                                  menuItemId: line.menuItemId,
                                  name: line.name,
                                  unitPrice: line.unitPrice,
                                  quantity: line.quantity - 1,
                                  notes: line.notes,
                                  variantId: line.variantId,
                                  extraIds: line.extraIds,
                                );
                              } else {
                                lines.removeAt(i);
                              }
                            }),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('${lines[i].quantity}'),
                          IconButton(
                            onPressed: () => setState(() {
                              final line = lines[i];
                              lines[i] = OrderDraftLine(
                                menuItemId: line.menuItemId,
                                name: line.name,
                                unitPrice: line.unitPrice,
                                quantity: line.quantity + 1,
                                notes: line.notes,
                                variantId: line.variantId,
                                extraIds: line.extraIds,
                              );
                            }),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  if (!isCustomer)
                    TextField(
                      controller: discount,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Réduction (%)',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  const SizedBox(height: 12),
                  Text('Total : ${formatMoney(total)}',
                      style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () async {
            try {
              if (type == OrderType.dineIn && tableId == null) {
                throw ArgumentError(
                  'Choisissez une table libre pour une commande sur place.',
                );
              }
              await widget.repository.createOrder(
                author: widget.account,
                type: type,
                tableId: type == OrderType.dineIn ? tableId : null,
                lines: lines,
                discountPercent:
                    isCustomer ? 0 : (double.tryParse(discount.text) ?? 0),
                notes: notes.text,
                customerName: customer.text,
                deliveryAddress: address.text,
              );
              widget.onCreated();
              if (context.mounted) Navigator.pop(context);
            } catch (error) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(error.toString())),
              );
            }
          },
          child: const Text('Créer'),
        ),
      ],
    );
  }
}

class _ProductSelection {
  const _ProductSelection({this.variant, this.extras = const []});

  final MenuVariant? variant;
  final List<MenuExtra> extras;
}

class _ProductOptionsDialog extends StatefulWidget {
  const _ProductOptionsDialog({required this.item});

  final CatalogItem item;

  @override
  State<_ProductOptionsDialog> createState() => _ProductOptionsDialogState();
}

class _ProductOptionsDialogState extends State<_ProductOptionsDialog> {
  int? _variantId;
  final Set<int> _extraIds = {};

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final matchingVariants = item.variants
        .where((option) => option.id == _variantId)
        .toList();
    final variant =
        matchingVariants.isEmpty ? null : matchingVariants.first;
    final extras = item.extras
        .where((option) => _extraIds.contains(option.id))
        .toList();
    final total = (variant?.price ?? item.price) +
        extras.fold<double>(0, (sum, extra) => sum + extra.price);
    return AlertDialog(
      title: Text(item.name),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.variants.isNotEmpty)
                DropdownButtonFormField<int>(
                  initialValue: _variantId ?? 0,
                  decoration: const InputDecoration(labelText: 'Taille'),
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text('Standard · ${formatMoney(item.price)}'),
                    ),
                    ...item.variants.map(
                      (option) => DropdownMenuItem(
                        value: option.id,
                        child: Text(
                          '${option.name} · ${formatMoney(option.price)}',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (id) => setState(
                    () => _variantId = id == 0 ? null : id,
                  ),
                ),
              for (final extra in item.extras)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(extra.name),
                  subtitle: Text('+ ${formatMoney(extra.price)}'),
                  value: _extraIds.contains(extra.id),
                  onChanged: (selected) => setState(() {
                    if (selected == true) {
                      _extraIds.add(extra.id);
                    } else {
                      _extraIds.remove(extra.id);
                    }
                  }),
                ),
              const SizedBox(height: 8),
              Text(
                'Prix : ${formatMoney(total)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _ProductSelection(variant: variant, extras: extras),
          ),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
