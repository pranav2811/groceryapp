import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../config/theme/app_theme.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/repositories/order_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/image_service.dart';
import '../../services/session_service.dart';
import '../cart/checkout_sheet.dart';

/// Order by sending a photo of a handwritten shopping list.
class PhotoOrderView extends StatefulWidget {
  const PhotoOrderView({super.key});

  @override
  State<PhotoOrderView> createState() => _PhotoOrderViewState();
}

class _PhotoOrderViewState extends State<PhotoOrderView> {
  final _images = Get.find<ImageService>();
  File? _photo;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _recoverLostPhoto();
  }

  Future<void> _recoverLostPhoto() async {
    try {
      final photo = await _images.recoverLost();
      if (photo != null && mounted) setState(() => _photo = photo);
    } catch (e) {
      debugPrint('Could not recover a lost photo: $e');
    }
  }

  Future<void> _pick(ImageSource source) => guarded(() async {
    final photo = await _images.pick(source, crop: true);
    if (photo != null && mounted) setState(() => _photo = photo);
  }, failure: 'Could not get the photo. Check the app permissions.');

  Future<void> _placeOrder() async {
    final details = await showCheckoutSheet();
    if (details == null || !mounted) return;
    setState(() => _busy = true);
    final placed = await guarded(
      () => Get.find<OrderRepository>().placePhotoOrder(
        user: Get.find<SessionService>().user.value!,
        photo: _photo!,
        address: details.address,
      ),
      failure: 'Could not place your order. Please try again.',
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (placed) _photo = null;
    });
    if (placed) {
      showMessage('Order placed. Find it under Photo orders.');
      unawaited(Get.toNamed<void>(Routes.orders));
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text('Order by photo')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: photo == null ? _buildIntro(context) : _buildPreview(photo),
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        child: Column(
          children: [
            const CircleAvatar(
              radius: 64,
              backgroundColor: AppColors.accent,
              child: Icon(
                Icons.receipt_long_rounded,
                size: 60,
                color: AppColors.onAccent,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Send us your shopping list',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Take a clear photo of your handwritten list and we will pack '
              'it for you.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => _pick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Take a photo'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose from gallery'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(File photo) => Column(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.file(photo, fit: BoxFit.contain),
        ),
      ),
      const SizedBox(height: 16),
      BusyButton(label: 'Continue', busy: _busy, onPressed: _placeOrder),
      TextButton(
        onPressed: _busy ? null : () => setState(() => _photo = null),
        child: const Text('Use a different photo'),
      ),
    ],
  );
}
