/// When delivery costs something, set by the shop.
class DeliveryRule {
  const DeliveryRule({this.fee = 0, this.freeFrom});

  final double fee;

  /// Orders of this much or more are delivered free. Null means never.
  final double? freeFrom;

  factory DeliveryRule.fromMap(Map<String, dynamic>? data) => DeliveryRule(
    fee: _amount(data?['deliveryFee']) ?? 0,
    freeFrom: _amount(data?['freeDeliveryFrom']),
  );

  Map<String, dynamic> toMap() => {
    'deliveryFee': fee,
    if (freeFrom case final freeFrom?) 'freeDeliveryFrom': freeFrom,
  };

  static double? _amount(Object? raw) =>
      raw is num && raw >= 0 ? raw.toDouble() : null;

  double feeFor(double itemsTotal) => missingFor(itemsTotal) == 0 ? 0 : fee;

  /// How much more to buy for free delivery. Null when no amount earns it.
  double? missingFor(double itemsTotal) => switch (freeFrom) {
    null => null,
    final from when itemsTotal >= from => 0,
    final from => from - itemsTotal,
  };
}

/// The GST contained in everything sold at one [rate].
class TaxLine {
  const TaxLine({
    required this.rate,
    required this.taxable,
    required this.cgst,
    required this.sgst,
  });

  /// In percent. Half is CGST, half is SGST.
  final double rate;
  final double taxable;
  final double cgst;
  final double sgst;

  static List<TaxLine> parseList(Object? raw) => [
    if (raw is List)
      for (final line in raw)
        if (line case {
          'rate': final num rate,
          'taxable': final num taxable,
          'cgst': final num cgst,
          'sgst': final num sgst,
        })
          TaxLine(
            rate: rate.toDouble(),
            taxable: taxable.toDouble(),
            cgst: cgst.toDouble(),
            sgst: sgst.toDouble(),
          ),
  ];
}

/// What an order costs. Prices include GST, so tax is shown as a part of the
/// items and never added on top. `functions/bill.js` does the same sums.
class Bill {
  const Bill({
    required this.itemsTotal,
    this.taxes = const [],
    this.deliveryFee = 0,
  });

  final double itemsTotal;
  final List<TaxLine> taxes;
  final double deliveryFee;

  double get total => itemsTotal + deliveryFee;
  double get cgst => taxes.fold(0, (sum, tax) => sum + tax.cgst);
  double get sgst => taxes.fold(0, (sum, tax) => sum + tax.sgst);

  /// The items without their GST.
  double get beforeTax => itemsTotal - cgst - sgst;

  factory Bill.of(
    Iterable<({double price, int quantity, double taxRate})> items,
    DeliveryRule delivery,
  ) {
    // In paise, so that the parts always add up.
    final amounts = <double, int>{};
    for (final item in items) {
      final amount = (item.price * 100).round() * item.quantity;
      amounts.update(
        item.taxRate,
        (sum) => sum + amount,
        ifAbsent: () => amount,
      );
    }
    final rates = amounts.keys.where((rate) => rate > 0).toList()..sort();
    final itemsTotal =
        amounts.values.fold(0, (sum, amount) => sum + amount) / 100;
    return Bill(
      itemsTotal: itemsTotal,
      taxes: [for (final rate in rates) _split(rate, amounts[rate]!)],
      deliveryFee: delivery.feeFor(itemsTotal),
    );
  }

  static TaxLine _split(double rate, int amount) {
    final half = (amount * rate / (2 * (100 + rate))).round();
    return TaxLine(
      rate: rate,
      taxable: (amount - 2 * half) / 100,
      cgst: half / 100,
      sgst: half / 100,
    );
  }
}
