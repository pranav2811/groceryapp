import 'package:flutter/material.dart';

import '../../utils/formatters.dart';
import '../data/models/bill.dart';

/// The rows of a bill, from the items down to what is to be paid.
class BillSummary extends StatelessWidget {
  const BillSummary(
    this.bill, {
    super.key,
    this.totalLabel = 'To pay',
    this.showDelivery = true,
  });

  final Bill bill;
  final String totalLabel;

  /// False for orders from before there was a delivery fee.
  final bool showDelivery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final hasTax = bill.taxes.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Row(
          hasTax ? 'Item total (before GST)' : 'Item total',
          formatRupees(bill.beforeTax),
        ),
        if (hasTax) ...[
          _Row('CGST', formatRupees(bill.cgst)),
          _Row('SGST', formatRupees(bill.sgst)),
        ],
        if (showDelivery)
          _Row(
            'Delivery fee',
            bill.deliveryFee == 0 ? 'FREE' : formatRupees(bill.deliveryFee),
            valueStyle:
                bill.deliveryFee == 0
                    ? text.titleSmall?.copyWith(color: theme.primaryColor)
                    : null,
          ),
        const Divider(height: 20),
        _Row(
          totalLabel,
          formatRupees(bill.total),
          labelStyle: text.titleMedium,
          valueStyle: text.titleMedium,
        ),
        if (hasTax)
          Text(
            'GST is already included in the product prices.',
            style: text.bodySmall,
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.labelStyle, this.valueStyle});

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final normal = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: labelStyle ?? normal)),
          Text(value, style: valueStyle ?? normal),
        ],
      ),
    );
  }
}
