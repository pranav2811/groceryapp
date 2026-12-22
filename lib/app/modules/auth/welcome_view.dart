import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../routes/app_routes.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            isLight ? Constants.background : Constants.backgroundDark,
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(30, 56, 30, 30),
              child: Column(
                children: [
                      CircleAvatar(
                        radius: 33,
                        backgroundColor: theme.primaryColorDark,
                        child: Image.asset(Constants.logo, width: 40),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Get your groceries delivered to your home',
                        style: theme.textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Fill a cart, or just send a photo of your '
                        'handwritten list.',
                        style: theme.textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: 200,
                        child: FilledButton(
                          onPressed: () => Get.toNamed<void>(Routes.login),
                          child: const Text('Shop now'),
                        ),
                      ),
                    ]
                    .animate(interval: 60.ms)
                    .fade(duration: 300.ms)
                    .slideY(begin: 0.2, curve: Curves.easeOut),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
