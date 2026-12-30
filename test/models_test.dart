import 'package:flutter_test/flutter_test.dart';
import 'package:groceryapp/app/data/models/app_order.dart';
import 'package:groceryapp/app/data/models/app_user.dart';
import 'package:groceryapp/app/data/models/bill.dart';
import 'package:groceryapp/app/data/models/day_summary.dart';
import 'package:groceryapp/app/data/models/delivery_address.dart';
import 'package:groceryapp/app/data/models/product.dart';

void main() {
  group('Product', () {
    test('parses prices in every stored format', () {
      expect(Product.parsePrice(49), 49);
      expect(Product.parsePrice('₹1,249.50'), 1249.5);
      expect(Product.parsePrice('Rs. 99'), 99);
      expect(Product.parsePrice(null), 0);
      expect(Product.parsePrice('free'), 0);
    });

    test('reads imported documents with capitalised fields', () {
      final p = Product.fromMap('Dairy', 'x', {
        'Name': 'Milk',
        'Description': 'Fresh',
        'price': '₹30',
      });
      expect(p.name, 'Milk');
      expect(p.description, 'Fresh');
      expect(p.price, 30);
      expect(p.inStock, isTrue);
      expect(p.key, 'Dairy/x');
    });

    test('skips the disclaimer image and anything that is not a URL', () {
      List<String> images(Map<String, dynamic> data) =>
          Product.fromMap('c', 'i', data).imageUrls;
      expect(
        images({
          'imageUrls': ['https://a/1', 'https://a/2'],
        }),
        ['https://a/2'],
      );
      expect(
        images({
          'imageUrls': ['https://a/1'],
        }),
        ['https://a/1'],
      );
      expect(images({'imageUrl': 'https://a/3'}), ['https://a/3']);
      expect(
        images({
          'imageUrls': ['', 'nope'],
        }),
        isEmpty,
      );
    });
  });

  group('DeliveryAddress', () {
    const address = DeliveryAddress(
      name: 'Asha',
      phone: '9876543210',
      flat: '12B',
      area: 'Sector 62',
      landmark: 'metro',
      type: AddressType.work,
    );

    test('round-trips', () {
      final copy = DeliveryAddress.tryParse(address.toMap())!;
      expect(copy.toMap(), address.toMap());
      expect(copy.summary, '12B, Sector 62, near metro');
    });

    test('reads the nested shape of early orders', () {
      final copy = DeliveryAddress.tryParse({
        'address': address.toMap(),
        'paymentMethod': 'cod',
      });
      expect(copy?.flat, '12B');
    });

    test('keeps a map pin and ignores a broken one', () {
      final pinned =
          DeliveryAddress.tryParse({
            ...address.toMap(),
            'lat': 28.5672,
            'lng': 77,
          })!;
      expect(pinned.pin, const MapPin(28.5672, 77));
      expect(DeliveryAddress.tryParse(pinned.toMap())!.pin, pinned.pin);
      expect(address.toMap().containsKey('lat'), isFalse);
      final broken = {...address.toMap(), 'lat': 128.0, 'lng': 77.0};
      expect(DeliveryAddress.tryParse(broken)!.pin, isNull);
    });

    test('directions go to the pin, or to the text without one', () {
      expect(
        directionsUri(address).queryParameters['destination'],
        '12B, Sector 62',
      );
      final pinned =
          DeliveryAddress.tryParse({
            ...address.toMap(),
            'lat': 28.5,
            'lng': 77.25,
          })!;
      expect(directionsUri(pinned).queryParameters, {
        'api': '1',
        'destination': '28.5,77.25',
      });
    });

    test('area names skip blanks, repeats and plus codes', () {
      expect(
        joinArea(['HXJG+3V', null, 'Sector 37', 'Noida', 'Noida', '201303']),
        'Sector 37, Noida, 201303',
      );
      expect(joinArea(['Unnamed Road', '']), '');
    });

    test('does not say near twice', () {
      final copy =
          DeliveryAddress.tryParse({
            ...address.toMap(),
            'nearbyLandmark': 'Near the hospital',
          })!;
      expect(copy.summary, '12B, Sector 62, Near the hospital');
    });

    test('profiles hold a list, or a single address if older', () {
      final older = AppUser.fromMap('u', {'address': address.toMap()});
      expect(older.addresses, hasLength(1));
      final newer = AppUser.fromMap('u', {
        'address': address.toMap(),
        'addresses': [
          {...address.toMap(), 'flatHouseFloorBuilding': '7A'},
          address.toMap(),
        ],
      });
      expect(newer.addresses, hasLength(2));
      expect(newer.address?.flat, '7A');
      final emptied = AppUser.fromMap('u', {
        'address': address.toMap(),
        'addresses': <Object>[],
      });
      expect(emptied.address, isNull);
      expect(AppUser.fromMap('u', {}).address, isNull);
    });

    test('is null when there is nothing usable', () {
      expect(DeliveryAddress.tryParse(null), isNull);
      expect(DeliveryAddress.tryParse(<String, dynamic>{}), isNull);
    });
  });

  group('Bill', () {
    const rule = DeliveryRule(fee: 30, freeFrom: 500);

    // The same case as in functions/test/bill.test.js.
    test('takes GST out of the price and adds delivery', () {
      final bill = Bill.of([
        (price: 120, quantity: 1, taxRate: 5),
        (price: 60, quantity: 2, taxRate: 0),
        (price: 118, quantity: 1, taxRate: 18),
      ], rule);
      expect(bill.taxes.map((t) => [t.rate, t.taxable, t.cgst, t.sgst]), [
        [5, 114.28, 2.86, 2.86],
        [18, 100, 9, 9],
      ]);
      expect(bill.itemsTotal, 358);
      expect(bill.total, 388);
      expect(bill.beforeTax, closeTo(334.28, 0.001));
    });

    test('delivery is free from the threshold on', () {
      expect(rule.feeFor(499.99), 30);
      expect(rule.feeFor(500), 0);
      expect(rule.missingFor(480), 20);
      expect(rule.missingFor(800), 0);
      expect(const DeliveryRule(fee: 30).feeFor(9000), 30);
      expect(const DeliveryRule(fee: 30).missingFor(10), isNull);
    });

    test('delivery costs nothing until the shop sets it', () {
      expect(DeliveryRule.fromMap(null).feeFor(10), 0);
      expect(DeliveryRule.fromMap({'deliveryFee': '30'}).fee, 0);
      expect(DeliveryRule.fromMap(rule.toMap()).toMap(), rule.toMap());
    });

    test('orders keep the bill they were placed with', () {
      final order = AppOrder.fromMap(OrderKind.cart, 'o', {
        'total': 150,
        'deliveryFee': 30,
        'taxes': [
          {'rate': 5, 'taxable': 114.28, 'cgst': 2.86, 'sgst': 2.86},
          'broken',
        ],
      });
      expect(order.bill?.itemsTotal, 120);
      expect(order.bill?.cgst, 2.86);
      expect(order.bill?.total, 150);
      expect(AppOrder.fromMap(OrderKind.photo, 'o', {}).bill, isNull);
    });
  });

  test('a day counts only what was really ordered on it', () {
    final now = DateTime(2026, 3, 5, 18);
    AppOrder order(DateTime? at, double? total, OrderStatus status) => AppOrder(
      id: 'o',
      kind: OrderKind.cart,
      status: status,
      paymentMethod: PaymentMethod.cod,
      isPaid: false,
      createdAt: at,
      total: total,
    );
    final day = DaySummary.of([
      order(DateTime(2026, 3, 5, 9), 200, OrderStatus.pending),
      order(DateTime(2026, 3, 5, 10), 100, OrderStatus.delivered),
      order(DateTime(2026, 3, 5, 11), null, OrderStatus.pending),
      order(DateTime(2026, 3, 5, 12), 900, OrderStatus.cancelled),
      order(DateTime(2026, 3, 5, 12), 900, OrderStatus.awaitingPayment),
      order(DateTime(2026, 3, 4, 23), 900, OrderStatus.delivered),
      order(null, 900, OrderStatus.pending),
    ], now);
    expect(day.orders, 3);
    expect(day.sales, 300);
  });

  group('AppOrder', () {
    test('reads orders from the first version of the app', () {
      final order = AppOrder.fromMap(OrderKind.cart, 'o1', {
        'products': [
          {'name': 'Milk', 'price': 30.0, 'quantity': 2},
          {'name': 'Bread', 'price': '₹40', 'quantity': 1},
        ],
        'payment_status': 'pending',
      });
      expect(order.items, hasLength(2));
      expect(order.total, 100);
      expect(order.status, OrderStatus.pending);
      expect(order.isPaid, isFalse);
    });

    test('items lead to an image in both order formats', () {
      final items =
          AppOrder.fromMap(OrderKind.cart, 'o3', {
            'items': [
              {'name': 'Milk', 'price': 30, 'image': 'https://a/milk.jpg'},
              {
                'name': 'Tea',
                'price': 9,
                'category': 'Drinks',
                'productId': 't',
              },
            ],
          }).items;
      expect(items.first.imageUrl, 'https://a/milk.jpg');
      expect(items.last.imageUrl, isEmpty);
      expect(items.last.category, 'Drinks');
      expect(items.last.productId, 't');
    });

    test('the text of a photographed list becomes lines', () {
      AppOrder order(Object? text) =>
          AppOrder.fromMap(OrderKind.photo, 'p', {'listText': text});
      expect(order(' 2 kg aloo \n\nआलू\n').listLines, ['2 kg aloo', 'आलू']);
      expect(order(null).listText, isNull);
      expect(order('').listText, '');
      expect(order('').listLines, isEmpty);
    });

    test('photo orders show the bill the shop entered', () {
      final order = AppOrder.fromMap(OrderKind.photo, 'p', {'total': 348.5});
      expect(order.total, 348.5);
    });

    test('open orders with a total can be paid online', () {
      AppOrder order(Map<String, Object?> data) =>
          AppOrder.fromMap(OrderKind.photo, 'p', data);
      expect(order({'total': 348}).canPayOnline, isTrue);
      expect(order({}).canPayOnline, isFalse);
      expect(order({'total': 0.5}).canPayOnline, isFalse);
      expect(
        order({'total': 348, 'paymentStatus': 'paid'}).canPayOnline,
        isFalse,
      );
      expect(
        order({'total': 348, 'status': 'cancelled'}).canPayOnline,
        isFalse,
      );
    });

    test('says so when the total changed after payment', () {
      String summary(Map<String, Object?> data) =>
          AppOrder.fromMap(OrderKind.photo, 'p', {
            'total': 348,
            'paymentMethod': 'upi',
            ...data,
          }).paymentSummary;
      expect(summary({}), 'Online payment · Not paid yet');
      expect(
        summary({'paymentStatus': 'paid', 'paidAmount': 348}),
        'Online payment · Paid',
      );
      expect(
        summary({'paymentStatus': 'paid', 'paidAmount': 300}),
        'Online payment · Paid ₹300 of ₹348',
      );
    });

    test('photo orders have no total', () {
      final order = AppOrder.fromMap(OrderKind.photo, 'o2', {
        'status': 'out_for_delivery',
        'imageUrl': 'https://a/list.jpg',
      });
      expect(order.total, isNull);
      expect(order.status, OrderStatus.outForDelivery);
    });

    test('finished orders cannot be moved or cancelled', () {
      for (final status in [
        OrderStatus.delivered,
        OrderStatus.rejected,
        OrderStatus.cancelled,
      ]) {
        expect(status.nextForAdmin, isEmpty);
        expect(status.customerCanCancel, isFalse);
      }
    });
  });
}
