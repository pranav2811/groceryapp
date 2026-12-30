import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/models/app_order.dart';
import '../../data/models/bill.dart';
import '../../data/repositories/order_repository.dart';
import '../../services/shop_service.dart';

/// The photo of a list next to its text, for the admin to check and correct,
/// and the price of the items, which they add up themselves.
/// Reads the photo first if nobody has yet.
class ListTextView extends StatefulWidget {
  const ListTextView({super.key, required this.order});

  final AppOrder order;

  @override
  State<ListTextView> createState() => _ListTextViewState();
}

class _ListTextViewState extends State<ListTextView> {
  static final _amount = RegExp(r'^\d{0,6}(\.\d{0,2})?$');

  final _orders = Get.find<OrderRepository>();
  final _shop = Get.find<ShopService>();
  late final _text = TextEditingController(text: widget.order.listText);
  late final _total = TextEditingController(text: _initialTotal);
  late var _wasRead = widget.order.listText != null;
  var _reading = false;
  var _saving = false;

  String get _initialTotal => switch (widget.order.bill?.itemsTotal) {
    final total? => formatRupees(total).substring(1),
    null => '',
  };

  /// Null while no amount is entered. The usual delivery fee comes on top.
  Bill? get _bill {
    final itemsTotal = double.tryParse(_total.text.trim());
    if (itemsTotal == null || itemsTotal <= 0) return null;
    final rule = _shop.delivery.value ?? const DeliveryRule();
    return Bill(itemsTotal: itemsTotal, deliveryFee: rule.feeFor(itemsTotal));
  }

  @override
  void initState() {
    super.initState();
    if (!_wasRead) {
      _reading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _read());
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _total.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    setState(() => _reading = true);
    var found = '';
    final done = await guarded(
      () async => found = await _orders.readList(widget.order),
      failure: 'Could not read the photo. Try again, or type the list.',
    );
    if (!mounted) return;
    setState(() {
      _reading = false;
      _wasRead = _wasRead || done;
      if (done) _text.text = found;
    });
    if (done && found.isEmpty) {
      showMessage('No text found in this photo. You can type the list.');
    }
  }

  Future<void> _save() async {
    final bill = _bill;
    if (_total.text.trim().isNotEmpty && bill == null) {
      showError('Enter a total above 0, or leave it empty.');
      return;
    }
    setState(() => _saving = true);
    final saved = await guarded(
      () => _orders.saveList(widget.order, _text.text.trim(), bill: bill),
      failure: 'Could not save the list. Please try again.',
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) Navigator.pop(context);
  }

  void _copy() {
    unawaited(Clipboard.setData(ClipboardData(text: _text.text)));
    showMessage('List copied');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping list'),
        actions: [
          IconButton(
            tooltip: 'Copy',
            onPressed: _reading ? null : _copy,
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: Colors.black,
                    child: InteractiveViewer(
                      maxScale: 6,
                      child: AppImage(
                        widget.order.imageUrl,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _reading ? _buildReading(theme) : _buildField()),
              const SizedBox(height: 12),
              if (!_wasRead && !_reading) ...[
                OutlinedButton(
                  onPressed: _saving ? null : _read,
                  child: const Text('Try reading again'),
                ),
                const SizedBox(height: 8),
              ],
              ListenableBuilder(
                listenable: _total,
                builder: (_, _) => _buildTotal(theme),
              ),
              const SizedBox(height: 12),
              BusyButton(
                label: 'Save',
                busy: _saving,
                onPressed: _reading ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotal(ThemeData theme) => TextField(
    controller: _total,
    enabled: !_reading && !widget.order.isPaid,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    style: theme.textTheme.titleMedium,
    inputFormatters: [
      // Up to six digits, and paise.
      TextInputFormatter.withFunction(
        (before, now) => _amount.hasMatch(now.text) ? now : before,
      ),
    ],
    decoration: InputDecoration(
      labelText: 'Items total',
      prefixText: '₹ ',
      helperText:
          widget.order.isPaid
              ? 'Already paid, so this cannot change.'
              : switch (_bill) {
                null => 'The delivery fee is added for you.',
                final bill =>
                  '${bill.deliveryFee == 0 ? 'Free delivery' : '+ ${formatRupees(bill.deliveryFee)} delivery'}'
                      ' · Customer pays ${formatRupees(bill.total)}',
              },
    ),
  );

  Widget _buildReading(ThemeData theme) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 12),
        Text('Reading the list…', style: theme.textTheme.bodyMedium),
      ],
    ),
  );

  Widget _buildField() => TextField(
    controller: _text,
    expands: true,
    maxLines: null,
    keyboardType: TextInputType.multiline,
    textCapitalization: TextCapitalization.sentences,
    textAlignVertical: TextAlignVertical.top,
    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      height: 1.6,
    ),
    inputFormatters: [LengthLimitingTextInputFormatter(5000)],
    decoration: const InputDecoration(hintText: 'One item per line'),
  );
}
