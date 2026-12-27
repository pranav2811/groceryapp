import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../components/busy_button.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';
import 'code_field.dart';

class OtpView extends StatefulWidget {
  const OtpView({super.key});

  @override
  State<OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<OtpView> {
  static const _length = 6;
  static const _resendDelay = 30;

  final _controller = Get.find<AuthController>();
  final _code = TextEditingController();
  Timer? _timer;
  var _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _resendDelay;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  void _resend() {
    setState(_startTimer);
    _controller.sendCode(_controller.phone.value, resend: true);
  }

  void _verify() => _controller.verifyCode(_code.text);

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Enter the code',
    subtitle: 'Sent to ${Constants.countryCode} ${_controller.phone.value}',
    child: Column(
      children: [
        CodeField(
          controller: _code,
          length: _length,
          onChanged: (value) {
            setState(() {});
            if (value.length == _length) _verify();
          },
        ),
        const SizedBox(height: 20),
        Obx(
          () => BusyButton(
            label: 'Verify',
            busy: _controller.busy.value,
            onPressed: _code.text.length == _length ? _verify : null,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Change number'),
            ),
            TextButton(
              onPressed: _secondsLeft > 0 ? null : _resend,
              child: Text(
                _secondsLeft > 0
                    ? 'Resend code in $_secondsLeft s'
                    : 'Resend code',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
