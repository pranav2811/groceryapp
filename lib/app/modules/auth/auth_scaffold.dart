import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/constants.dart';

/// The look shared by the sign-in screens: groceries on green, with the form
/// on a sheet below. The picture gives way when the keyboard opens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget child;

  /// Shown in the top right corner.
  final Widget? action;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: AppColors.headerDeep,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.header, AppColors.headerDeep],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  Expanded(child: _Hero(action: action)),
                  _buildSheet(context),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildSheet(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(_Hero.sheetRadius),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.textTheme.headlineMedium?.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({this.action});

  final Widget? action;

  static const sheetRadius = 28.0;
  static const _logoHeight = 80.0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: top + _logoHeight + 32),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Starts under the logo and runs on behind the corners of the sheet.
          Positioned(
            top: top + _logoHeight + 28,
            left: 0,
            right: 0,
            bottom: -sheetRadius,
            child: Image.asset(
                  Constants.groceries,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  excludeFromSemantics: true,
                )
                .animate()
                .fade(duration: 350.ms)
                .slideY(begin: 0.12, duration: 450.ms, curve: Curves.easeOut),
          ),
          Positioned(
            top: top + 12,
            // Clear of the back button.
            left: 48,
            right: 48,
            child: Image.asset(
              Constants.wordmark,
              height: _logoHeight,
              semanticLabel: Constants.appName,
            ),
          ),
          if (Navigator.canPop(context))
            Positioned(
              top: top + 4,
              left: 4,
              child: const BackButton(color: Colors.white),
            ),
          if (action case final action?)
            Positioned(top: top + 4, right: 8, child: action),
        ],
      ),
    );
  }
}
