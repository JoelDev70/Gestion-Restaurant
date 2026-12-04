import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:resto_gestion/data/local/app_database.dart';
import 'package:resto_gestion/data/restaurant_repository.dart';
import 'package:resto_gestion/main.dart';
import 'package:drift/native.dart';
import 'package:resto_gestion/domain/enums.dart';
import 'package:resto_gestion/presentation/create_order_dialog.dart';

void main() {
  testWidgets('Application affiche l’écran de connexion', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      MaterialApp(home: AuthScreen(repository: RestaurantRepository(database))),
    );
    expect(find.text('Se connecter'), findsOneWidget);
  });

  testWidgets('Navigation commandes reste utilisable sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = RestaurantRepository(database);
    final account = await repository.authenticate('admin', 'Admin123!');
    expect(account, isNotNull);
    await repository.startSession(account!);

    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(repository: repository, account: account),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plus'));
    await tester.pumpAndSettle();
    final drawerOrders = find.descendant(
      of: find.byType(Drawer),
      matching: find.text('Commandes'),
    );
    await tester.tap(drawerOrders.last);
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle commande'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Plus'));
    await tester.pumpAndSettle();
    final drawerReports = find.descendant(
      of: find.byType(Drawer),
      matching: find.text('Rapports'),
    );
    await tester.tap(drawerReports);
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nouvelle commande reste exploitable sur mobile', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = RestaurantRepository(database);
    final account = await repository.authenticate(
      'restaurant',
      'Restaurant123!',
    );
    expect(account, isNotNull);
    await repository.startSession(account!);
    final category = (await repository.categories()).first;
    for (var index = 0; index < 20; index++) {
      await repository.saveCatalogItem(
        categoryId: category.id,
        name: 'Plat test $index',
        description: '',
        price: 10,
        kind: MenuKind.dish,
        available: true,
        variants: const [],
        extras: const [],
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => CreateOrderDialog(
                    repository: repository,
                    account: account,
                    onCreated: () {},
                  ),
                ),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    expect(find.byType(DropdownButtonFormField<OrderType>), findsOneWidget);
    expect(find.textContaining('Plat test 19'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
