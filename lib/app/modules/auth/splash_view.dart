import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';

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
    final theme = Theme.of(context);
    if (_failed) return Scaffold(body: MessageView.error(onRetry: _start));
    return Scaffold(
      backgroundColor: theme.primaryColorLight,
      body: Center(
        child: CircleAvatar(
          radius: 55,
          backgroundColor: theme.primaryColorDark,
          child: Image.asset(Constants.logo, width: 67),
        ).animate().fade().slideY(
          duration: 500.ms,
          begin: 0.5,
          curve: Curves.easeOut,
        ),
      ),
    );
  }
}
