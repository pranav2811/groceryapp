import '../../../utils/formatters.dart';
import 'bill.dart';
import 'delivery_address.dart';
import 'product.dart';

enum OrderKind {
  cart('orders'),
  photo('photo_orders');

  const OrderKind(this.collection);
  final String collection;
}

enum PaymentMethod {
  cod('Cash on delivery'),

  /// UPI, cards and whatever else the Razorpay checkout offers.
  upi('Online payment');

  const PaymentMethod(this.label);
  final String label;
}

enum OrderStatus {
  awaitingPayment('awaiting_payment', 'Awaiting payment'),
  pending('pending', 'Placed'),
  confirmed('confirmed', 'Confirmed'),
  outForDelivery('out_for_delivery', 'Out for delivery'),
  delivered('delivered', 'Delivered'),
  rejected('rejected', 'Rejected'),
  cancelled('cancelled', 'Cancelled');

  const OrderStatus(this.value, this.label);

  /// Value stored in Firestore.
  final String value;
  final String label;

  static OrderStatus parse(Object? raw) => values.firstWhere(
    (s) => s.value == raw,
    orElse: () => OrderStatus.pending,
  );

  bool get customerCanCancel => this == pending || this == awaitingPayment;

  /// Statuses an admin can move the order to from here.
  List<OrderStatus> get nextForAdmin => switch (this) {
    awaitingPayment => const [rejected],
    pending => const [confirmed, rejected],
    confirmed => const [outForDelivery, rejected],
    outForDelivery => const [delivered, rejected],
    delivered || rejected || cancelled => const [],
  };
}

class OrderItem {
  const OrderItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.imageUrl = '',
    this.category = '',
    this.productId = '',
  });

  final String name;
  final double price;
  final int quantity;

  /// Saved only by the first version of the app. Newer orders store
  /// [category] and [productId], which lead to the product's current image.
  final String imageUrl;
  final String category;
  final String productId;

  double get total => price * quantity;

  factory OrderItem.fromMap(Map<dynamic, dynamic> data) => OrderItem(
    name: (data['name'] ?? 'Item').toString(),
    price: Product.parsePrice(data['price']),
    quantity: int.tryParse('${data['quantity'] ?? 1}') ?? 1,
    imageUrl: (data['image'] ?? '').toString(),
    category: (data['category'] ?? '').toString(),
    productId: (data['productId'] ?? '').toString(),
  );
}

/// A cart order or a photo order; [kind] says which.
class AppOrder {
  const AppOrder({
    required this.id,
    required this.kind,
    required this.status,
    required this.paymentMethod,
    required this.isPaid,
    this.customerName = '',
    this.items = const [],
    this.address,
    this.createdAt,
    this.imageUrl = '',
    this.listText,
    this.total,
    this.deliveryFee,
    this.taxes = const [],
    this.paidAmount,
  });

  final String id;
  final OrderKind kind;
  final OrderStatus status;
  final PaymentMethod paymentMethod;
  final bool isPaid;
  final String customerName;
  final List<OrderItem> items;
  final DeliveryAddress? address;
  final DateTime? createdAt;
  final String imageUrl;

  /// The text of the photographed list. Null until the shop has read it.
  final String? listText;

  /// Null for photo orders until the shop has entered the bill.
  final double? total;

  /// Part of [total]. Null for orders from before there was a fee.
  final double? deliveryFee;

  /// The GST in [total]. Empty for photo orders, which are not itemised.
  final List<TaxLine> taxes;

  Bill? get bill => switch (total) {
    null => null,
    final total => Bill(
      itemsTotal: total - (deliveryFee ?? 0),
      taxes: taxes,
      deliveryFee: deliveryFee ?? 0,
    ),
  };

  /// What was paid online. Null for cash.
  final double? paidAmount;

  /// Any open order with a total, whichever way of paying was chosen first.
  bool get canPayOnline =>
      !isPaid && status.nextForAdmin.isNotEmpty && (total ?? 0) >= 1;

  String get paymentSummary {
    final label = paymentMethod.label;
    if (!isPaid) return '$label · Not paid yet';
    final (total, paid) = (this.total, paidAmount);
    if (total == null || paid == null || (total - paid).abs() < 0.01) {
      return '$label · Paid';
    }
    return '$label · Paid ${formatRupees(paid)} of ${formatRupees(total)}';
  }

  /// One entry per item of [listText].
  List<String> get listLines => [
    for (final line in (listText ?? '').split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  factory AppOrder.fromMap(
    OrderKind kind,
    String id,
    Map<String, dynamic> data, {
    DateTime? createdAt,
  }) {
    // Orders placed by the first version of the app used `products`.
    final rawItems = data['items'] ?? data['products'];
    final items = [
      if (rawItems is List)
        for (final item in rawItems)
          if (item is Map) OrderItem.fromMap(item),
    ];
    final address = DeliveryAddress.tryParse(data['address']);
    return AppOrder(
      id: id,
      kind: kind,
      status: OrderStatus.parse(data['status']),
      paymentMethod:
          data['paymentMethod'] == 'upi'
              ? PaymentMethod.upi
              : PaymentMethod.cod,
      isPaid: data['paymentStatus'] == 'paid',
      customerName: (data['userName'] ?? address?.name ?? '').toString(),
      items: items,
      address: address,
      createdAt: createdAt,
      imageUrl: (data['imageUrl'] ?? '').toString(),
      listText: switch (data['listText']) {
        final String text => text,
        _ => null,
      },
      total:
          data['total'] != null
              ? Product.parsePrice(data['total'])
              : kind == OrderKind.cart
              ? items.fold<double>(0, (sum, item) => sum + item.total)
              : null,
      deliveryFee: switch (data['deliveryFee']) {
        final num fee => fee.toDouble(),
        _ => null,
      },
      taxes: TaxLine.parseList(data['taxes']),
      paidAmount: switch (data['paidAmount']) {
        final num paid => paid.toDouble(),
        _ => null,
      },
    );
  }
}
