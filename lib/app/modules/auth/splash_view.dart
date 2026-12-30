import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/constants.dart';
import '../../components/message_view.dart';
import '../../services/session_service.dart';

/// Restores the session, then hands over to the right screen.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  var _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_failed) setState(() => _failed = false);
    try {
      await Get.find<SessionService>().openStartScreen();
    } catch (e) {
      debugPrint('Could not restore the session: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return Scaffold(body: MessageView.error(onRetry: _start));
    return Scaffold(
      backgroundColor: AppColors.header,
      body: Center(
        child: const _Brand().animate().fade().slideY(
          duration: 500.ms,
          begin: 0.2,
          curve: Curves.easeOut,
        ),
      ),
    );
  }
}

/// The cart with the shop's full name, its initials picked out.
class _Brand extends StatelessWidget {
  const _Brand();

  static const _initial = TextStyle(color: AppColors.accent);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(Constants.cart, width: 150, excludeFromSemantics: true),
          const SizedBox(height: 24),
          FittedBox(
            child: Text.rich(
              const TextSpan(
                children: [
                  TextSpan(text: 'D', style: _initial),
                  TextSpan(text: 'aya '),
                  TextSpan(text: 'R', style: _initial),
                  TextSpan(text: 'am'),
                ],
              ),
              style: text.headlineMedium?.copyWith(
                fontSize: 46,
                height: 1.1,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            'Grocers Go',
            style: text.headlineMedium?.copyWith(
              fontSize: 26,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            Constants.tagline,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
