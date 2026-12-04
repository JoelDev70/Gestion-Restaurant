import 'package:flutter/material.dart';

import '../core/format/money_format.dart';
import '../data/restaurant_repository.dart';
import '../domain/enums.dart';
import '../domain/models.dart';
import '../domain/order_rules.dart';
import 'create_order_dialog.dart';

class OrderDetailsDialog extends StatelessWidget {
  const OrderDetailsDialog({super.key, required this.order});
  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(order.number),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${order.type.label} • ${order.status.label}'),
              if (order.tableNumber != null) Text('Table ${order.tableNumber}'),
              const Divider(),
              for (final line in order.lines)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(line.name),
                  subtitle: line.notes.isEmpty ? null : Text(line.notes),
                  trailing: Text(
                    '${line.quantity} × ${formatMoney(line.unitPrice)}',
                  ),
                ),
              const Divider(),
              Text('Sous-total : ${formatMoney(order.totals.subtotal)}'),
              Text('Réduction : ${formatMoney(order.totals.discountAmount)}'),
              Text(
                'Total : ${formatMoney(order.totals.total)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('Restant : ${formatMoney(order.totals.remaining)}'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({
    super.key,
    required this.repository,
    required this.account,
  });
  final RestaurantRepository repository;
  final StaffAccount account;
  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CustomerOrder>>(
      future: widget.repository.orders(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snapshot.data!
            .where(
              (order) =>
                  order.status == OrderStatus.pending ||
                  order.status == OrderStatus.confirmed ||
                  order.status == OrderStatus.preparing ||
                  order.status == OrderStatus.ready,
            )
            .toList();
        if (orders.isEmpty) {
          return const Center(child: Text('Aucune commande en cuisine.'));
        }
        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 330,
            mainAxisExtent: 280,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final next = order.status == OrderStatus.confirmed
                ? OrderStatus.preparing
                : order.status == OrderStatus.preparing
                ? OrderStatus.ready
                : null;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.number,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Chip(label: Text(order.status.label)),
                      ],
                    ),
                    Text(
                      order.tableNumber == null
                          ? order.type.label
                          : 'Table ${order.tableNumber}',
                    ),
                    const Divider(),
                    Expanded(
                      child: ListView(
                        children: order.lines
                            .map(
                              (line) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text('${line.quantity} × ${line.name}'),
                                subtitle: line.notes.isEmpty
                                    ? null
                                    : Text(line.notes),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    if (next != null)
                      FilledButton(
                        onPressed: () async {
                          if (!OrderWorkflow.roleAllows(
                            widget.account.role,
                            order.status,
                            next,
                          )) {
                            return;
                          }
                          await widget.repository.transitionOrder(
                            order.id,
                            next,
                          );
                          setState(() {});
                        },
                        child: Text(
                          next == OrderStatus.preparing
                              ? 'Commencer'
                              : 'Marquer prête',
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class MenuScreen extends StatefulWidget {
  const MenuScreen({
    super.key,
    required this.repository,
    required this.account,
  });
  final RestaurantRepository repository;

  final StaffAccount account;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late Future<List<CatalogItem>> _catalog;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _catalog = widget.repository.catalog();

  bool get _canManage =>
      widget.account.role == UserRole.restaurant ||
      widget.account.role == UserRole.admin;

  Future<void> _manageCategories() async {
    await showDialog<void>(
      context: context,
      builder: (_) => CategoryManagementDialog(repository: widget.repository),
    );
    if (mounted) setState(_reload);
  }

  Future<void> _editItem([CatalogItem? item]) async {
    final categories = await widget.repository.categories();
    if (!mounted) return;
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Créez une catégorie avant un produit.')),
      );
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => CatalogItemDialog(
        repository: widget.repository,
        categories: categories,
        item: item,
      ),
    );
    if (saved == true && mounted) setState(_reload);
  }

  Future<void> _deleteItem(CatalogItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le produit ?'),
        content: Text('« ${item.name} » sera retiré de votre catalogue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.deleteCatalogItem(item.id);
      if (mounted) setState(_reload);
    } catch (error) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CatalogItem>>(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Erreur de chargement : ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        return Column(
          children: [
            if (_canManage)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _manageCategories,
                    icon: const Icon(Icons.category_outlined),
                    label: const Text('Catégories'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _editItem(),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un produit'),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('Aucun produit dans ce catalogue.'),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 320,
                            mainAxisExtent: 220,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    Icon(
                                      item.available
                                          ? Icons.check_circle
                                          : Icons.cancel,
                                      color: item.available
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                    if (_canManage)
                                      PopupMenuButton<String>(
                                        onSelected: (action) {
                                          if (action == 'edit') {
                                            _editItem(item);
                                          } else {
                                            _deleteItem(item);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Modifier'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Supprimer'),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                Text(item.categoryName),
                                if (item.description.isNotEmpty)
                                  Text(
                                    item.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                if (item.variants.isNotEmpty)
                                  Text(
                                    'Tailles : ${item.variants.map((v) => '${v.name} ${formatMoney(v.price)}').join(', ')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                if (item.extras.isNotEmpty)
                                  Text(
                                    'Suppléments : ${item.extras.map((e) => '${e.name} ${formatMoney(e.price)}').join(', ')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                const Spacer(),
                                Text(
                                  formatMoney(item.price),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class CategoryManagementDialog extends StatefulWidget {
  const CategoryManagementDialog({super.key, required this.repository});
  final RestaurantRepository repository;

  @override
  State<CategoryManagementDialog> createState() =>
      _CategoryManagementDialogState();
}

class _CategoryManagementDialogState extends State<CategoryManagementDialog> {
  late Future<List<MenuCategory>> _categories;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _categories = widget.repository.categories();

  Future<void> _edit([MenuCategory? category]) async {
    final controller = TextEditingController(text: category?.name ?? '');
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Nouvelle catégorie' : 'Renommer'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nom'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    try {
      if (category == null) {
        await widget.repository.addCategory(name);
      } else {
        await widget.repository.renameCategory(category.id, name);
      }
      if (mounted) setState(_reload);
    } catch (error) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _delete(MenuCategory category) async {
    try {
      await widget.repository.deleteCategory(category.id);
      if (mounted) setState(_reload);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catégories du restaurant'),
      content: SizedBox(
        width: 420,
        child: FutureBuilder<List<MenuCategory>>(
          future: _categories,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(snapshot.error.toString());
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              shrinkWrap: true,
              children: snapshot.data!
                  .map(
                    (category) => ListTile(
                      title: Text(category.name),
                      trailing: Wrap(
                        children: [
                          IconButton(
                            onPressed: () => _edit(category),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: () => _delete(category),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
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
        FilledButton.icon(
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter'),
        ),
      ],
    );
  }
}

class CatalogItemDialog extends StatefulWidget {
  const CatalogItemDialog({
    super.key,
    required this.repository,
    required this.categories,
    this.item,
  });
  final RestaurantRepository repository;
  final List<MenuCategory> categories;
  final CatalogItem? item;

  @override
  State<CatalogItemDialog> createState() => _CatalogItemDialogState();
}

class _CatalogItemDialogState extends State<CatalogItemDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _variants;
  late final TextEditingController _extras;
  late int _categoryId;
  late MenuKind _kind;
  late bool _available;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _price = TextEditingController(text: item?.price.toString() ?? '');
    _variants = TextEditingController(
      text: item?.variants.map((v) => '${v.name};${v.price}').join('\n') ?? '',
    );
    _extras = TextEditingController(
      text: item?.extras.map((e) => '${e.name};${e.price}').join('\n') ?? '',
    );
    _categoryId = item?.categoryId ?? widget.categories.first.id;
    _kind = item?.kind ?? MenuKind.dish;
    _available = item?.available ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _variants.dispose();
    _extras.dispose();
    super.dispose();
  }

  List<({String name, double price})> _parseOptions(String raw) {
    if (raw.trim().isEmpty) return [];
    return raw.split('\n').where((line) => line.trim().isNotEmpty).map((line) {
      final parts = line.split(';');
      if (parts.length != 2) {
        throw const FormatException(
          'Utilisez une ligne par option : nom;prix.',
        );
      }
      final price = double.tryParse(parts[1].trim().replaceAll(',', '.'));
      if (price == null) {
        throw const FormatException(
          'Le prix de chaque option doit être numérique.',
        );
      }
      return (name: parts.first.trim(), price: price);
    }).toList();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
      if (price == null) {
        throw const FormatException('Saisissez un prix valide.');
      }
      await widget.repository.saveCatalogItem(
        id: widget.item?.id,
        categoryId: _categoryId,
        name: _name.text,
        description: _description.text,
        price: price,
        kind: _kind,
        available: _available,
        variants: _parseOptions(_variants.text),
        extras: _parseOptions(_extras.text),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.item == null ? 'Ajouter un produit' : 'Modifier le produit',
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              TextField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Prix de base'),
              ),
              DropdownButtonFormField<int>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: widget.categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    )
                    .toList(),
                onChanged: (id) => setState(() => _categoryId = id!),
              ),
              DropdownButtonFormField<MenuKind>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Type'),
                items: MenuKind.values
                    .map(
                      (kind) => DropdownMenuItem(
                        value: kind,
                        child: Text(kind.label),
                      ),
                    )
                    .toList(),
                onChanged: (kind) => setState(() => _kind = kind!),
              ),
              TextField(
                controller: _variants,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Tailles (une ligne par option)',
                  hintText: 'Petite;8.50\nGrande;12',
                ),
              ),
              TextField(
                controller: _extras,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Suppléments (une ligne par option)',
                  hintText: 'Fromage;1.50\nBacon;2',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Disponible'),
                value: _available,
                onChanged: (value) => setState(() => _available = value),
              ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({
    super.key,
    required this.repository,
    required this.account,
    this.showOrders = false,
  });
  final RestaurantRepository repository;
  final StaffAccount account;
  final bool showOrders;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late Future<List<RestaurantProfile>> _restaurants;
  late Future<List<CatalogItem>> _catalog;
  int? _selectedRestaurant;

  @override
  void initState() {
    super.initState();
    _selectedRestaurant = widget.repository.selectedRestaurantId;
    _restaurants = widget.repository.restaurants();
    _catalog = widget.repository.catalog();
  }

  Future<void> _selectRestaurant(int? id) async {
    if (id == null) return;
    await widget.repository.selectRestaurant(id);
    if (!mounted) return;
    setState(() {
      _selectedRestaurant = id;
      _catalog = widget.repository.catalog();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.showOrders) {
      return FutureBuilder<List<CustomerOrder>>(
        future: widget.repository.orders(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data!;
          if (orders.isEmpty) {
            return const Center(
              child: Text('Vous n’avez pas encore de commande.'),
            );
          }
          return ListView(
            children: orders
                .map(
                  (order) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.receipt_long),
                      title: Text(order.number),
                      subtitle: Text(
                        '${order.type.label} · ${order.status.label}'
                        '${order.courierName == null ? '' : ' · Livreur : ${order.courierName}'}',
                      ),
                      trailing: Text(formatMoney(order.totals.total)),
                    ),
                  ),
                )
                .toList(),
          );
        },
      );
    }
    return FutureBuilder<List<RestaurantProfile>>(
      future: _restaurants,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final restaurants = snapshot.data!;
        if (restaurants.isEmpty) {
          return const Center(
            child: Text('Aucun restaurant n’est encore inscrit.'),
          );
        }
        _selectedRestaurant ??= restaurants.first.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _selectedRestaurant,
                    decoration: const InputDecoration(
                      labelText: 'Choisir un restaurant',
                      border: OutlineInputBorder(),
                    ),
                    items: restaurants
                        .map(
                          (restaurant) => DropdownMenuItem(
                            value: restaurant.id,
                            child: Text(restaurant.name),
                          ),
                        )
                        .toList(),
                    onChanged: _selectRestaurant,
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => CreateOrderDialog(
                      repository: widget.repository,
                      account: widget.account,
                      onCreated: () {
                        if (mounted) setState(() {});
                      },
                    ),
                  ),
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Commander'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<CatalogItem>>(
                future: _catalog,
                builder: (context, menuSnapshot) {
                  if (menuSnapshot.hasError) {
                    return Center(child: Text(menuSnapshot.error.toString()));
                  }
                  if (!menuSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final menu = menuSnapshot.data!
                      .where((item) => item.available)
                      .toList();
                  if (menu.isEmpty) {
                    return const Center(
                      child: Text(
                        'Ce restaurant n’a pas encore de produit disponible.',
                      ),
                    );
                  }
                  return ListView(
                    children: menu
                        .map(
                          (item) => Card(
                            child: ListTile(
                              title: Text(item.name),
                              subtitle: Text(
                                '${item.categoryName} · ${item.description}',
                              ),
                              trailing: Text(formatMoney(item.price)),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class CourierScreen extends StatefulWidget {
  const CourierScreen({
    super.key,
    required this.repository,
    required this.account,
  });
  final RestaurantRepository repository;
  final StaffAccount account;

  @override
  State<CourierScreen> createState() => _CourierScreenState();
}

class _CourierScreenState extends State<CourierScreen> {
  late Future<List<CustomerOrder>> _orders;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _orders = widget.repository.orders();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CustomerOrder>>(
      future: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snapshot.data!;
        if (orders.isEmpty) {
          return const Center(
            child: Text('Aucune livraison ne vous est assignée.'),
          );
        }
        return ListView(
          children: orders
              .map(
                (order) => Card(
                  child: ListTile(
                    title: Text(order.number),
                    subtitle: Text(
                      '${order.customerName} · ${order.deliveryAddress}\n'
                      '${order.status.label} · ${order.lines.map((line) => '${line.quantity} × ${line.name}').join(', ')}',
                    ),
                    isThreeLine: true,
                    trailing: order.status == OrderStatus.inDelivery
                        ? FilledButton(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                await widget.repository.transitionOrder(
                                  order.id,
                                  OrderStatus.delivered,
                                );
                                if (mounted) setState(_reload);
                              } catch (error) {
                                if (messenger.mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(error.toString())),
                                  );
                                }
                              }
                            },
                            child: const Text('Livrée'),
                          )
                        : const Icon(Icons.check_circle_outline),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class TablesScreen extends StatefulWidget {
  const TablesScreen({super.key, required this.repository});
  final RestaurantRepository repository;
  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DiningTable>>(
      future: widget.repository.tables(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tables = snapshot.data!;
        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisExtent: 150,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: tables.length,
          itemBuilder: (context, index) {
            final table = tables[index];
            final color = table.status == TableStatus.free
                ? Colors.green
                : table.status == TableStatus.occupied
                ? Colors.red
                : Colors.orange;
            return Card(
              child: InkWell(
                onTap: table.status == TableStatus.occupied
                    ? null
                    : () async {
                        final next = table.status == TableStatus.free
                            ? TableStatus.reserved
                            : TableStatus.free;
                        await widget.repository.setTableStatus(table.id, next);
                        setState(() {});
                      },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: color,
                            child: Text('${table.number}'),
                          ),
                          const SizedBox(width: 10),
                          Text('${table.capacity} places'),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        table.status.label,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (table.openOrderNumber != null)
                        Text(table.openOrderNumber!),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
