import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../config/theme/app_theme.dart';
import '../../data/models/delivery_address.dart';
import 'map_style.dart';

/// Shows the chosen pin on the address form, or invites the customer to set
/// one.
class PinPreview extends StatelessWidget {
  const PinPreview({super.key, required this.pin, required this.onTap});

  final MapPin? pin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => switch (pin) {
    final pin? => _buildMap(context, pin),
    null => _buildInvitation(context),
  };

  Widget _buildInvitation(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(
                Icons.add_location_alt_rounded,
                size: 36,
                color: AppColors.onAccent,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pin your door on the map',
                      style: text.titleMedium?.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                    Text(
                      'It helps us find you without a phone call.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.onAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMap(BuildContext context, MapPin pin) {
    final theme = Theme.of(context);
    final target = LatLng(pin.lat, pin.lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 160,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: GoogleMap(
                // The camera is only read once, so start over for a new pin.
                key: ValueKey(pin),
                initialCameraPosition: CameraPosition(target: target, zoom: 16),
                style:
                    theme.brightness == Brightness.dark ? darkMapStyle : null,
                liteModeEnabled: theme.platform == TargetPlatform.android,
                mapToolbarEnabled: false,
                zoomControlsEnabled: false,
                myLocationButtonEnabled: false,
                markers: {
                  Marker(markerId: const MarkerId('pin'), position: target),
                },
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Move pin',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.primaryColor,
                    ),
                  ),
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: Semantics(
                button: true,
                label: 'Move the pin',
                child: InkWell(onTap: onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
