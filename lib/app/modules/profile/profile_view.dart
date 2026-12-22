import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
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
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const _ProfileHeader(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Obx(() {
                  final address =
                      Get.find<SessionService>().user.value?.address;
                  return Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.receipt_long_rounded,
                            color: theme.primaryColor,
                          ),
                          title: const Text('Your orders'),
                          subtitle: const Text('Track, cancel or order again'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Get.toNamed<void>(Routes.orders),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.location_on_rounded,
                            color: theme.primaryColor,
                          ),
                          title: const Text('Saved addresses'),
                          subtitle: Text(
                            address == null
                                ? 'Add where to deliver'
                                : '${address.type.label} · ${address.summary}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Get.toNamed<void>(Routes.addresses),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                const Card(
                  child: Column(
                    children: [
                      DarkModeTile(),
                      Divider(height: 1),
                      SignOutTile(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(
      color: Colors.white.withValues(alpha: 0.85),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.header, AppColors.headerDeep],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 8, 24),
            child: Obx(() {
              final user = Get.find<SessionService>().user.value;
              if (user == null) return const SizedBox(height: 64);
              return Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.accent,
                    child: Text(
                      user.name.isEmpty
                          ? '?'
                          : user.name.characters.first.toUpperCase(),
                      style: text.headlineMedium?.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: text.titleLarge?.copyWith(color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${Constants.countryCode} ${user.phone}',
                          style: muted,
                        ),
                        Text(
                          user.email,
                          style: muted,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit profile',
                    icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    onPressed:
                        () => Get.to<void>(
                          () => const ProfileFormView(isNew: false),
                        ),
                  ),
                ],
              );
            }),
          ),
        ),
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
    leading: const Icon(Icons.logout_rounded),
    title: const Text('Sign out'),
    onTap: _signOut,
  );
}
