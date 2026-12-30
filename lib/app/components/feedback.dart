import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

void showMessage(String message) => _show(message, isError: false);

void showError(String message) => _show(message, isError: true);

void _show(String message, {required bool isError}) {
  final context = Get.context;
  if (context == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: isError ? const TextStyle(color: Colors.white) : null,
        ),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
}

/// Runs [action] and reports a failure to the user. Returns whether it worked.
Future<bool> guarded(
  Future<void> Function() action, {
  required String failure,
}) async {
  try {
    await action();
    return true;
  } on FirebaseFunctionsException catch (e) {
    debugPrint('$failure ${e.code}: ${e.message}');
    // These codes carry a message our own functions wrote for the user.
    const readable = {
      'failed-precondition',
      'invalid-argument',
      'resource-exhausted',
    };
    showError(readable.contains(e.code) ? e.message ?? failure : failure);
  } catch (e) {
    debugPrint('$failure $e');
    showError(failure);
  }
  return false;
}

Future<bool> confirm({
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await Get.dialog<bool>(
    AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Not now'),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
