import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/local/app_database.dart';
import 'data/restaurant_repository.dart';
import 'domain/enums.dart';
import 'domain/models.dart';
import 'domain/permissions.dart';
import 'presentation/screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  runApp(const RestaurantApp());
}

class RestaurantApp extends StatefulWidget {
  const RestaurantApp({super.key});

  @override
  State<RestaurantApp> createState() => _RestaurantAppState();
}

class _RestaurantAppState extends State<RestaurantApp> {
  late final AppDatabase _db;
  late final RestaurantRepository _repository;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _db = AppDatabase();
    _repository = RestaurantRepository(_db);
    _repository.venue().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2F6F5E)),
      scaffoldBackgroundColor: const Color(0xFFF4F6F5),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
    );
    return MaterialApp(
      title: 'Brasserie Lumière',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: _ready
          ? AuthScreen(repository: _repository)
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.repository});
  final RestaurantRepository repository;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _loading = false;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    StaffAccount? account;
    try {
      account = await widget.repository.authenticate(
        _username.text,
        _password.text,
      );
      if (account != null) await widget.repository.startSession(account);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (account == null) {
      setState(() => _error ??= 'Identifiants incorrects ou compte inactif.');
      return;
    }
    final authenticatedAccount = account;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            MainShell(repository: widget.repository, account: authenticatedAccount),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1E5144), Color(0xFF75A38F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    const Icon(
                      Icons.restaurant,
                      size: 48,
                      color: Color(0xFF2F6F5E),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Brasserie Lumière',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gestion des commandes',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _username,
                      decoration: const InputDecoration(
                        labelText: 'Identifiant',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: Icon(Icons.lock_outline),
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _loading ? null : _login,
                      child: _loading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Se connecter'),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Démonstration : admin / Admin123!  •  serveur / Serveur123!\n'
                      'cuisinier / Cuisine123!  •  caissier / Caisse123!\n'
                      'restaurant / Restaurant123!  •  livreur / Livreur123!\n'
                      'client / Client123!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () async {
                              final account = await showDialog<StaffAccount>(
                                context: context,
                                builder: (_) => RegistrationDialog(
                                  repository: widget.repository,
                                ),
                              );
                              if (account == null || !context.mounted) return;
                              await widget.repository.startSession(account);
                              if (!context.mounted) return;
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => MainShell(
                                    repository: widget.repository,
                                    account: account,
                                  ),
                                ),
                              );
                            },
                      child: const Text('Créer un compte client, restaurant ou livreur'),
                    ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegistrationDialog extends StatefulWidget {
  const RegistrationDialog({super.key, required this.repository});
  final RestaurantRepository repository;

  @override
  State<RegistrationDialog> createState() => _RegistrationDialogState();
}

class _RegistrationDialogState extends State<RegistrationDialog> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _restaurantName = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  UserRole _role = UserRole.customer;
  int? _restaurantId;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _restaurantName.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_role == UserRole.courier && _restaurantId == null) {
        throw StateError('Aucun restaurant n’est disponible pour le rattachement.');
      }
      final account = switch (_role) {
        UserRole.restaurant => await widget.repository.registerRestaurant(
            restaurantName: _restaurantName.text,
            address: _address.text,
            phone: _phone.text,
            fullName: _name.text,
            username: _username.text,
            password: _password.text,
          ),
        UserRole.courier => await widget.repository.registerCourier(
            fullName: _name.text,
            username: _username.text,
            password: _password.text,
            restaurantId: _restaurantId!,
          ),
        _ => await widget.repository.registerCustomer(
            fullName: _name.text,
            username: _username.text,
            password: _password.text,
          ),
      };
      if (mounted) Navigator.pop(context, account);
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
    final restaurantsFuture = widget.repository.restaurants();
    return AlertDialog(
      title: const Text('Créer un compte'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Profil'),
                items: const [UserRole.customer, UserRole.restaurant, UserRole.courier]
                    .map((role) => DropdownMenuItem(
                          value: role,
                          child: Text(role.label),
                        ))
                    .toList(),
                onChanged: (role) => setState(() => _role = role!),
              ),
              if (_role == UserRole.restaurant) ...[
                TextField(
                  controller: _restaurantName,
                  decoration: const InputDecoration(labelText: 'Nom du restaurant'),
                ),
                TextField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Adresse'),
                ),
                TextField(
                  controller: _phone,
                  decoration: const InputDecoration(labelText: 'Téléphone'),
                ),
              ],
              if (_role == UserRole.courier)
                FutureBuilder<List<RestaurantProfile>>(
                  future: restaurantsFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      );
                    }
                    final restaurants = snapshot.data!;
                    _restaurantId ??= restaurants.isEmpty ? null : restaurants.first.id;
                    return DropdownButtonFormField<int>(
                      initialValue: _restaurantId,
                      decoration: const InputDecoration(labelText: 'Restaurant de rattachement'),
                      items: restaurants
                          .map((restaurant) => DropdownMenuItem(
                                value: restaurant.id,
                                child: Text(restaurant.name),
                              ))
                          .toList(),
                      onChanged: (id) => setState(() => _restaurantId = id),
                    );
                  },
                ),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nom complet'),
                textCapitalization: TextCapitalization.words,
              ),
              TextField(
                controller: _username,
                decoration: const InputDecoration(labelText: 'Identifiant'),
                autocorrect: false,
              ),
              TextField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Mot de passe (8 caractères minimum)'),
                obscureText: true,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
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
          onPressed: _saving ? null : _register,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Créer le compte'),
        ),
      ],
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.repository, required this.account});
  final RestaurantRepository repository;
  final StaffAccount account;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;
  final _titles = <String, IconData>{
    'Tableau de bord': Icons.dashboard_outlined,
    'Commandes': Icons.receipt_long_outlined,
    'Cuisine': Icons.soup_kitchen_outlined,
    'Carte': Icons.restaurant_menu,
    'Tables': Icons.table_restaurant_outlined,
    'Paiements': Icons.payments_outlined,
    'Stocks': Icons.inventory_2_outlined,
    'Rapports': Icons.bar_chart_outlined,
    'Utilisateurs': Icons.people_outline,
    'Réglages': Icons.settings_outlined,
  };

  List<String> get _destinations {
    if (widget.account.role == UserRole.customer) {
      return ['Restaurants', 'Mes commandes'];
    }
    if (widget.account.role == UserRole.courier) {
      return ['Mes livraisons'];
    }
    final result = <String>[];
    for (final entry in _titles.entries) {
      final feature = featureForPath(
        '/${{'Tableau de bord': 'tableau-de-bord', 'Commandes': 'commandes', 'Cuisine': 'cuisine', 'Carte': 'carte', 'Tables': 'tables', 'Paiements': 'paiements', 'Stocks': 'stocks', 'Rapports': 'rapports', 'Utilisateurs': 'utilisateurs', 'Réglages': 'reglages'}[entry.key]!}',
      );
      if (feature == null || canUse(widget.account.role, feature)) {
        result.add(entry.key);
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _destinations;
    if (_index >= destinations.length) _index = 0;
    final title = destinations[_index];
    final screenWidth = MediaQuery.sizeOf(context).width;
    final wide = screenWidth >= 900;
    final compact = screenWidth < 600;
    final hasOverflowDestinations = destinations.length > 5;
    final bottomDestinations = hasOverflowDestinations
        ? [...destinations.take(4), 'Plus']
        : destinations;
    final bottomSelectedIndex =
        hasOverflowDestinations && _index >= 4 ? 4 : _index;
    final body = _bodyFor(title);
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: compact ? 12 : 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  child: Text(widget.account.fullName.characters.first),
                ),
                if (!compact) ...[
                  const SizedBox(width: 8),
                  Text(widget.account.fullName),
                ],
              ],
            ),
          ),
        ],
      ),
      drawer: wide
          ? null
          : Drawer(
              child: SafeArea(
                child: _navigation(destinations, closeDrawerOnSelect: true),
              ),
            ),
      body: Row(
        children: [
          if (wide)
            SizedBox(
              width: 230,
              child: _navigation(destinations),
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(wide ? 24 : 12),
              child: body,
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: bottomSelectedIndex,
              onDestinationSelected: (value) {
                if (hasOverflowDestinations && value == 4) {
                  _scaffoldKey.currentState?.openDrawer();
                  return;
                }
                setState(() => _index = value);
              },
              destinations: bottomDestinations.map((name) {
                final label = screenWidth < 360
                    ? switch (name) {
                        'Tableau de bord' => 'Accueil',
                        'Commandes' => 'Cmdes',
                        _ => name,
                      }
                    : name;
                return NavigationDestination(
                  icon: Icon(
                    name == 'Plus' ? Icons.more_horiz : _titles[name],
                  ),
                  label: label,
                );
              }).toList(),
            ),
    );
  }

  Widget _navigation(
    List<String> destinations, {
    bool closeDrawerOnSelect = false,
  }) {
    return ListView(
      children: [
        const SizedBox(height: 12),
        for (var i = 0; i < destinations.length; i++)
          ListTile(
            leading: Icon(_titles[destinations[i]]),
            title: Text(destinations[i]),
            selected: i == _index,
            selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            onTap: () {
              setState(() {
                _index = i;
              });
              if (closeDrawerOnSelect) {
                _scaffoldKey.currentState?.closeDrawer();
              }
            },
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Déconnexion'),
          onTap: () => Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => AuthScreen(repository: widget.repository),
            ),
            (_) => false,
          ),
        ),
      ],
    );
  }

  Widget _bodyFor(String title) {
    if (widget.account.role == UserRole.customer) {
      return CustomerHomeScreen(
        repository: widget.repository,
        account: widget.account,
        showOrders: title == 'Mes commandes',
      );
    }
    if (widget.account.role == UserRole.courier) {
      return CourierScreen(
        repository: widget.repository,
        account: widget.account,
      );
    }
    switch (title) {
      case 'Commandes':
        return OrdersScreen(
          repository: widget.repository,
          account: widget.account,
        );
      case 'Cuisine':
        return KitchenScreen(
          repository: widget.repository,
          account: widget.account,
        );
      case 'Carte':
        return MenuScreen(
          repository: widget.repository,
          account: widget.account,
        );
      case 'Tables':
        return TablesScreen(repository: widget.repository);
      case 'Paiements':
        return PaymentsScreen(
          repository: widget.repository,
          account: widget.account,
        );
      case 'Stocks':
        return StockScreen(
          repository: widget.repository,
          account: widget.account,
        );
      case 'Rapports':
        return ReportsScreen(repository: widget.repository);
      case 'Utilisateurs':
        return UsersScreen(repository: widget.repository);
      case 'Réglages':
        return SettingsScreen(repository: widget.repository);
      default:
        return DashboardScreen(repository: widget.repository);
    }
  }
}
