import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../components/feedback.dart';
import '../../routes/app_routes.dart';
import '../../services/session_service.dart';
import '../../services/theme_service.dart';
import '../auth/profile_form_view.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Obx(() {
            final user = Get.find<SessionService>().user.value;
            if (user == null) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.primaryColor,
                  child: Text(
                    user.name.isEmpty
                        ? '?'
                        : user.name.characters.first.toUpperCase(),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
                title: Text(user.name),
                subtitle: Text(
                  '${Constants.countryCode} ${user.phone}\n${user.email}',
                ),
                trailing: IconButton(
                  tooltip: 'Edit profile',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed:
                      () => Get.to<void>(
                        () => const ProfileFormView(isNew: false),
                      ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.shopping_bag_outlined),
            title: const Text('Your orders'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Get.toNamed<void>(Routes.orders),
          ),
          const DarkModeTile(),
          const SignOutTile(),
        ],
      ),
    );
  }
}

class DarkModeTile extends StatelessWidget {
  const DarkModeTile({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<ThemeService>();
    return Obx(
      () => SwitchListTile(
        secondary: const Icon(Icons.dark_mode_outlined),
        title: const Text('Dark mode'),
        value: service.isDark.value,
        onChanged: service.setDark,
      ),
    );
  }
}

class SignOutTile extends StatelessWidget {
  const SignOutTile({super.key});

  Future<void> _signOut() async {
    final confirmed = await confirm(
      title: 'Sign out?',
      message: 'Your cart will be emptied.',
      action: 'Sign out',
    );
    if (confirmed) {
      await guarded(
        Get.find<SessionService>().signOut,
        failure: 'Could not sign out. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.logout),
    title: const Text('Sign out'),
    onTap: _signOut,
  );
}
