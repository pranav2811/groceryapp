import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../../utils/validators.dart';
import '../../components/busy_button.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _controller = Get.find<AuthController>();
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) _controller.sendCode(_phone.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final digits = theme.textTheme.titleMedium?.copyWith(letterSpacing: 0.5);
    return AuthScaffold(
      title: 'Groceries at your door',
      subtitle: 'Log in or sign up with your mobile number',
      child: Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              controller: _phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              keyboardType: TextInputType.phone,
              style: digits,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: InputDecoration(
                hintText: 'Mobile number',
                hintStyle: theme.textTheme.bodyLarge,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🇮🇳  ${Constants.countryCode}', style: digits),
                      const SizedBox(width: 12),
                      Container(
                        width: 1,
                        height: 24,
                        color: theme.dividerColor,
                      ),
                    ],
                  ),
                ),
              ),
              validator: Validators.phone,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            Obx(
              () => BusyButton(
                label: 'Continue',
                busy: _controller.busy.value,
                onPressed: _submit,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'We will text you a 6-digit code',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
