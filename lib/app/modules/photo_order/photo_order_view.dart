import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/constants.dart';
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
  final _orders = Get.find<OrderRepository>();
  File? _photo;

  /// Kept until the order is placed, so that a retry cannot order twice.
  late var _orderId = _orders.newOrderId();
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
      () => _orders.placePhotoOrder(
        orderId: _orderId,
        user: Get.find<SessionService>().user.value!,
        photo: _photo!,
        address: details.address,
      ),
      failure: 'Could not place your order. Please try again.',
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (placed) {
        _photo = null;
        _orderId = _orders.newOrderId();
      }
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: photo == null ? _buildIntro(context) : _buildPreview(photo),
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.receipt_long_rounded,
                  size: 56,
                  color: AppColors.onAccent,
                ),
                const SizedBox(height: 16),
                Text(
                  'Skip the searching.\nJust send your list.',
                  style: text.headlineMedium?.copyWith(
                    color: AppColors.onAccent,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.onAccent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Take a photo'),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onAccent,
                    ),
                    onPressed: () => _pick(ImageSource.gallery),
                    child: const Text('Choose from gallery'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('How it works', style: text.titleLarge),
          const SizedBox(height: 12),
          const _Step(
            icon: Icons.edit_note_rounded,
            title: 'Write your list and snap it',
            subtitle: 'Any paper will do, as long as we can read it.',
            tint: 0,
          ),
          const _Step(
            icon: Icons.shopping_basket_rounded,
            title: 'We pack your order',
            subtitle: 'The shop finds each item and works out the total.',
            tint: 3,
          ),
          const _Step(
            icon: Icons.payments_rounded,
            title:
                Constants.onlinePayments
                    ? 'Pay online or on delivery'
                    : 'Pay on delivery',
            subtitle: 'Follow it under Your orders until it arrives.',
            tint: 2,
          ),
        ],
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

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Index of the icon's background colour.
  final int tint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.tint(tint),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.onTint),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                Text(subtitle, style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
