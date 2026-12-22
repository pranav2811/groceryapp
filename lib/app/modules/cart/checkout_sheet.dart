import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../../utils/formatters.dart';
import '../../../utils/validators.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/models/delivery_address.dart';
import '../../services/session_service.dart';

class CheckoutDetails {
  const CheckoutDetails(this.address, this.method);

  final DeliveryAddress address;
  final PaymentMethod method;
}

/// Asks where to deliver and how to pay. [total] is null for photo orders,
/// which are priced later and always paid on delivery. Returns null when the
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
  final _form = GlobalKey<FormState>();

  late final _saved = _session.user.value?.address;
  late var _editing = _saved == null;
  late var _type = _saved?.type ?? AddressType.home;
  var _method = PaymentMethod.cod;
  var _busy = false;

  late final _name = TextEditingController(
    text: _filled(_saved?.name, _session.user.value?.name),
  );
  late final _phone = TextEditingController(
    text: _filled(_saved?.phone, _session.user.value?.phone),
  );
  late final _flat = TextEditingController(text: _saved?.flat);
  late final _area = TextEditingController(text: _saved?.area);
  late final _landmark = TextEditingController(text: _saved?.landmark);

  static String? _filled(String? first, String? second) =>
      (first ?? '').isEmpty ? second : first;

  @override
  void dispose() {
    for (final c in [_name, _phone, _flat, _area, _landmark]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    var address = _saved;
    if (_editing) {
      if (!_form.currentState!.validate()) return;
      final edited = DeliveryAddress(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        flat: _flat.text.trim(),
        area: _area.text.trim(),
        landmark: _landmark.text.trim(),
        type: _type,
      );
      setState(() => _busy = true);
      final saved = await guarded(
        () => _session.saveAddress(edited),
        failure: 'Could not save the address. Please try again.',
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (!saved) return;
      address = edited;
    }
    Navigator.pop(context, CheckoutDetails(address!, _method));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = widget.total;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Deliver to', style: text.titleLarge),
          const SizedBox(height: 12),
          if (_editing) _buildForm() else _buildSaved(_saved!),
          const SizedBox(height: 24),
          Text('Payment', style: text.titleLarge),
          const SizedBox(height: 12),
          if (total != null && Constants.upiEnabled)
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
            Text(PaymentMethod.cod.label, style: text.bodyLarge),
          if (total == null) ...[
            const SizedBox(height: 4),
            Text(
              'The shop will work out the total from your list.',
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: 24),
          BusyButton(
            label:
                total == null
                    ? 'Place order'
                    : _method == PaymentMethod.upi
                    ? 'Pay ${formatRupees(total)}'
                    : 'Place order · ${formatRupees(total)}',
            busy: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildSaved(DeliveryAddress address) => Card(
    child: ListTile(
      leading: const Icon(Icons.location_on_outlined),
      title: Text(address.type.label),
      subtitle: Text('${address.summary}\n${address.name} · ${address.phone}'),
      isThreeLine: true,
      trailing: TextButton(
        onPressed: () => setState(() => _editing = true),
        child: const Text('Change'),
      ),
    ),
  );

  Widget _buildForm() => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final type in AddressType.values)
              ChoiceChip(
                label: Text(type.label),
                selected: _type == type,
                onSelected: (_) => setState(() => _type = type),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _field(_name, 'Name', validator: (v) => Validators.required(v, 'Name')),
        _field(
          _phone,
          'Mobile number',
          validator: Validators.phone,
          keyboardType: TextInputType.phone,
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
        ),
        _field(
          _flat,
          'Flat, house, floor or building',
          validator: (v) => Validators.required(v, 'This'),
        ),
        _field(
          _area,
          'Area, sector or locality',
          validator: (v) => Validators.required(v, 'This'),
        ),
        _field(_landmark, 'Nearby landmark (optional)'),
      ],
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    FormFieldValidator<String>? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter> formatters = const [],
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      inputFormatters: [LengthLimitingTextInputFormatter(120), ...formatters],
      decoration: InputDecoration(labelText: label),
      validator: validator,
    ),
  );
}
