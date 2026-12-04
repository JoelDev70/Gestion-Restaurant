import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resto_gestion/data/local/app_database.dart';
import 'package:resto_gestion/data/restaurant_repository.dart';
import 'package:resto_gestion/domain/enums.dart';
import 'package:resto_gestion/domain/models.dart';

void main() {
  test('isole les catalogues et suit une livraison assignée', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = RestaurantRepository(database);

    final firstRestaurant = await repository.authenticate(
      'restaurant',
      'Restaurant123!',
    );
    expect(firstRestaurant, isNotNull);
    await repository.startSession(firstRestaurant!);
    final firstCatalog = await repository.catalog();
    expect(firstCatalog, isNotEmpty);

    final secondRestaurant = await repository.registerRestaurant(
      restaurantName: 'Le Comptoir Test',
      address: '5 rue des Tests',
      phone: '0102030405',
      fullName: 'Gestionnaire Test',
      username: 'test-restaurant',
      password: 'TestPass123!',
    );
    await repository.startSession(secondRestaurant);
    expect(await repository.catalog(), isEmpty);

    final category = (await repository.categories()).first;
    final productId = await repository.saveCatalogItem(
      categoryId: category.id,
      name: 'Pizza test',
      description: 'Produit de vérification',
      price: 12,
      kind: MenuKind.dish,
      available: true,
      variants: [(name: 'Grande', price: 15)],
      extras: [(name: 'Fromage', price: 2)],
    );
    final product = (await repository.catalog()).single;
    expect(product.id, productId);
    expect(product.variants.single.name, 'Grande');
    expect(product.extras.single.price, 2);

    final courier = await repository.registerCourier(
      fullName: 'Livreur Test',
      username: 'test-courier',
      password: 'TestCourier123!',
      restaurantId: secondRestaurant.restaurantId!,
    );
    final orderId = await repository.createOrder(
      author: secondRestaurant,
      type: OrderType.delivery,
      tableId: null,
      lines: [
        OrderDraftLine(
          menuItemId: productId,
          name: 'Pizza test (Grande) + Fromage',
          unitPrice: 17,
          quantity: 1,
          variantId: product.variants.single.id,
          extraIds: [product.extras.single.id],
        ),
      ],
      discountPercent: 0,
      notes: '',
      customerName: 'Client Test',
      deliveryAddress: '10 avenue Test',
    );
    await repository.transitionOrder(orderId, OrderStatus.confirmed);
    await repository.transitionOrder(orderId, OrderStatus.preparing);
    await repository.transitionOrder(orderId, OrderStatus.ready);
    await repository.assignCourier(orderId, courier.id);
    final deliveryOrder = (await repository.orders()).single;
    expect(deliveryOrder.status, OrderStatus.inDelivery);
    expect(deliveryOrder.lines.single.unitPrice, 17);
    expect(deliveryOrder.lines.single.name, 'Pizza test (Grande) + Fromage');

    await repository.startSession(courier);
    expect((await repository.orders()).single.id, orderId);
    await repository.transitionOrder(orderId, OrderStatus.delivered);

    await repository.startSession(secondRestaurant);
    expect((await repository.availableCouriers()).single.available, isTrue);
    await repository.startSession(firstRestaurant);
    expect(
      (await repository.catalog()).map((item) => item.id),
      isNot(contains(productId)),
    );
    expect(
      (await repository.orders()).map((order) => order.id),
      isNot(contains(orderId)),
    );
  });
}
