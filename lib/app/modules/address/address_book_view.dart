import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/feedback.dart';
import '../../components/message_view.dart';
import '../../data/models/delivery_address.dart';
import '../../services/session_service.dart';
import 'address_card.dart';
import 'address_form_view.dart';

enum _Action { setDefault, edit, delete }

/// Saved addresses. The first one is the default.
class AddressBookView extends StatelessWidget {
  const AddressBookView({super.key});

  void _edit(int index, DeliveryAddress address) =>
      Get.to<bool>(() => AddressFormView(address: address, index: index));

  Future<void> _run(_Action action, int index, DeliveryAddress address) async {
    final session = Get.find<SessionService>();
    switch (action) {
      case _Action.setDefault:
        await guarded(
          () => session.setDefaultAddress(index),
          failure: 'Could not change the default. Please try again.',
        );
      case _Action.edit:
        _edit(index, address);
      case _Action.delete:
        final confirmed = await confirm(
          title: 'Delete this address?',
          message: address.summary,
          action: 'Delete',
        );
        if (!confirmed) return;
        await guarded(
          () => session.deleteAddress(index),
          failure: 'Could not delete the address. Please try again.',
        );
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final addresses =
        Get.find<SessionService>().user.value?.addresses ??
        const <DeliveryAddress>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Saved addresses')),
      floatingActionButton:
          addresses.length < SessionService.maxAddresses
              ? FloatingActionButton.extended(
                onPressed: () => Get.to<bool>(() => const AddressFormView()),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add address'),
              )
              : null,
      body:
          addresses.isEmpty
              ? const MessageView(
                icon: Icons.location_on_outlined,
                text: 'No saved addresses yet',
              )
              : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: addresses.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final address = addresses[i];
                  return AddressCard(
                    address: address,
                    isDefault: i == 0,
                    onTap: () => _edit(i, address),
                    trailing: PopupMenuButton<_Action>(
                      tooltip: 'Address options',
                      onSelected: (action) => _run(action, i, address),
                      itemBuilder:
                          (_) => [
                            if (i > 0)
                              const PopupMenuItem(
                                value: _Action.setDefault,
                                child: Text('Set as default'),
                              ),
                            const PopupMenuItem(
                              value: _Action.edit,
                              child: Text('Edit'),
                            ),
                            const PopupMenuItem(
                              value: _Action.delete,
                              child: Text('Delete'),
                            ),
                          ],
                    ),
                  );
                },
              ),
    );
  });
}
