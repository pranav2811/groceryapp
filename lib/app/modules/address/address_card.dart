import 'package:flutter/material.dart';

import '../../data/models/delivery_address.dart';

class AddressCard extends StatelessWidget {
  const AddressCard({
    super.key,
    required this.address,
    required this.onTap,
    this.selected = false,
    this.isDefault = false,
    this.trailing,
  });

  final DeliveryAddress address;
  final VoidCallback onTap;

  /// Outlined and ticked, when choosing between addresses.
  final bool selected;
  final bool isDefault;
  final Widget? trailing;

  static IconData _icon(AddressType type) => switch (type) {
    AddressType.home => Icons.home_rounded,
    AddressType.work => Icons.work_rounded,
    AddressType.hotel => Icons.hotel_rounded,
    AddressType.other => Icons.location_on_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? theme.primaryColor : theme.dividerColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        selected: selected,
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        leading: Icon(_icon(address.type), color: theme.primaryColor),
        title: Text(
          isDefault ? '${address.type.label} · Default' : address.type.label,
          style: text.titleSmall,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${address.summary}\n${address.name} · ${address.phone}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  address.pin == null
                      ? Icons.location_off_outlined
                      : Icons.where_to_vote_rounded,
                  size: 15,
                  color:
                      address.pin == null
                          ? theme.hintColor
                          : theme.primaryColor,
                ),
                const SizedBox(width: 4),
                Text(
                  address.pin == null ? 'No map pin yet' : 'Pinned on the map',
                  style: text.bodySmall?.copyWith(
                    color: address.pin == null ? null : theme.primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing:
            trailing ??
            (selected
                ? Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: theme.primaryColor,
                  ),
                )
                : null),
        onTap: onTap,
      ),
    );
  }
}
