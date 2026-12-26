import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../utils/validators.dart';
import '../../components/app_image.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/models/product.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../services/image_service.dart';

/// Adds a product to [category], or edits [product].
class ProductFormView extends StatefulWidget {
  const ProductFormView({super.key, required this.category, this.product});

  final String category;
  final Product? product;

  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  final _catalog = Get.find<CatalogRepository>();
  final _form = GlobalKey<FormState>();

  late final _product = widget.product;
  late final _name = TextEditingController(text: _product?.name);
  late final _price = TextEditingController(
    text: _product?.price.toStringAsFixed(2),
  );
  late final _mrp = TextEditingController(
    text: (_product?.mrp ?? 0) > 0 ? _product!.mrp.toStringAsFixed(2) : null,
  );
  late final _weight = TextEditingController(text: _product?.weight);
  late final _description = TextEditingController(text: _product?.description);
  late var _inStock = _product?.inStock ?? true;
  File? _image;
  var _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _price, _mrp, _weight, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() => guarded(() async {
    final image = await Get.find<ImageService>().pick(ImageSource.gallery);
    if (image != null && mounted) setState(() => _image = image);
  }, failure: 'Could not open that image.');

  Future<void> _finish(Future<void> Function() action, String failure) async {
    setState(() => _busy = true);
    final done = await guarded(action, failure: failure);
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await _finish(
      () => _catalog.saveProduct(
        category: widget.category,
        id: _product?.id,
        name: _name.text.trim(),
        price: double.parse(_price.text.trim()),
        mrp: double.tryParse(_mrp.text.trim()) ?? 0,
        weight: _weight.text.trim(),
        description: _description.text.trim(),
        inStock: _inStock,
        image: _image,
      ),
      'Could not save the product. Please try again.',
    );
  }

  Future<void> _delete(Product product) async {
    final confirmed = await confirm(
      title: 'Delete ${product.name}?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    await _finish(
      () => _catalog.deleteProduct(product),
      'Could not delete the product. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final image = _image;
    return Scaffold(
      appBar: AppBar(
        title: Text(product == null ? 'Add product' : 'Edit product'),
        actions: [
          if (product != null)
            IconButton(
              tooltip: 'Delete product',
              onPressed: _busy ? null : () => _delete(product),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              children: [
                SizedBox(
                  height: 180,
                  child:
                      image == null
                          ? AppImage(
                            product?.imageUrl ?? '',
                            fit: BoxFit.contain,
                          )
                          : Image.file(image, fit: BoxFit.contain),
                ),
                TextButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose image'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) => Validators.required(v, 'Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _price,
                  textInputAction: TextInputAction.next,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Price',
                    prefixText: '₹ ',
                  ),
                  validator: Validators.price,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mrp,
                  textInputAction: TextInputAction.next,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'MRP (optional)',
                    helperText: 'Shown crossed out when above the price',
                    prefixText: '₹ ',
                  ),
                  validator:
                      (v) =>
                          (v ?? '').trim().isEmpty ? null : Validators.price(v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _weight,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Size or weight',
                    hintText: '500 g',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('In stock'),
                  value: _inStock,
                  onChanged: (value) => setState(() => _inStock = value),
                ),
                const SizedBox(height: 12),
                BusyButton(label: 'Save', busy: _busy, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
