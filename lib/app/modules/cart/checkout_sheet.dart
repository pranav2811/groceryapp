import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../../utils/formatters.dart';
import '../../data/models/app_order.dart';
import '../../data/models/delivery_address.dart';
import '../../services/session_service.dart';
import '../address/address_card.dart';
import '../address/address_form_view.dart';

class CheckoutDetails {
  const CheckoutDetails(this.address, this.method);

  final DeliveryAddress address;
  final PaymentMethod method;
}

/// Asks where to deliver and how to pay. [total] is null for photo orders,
/// which are priced later and can be paid online once they are. Returns null when the
/// customer closes the sheet.
Future<CheckoutDetails?> showCheckoutSheet({double? total}) =>
    showModalBottomSheet<CheckoutDetails>(
      context: Get.context!,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CheckoutSheet(total: total),
    );

class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet({required this.total});

  final double? total;

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  final _session = Get.find<SessionService>();
  var _selected = 0;
  var _method = PaymentMethod.cod;

  Future<void> _addAddress() async {
    final added = await Get.to<bool>(() => const AddressFormView());
    if (added != true || !mounted) return;
    setState(() => _selected = _session.user.value!.addresses.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = widget.total;
    final addresses = _session.user.value?.addresses ?? const [];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Deliver to', style: text.titleLarge),
          const SizedBox(height: 12),
          for (final (i, address) in addresses.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AddressCard(
                address: address,
                selected: i == _selected,
                onTap: () => setState(() => _selected = i),
              ),
            ),
          if (addresses.length < SessionService.maxAddresses)
            OutlinedButton.icon(
              onPressed: _addAddress,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add new address'),
            ),
          const SizedBox(height: 20),
          Text('Payment', style: text.titleLarge),
          const SizedBox(height: 12),
          if (total != null && Constants.onlinePayments)
            SegmentedButton<PaymentMethod>(
              segments: [
                for (final method in PaymentMethod.values)
                  ButtonSegment(value: method, label: Text(method.label)),
              ],
              selected: {_method},
              onSelectionChanged:
                  (selection) => setState(() => _method = selection.single),
            )
          else
            Row(
              children: [
                const Icon(Icons.payments_outlined),
                const SizedBox(width: 10),
                Text(PaymentMethod.cod.label, style: text.bodyLarge),
              ],
            ),
          if (total == null) ...[
            const SizedBox(height: 4),
            Text(
              Constants.onlinePayments
                  ? 'The shop works out the total. You can then also pay '
                      'online from your orders.'
                  : 'The shop will work out the total from your list.',
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed:
                addresses.isEmpty
                    ? null
                    : () => Navigator.pop(
                      context,
                      CheckoutDetails(addresses[_selected], _method),
                    ),
            child: Text(
              total == null
                  ? 'Place order'
                  : _method == PaymentMethod.upi
                  ? 'Pay ${formatRupees(total)}'
                  : 'Place order · ${formatRupees(total)}',
            ),
          ),
        ],
      ),
    );
  }
}
