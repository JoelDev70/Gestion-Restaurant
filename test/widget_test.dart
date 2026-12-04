import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:resto_gestion/data/local/app_database.dart';
import 'package:resto_gestion/data/restaurant_repository.dart';
import 'package:resto_gestion/main.dart';
import 'package:drift/native.dart';

void main() {
  testWidgets('Application affiche l’écran de connexion', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      MaterialApp(home: AuthScreen(repository: RestaurantRepository(database))),
    );
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
