import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../components/app_image.dart';
import '../../components/feedback.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../data/repositories/offer_repository.dart';
import '../../services/image_service.dart';

/// Banners for the home screen carousel.
class OffersView extends StatefulWidget {
  const OffersView({super.key});

  @override
  State<OffersView> createState() => _OffersViewState();
}

class _OffersViewState extends State<OffersView> {
  final _offers = Get.find<OfferRepository>();
  var _busy = false;

  Future<void> _add() async {
    setState(() => _busy = true);
    await guarded(() async {
      final image = await Get.find<ImageService>().pick(ImageSource.gallery);
      if (image != null) await _offers.add(image);
    }, failure: 'Could not upload the banner. Please try again.');
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete(Offer offer) async {
    final confirmed = await confirm(
      title: 'Delete this banner?',
      message: 'It disappears from the home screen right away.',
      action: 'Delete',
    );
    if (!confirmed) return;
    await guarded(
      () => _offers.delete(offer),
      failure: 'Could not delete the banner. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Offers')),
    floatingActionButton: FloatingActionButton.extended(
      heroTag: 'add-offer',
      onPressed: _busy ? null : _add,
      icon: const Icon(Icons.add_photo_alternate_outlined),
      label: Text(_busy ? 'Uploading…' : 'Banner'),
    ),
    body: StreamView<List<Offer>>(
      create: _offers.watch,
      builder:
          (offers) =>
              offers.isEmpty
                  ? const MessageView(
                    icon: Icons.local_offer_outlined,
                    text:
                        'No banners yet. Wide images work best, about twice '
                        'as wide as they are tall.',
                  )
                  : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: offers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder:
                        (_, i) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: AspectRatio(
                                aspectRatio: 342 / 158,
                                child: AppImage(
                                  offers[i].imageUrl,
                                  width: double.infinity,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: IconButton.filledTonal(
                                tooltip: 'Delete banner',
                                onPressed: () => _delete(offers[i]),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ),
                          ],
                        ),
                  ),
    ),
  );
}
