import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../routes/app_routes.dart';
import 'auth_scaffold.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: Constants.tagline,
    subtitle: 'Fill a cart, or just send a photo of your handwritten list.',
    child: FilledButton(
      onPressed: () => Get.toNamed<void>(Routes.login),
      child: const Text('Start shopping'),
    ),
  );
}
