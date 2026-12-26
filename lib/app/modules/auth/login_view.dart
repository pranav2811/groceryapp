import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/constants.dart';
import '../../../utils/validators.dart';
import '../../components/busy_button.dart';
import 'auth_controller.dart';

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
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        systemOverlayStyle:
            Theme.of(context).brightness == Brightness.light
                ? SystemUiOverlayStyle.dark
                : SystemUiOverlayStyle.light,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _form,
            child: Column(
              children: [
                // The logo has dark lettering, so its panel stays light.
                Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    color: AppColors.logoPanel,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Image.asset(Constants.wordmark),
                ),
                const SizedBox(height: 28),
                Text('Log in or sign up', style: text.headlineMedium),
                const SizedBox(height: 8),
                Text('We will text you a 6-digit code', style: text.bodyMedium),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _phone,
                  autofillHints: const [AutofillHints.telephoneNumberNational],
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Mobile number',
                    prefixText: '${Constants.countryCode} ',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: Validators.phone,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                Obx(
                  () => BusyButton(
                    label: 'Send code',
                    busy: _controller.busy.value,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
