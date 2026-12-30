import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/validators.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/models/bill.dart';
import '../../data/repositories/shop_repository.dart';

class DeliverySettingsView extends StatefulWidget {
  const DeliverySettingsView({super.key, required this.rule});

  final DeliveryRule rule;

  @override
  State<DeliverySettingsView> createState() => _DeliverySettingsViewState();
}

class _DeliverySettingsViewState extends State<DeliverySettingsView> {
  static const _keyboard = TextInputType.numberWithOptions(decimal: true);

  final _form = GlobalKey<FormState>();
  late final _fee = TextEditingController(text: _text(widget.rule.fee));
  late final _freeFrom = TextEditingController(
    // A sensible start for a shop that has not set anything yet.
    text: _text(widget.rule.freeFrom ?? (widget.rule.fee == 0 ? 500 : null)),
  );
  var _busy = false;

  static String _text(double? amount) =>
      amount == null
          ? ''
          : amount == amount.roundToDouble()
          ? '${amount.round()}'
          : amount.toStringAsFixed(2);

  @override
  void dispose() {
    _fee.dispose();
    _freeFrom.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final saved = await guarded(
      () => Get.find<ShopRepository>().saveDelivery(
        DeliveryRule(
          fee: double.parse(_fee.text.trim()),
          freeFrom: double.tryParse(_freeFrom.text.trim()),
        ),
      ),
      failure: 'Could not save the delivery fee. Please try again.',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Delivery fee')),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _fee,
            keyboardType: _keyboard,
            decoration: const InputDecoration(
              labelText: 'Fee per order',
              prefixText: '₹ ',
              helperText: 'Enter 0 to deliver everything free',
            ),
            validator: Validators.amount,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _freeFrom,
            keyboardType: _keyboard,
            decoration: const InputDecoration(
              labelText: 'Free delivery from',
              prefixText: '₹ ',
              helperText: 'Orders of this much or more. Leave empty for never.',
            ),
            validator:
                (v) => (v ?? '').trim().isEmpty ? null : Validators.amount(v),
          ),
          const SizedBox(height: 24),
          BusyButton(label: 'Save', busy: _busy, onPressed: _save),
        ],
      ),
    ),
  );
}
