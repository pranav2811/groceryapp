import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../utils/validators.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/models/delivery_address.dart';
import '../../services/session_service.dart';
import 'map_picker_view.dart';
import 'pin_preview.dart';

/// Adds an address, or edits the saved one at [index]. Returns true once it
/// is saved.
class AddressFormView extends StatefulWidget {
  const AddressFormView({super.key, this.address, this.index});

  final DeliveryAddress? address;
  final int? index;

  @override
  State<AddressFormView> createState() => _AddressFormViewState();
}

class _AddressFormViewState extends State<AddressFormView> {
  final _session = Get.find<SessionService>();
  final _form = GlobalKey<FormState>();

  late final _initial = widget.address;
  late var _type = _initial?.type ?? AddressType.home;
  late final _name = TextEditingController(
    text: _initial?.name ?? _session.user.value?.name,
  );
  late final _phone = TextEditingController(
    text: _initial?.phone ?? _session.user.value?.phone,
  );
  late final _flat = TextEditingController(text: _initial?.flat);
  late final _area = TextEditingController(text: _initial?.area);
  late final _landmark = TextEditingController(text: _initial?.landmark);
  late var _pin = _initial?.pin;
  var _busy = false;

  /// The last area the map filled in, which a new pin may replace. Text that
  /// the customer typed is left alone.
  String _filledArea = '';

  @override
  void initState() {
    super.initState();
    if (_initial == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickOnMap());
    }
  }

  Future<void> _pickOnMap() async {
    final place = await Get.to<PickedPlace>(() => MapPickerView(initial: _pin));
    if (place == null || !mounted) return;
    setState(() {
      _pin = place.pin;
      final typed = _area.text.trim();
      if (place.area.isNotEmpty && (typed.isEmpty || typed == _filledArea)) {
        _area.text = place.area;
        _filledArea = place.area;
      }
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _flat, _area, _landmark]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final saved = await guarded(
      () => _session.saveAddress(
        DeliveryAddress(
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          flat: _flat.text.trim(),
          area: _area.text.trim(),
          landmark: _landmark.text.trim(),
          type: _type,
          pin: _pin,
        ),
        index: widget.index,
      ),
      failure: 'Could not save the address. Please try again.',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_initial == null ? 'Add address' : 'Edit address'),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PinPreview(pin: _pin, onTap: _pickOnMap),
              const SizedBox(height: 20),
              Text('Save as', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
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
              const SizedBox(height: 16),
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
              const SizedBox(height: 8),
              Text(
                'Who should we call?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _field(
                _name,
                'Name',
                validator: (v) => Validators.required(v, 'Name'),
              ),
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
              const SizedBox(height: 8),
              BusyButton(label: 'Save address', busy: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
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
