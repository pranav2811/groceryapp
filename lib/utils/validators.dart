/// Form validators. Each returns an error message, or null when valid.
abstract final class Validators {
  static final _phone = RegExp(r'^[6-9]\d{9}$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? value, String field) =>
      (value ?? '').trim().isEmpty ? '$field is required' : null;

  /// A 10-digit Indian mobile number, without the country code.
  static String? phone(String? value) =>
      _phone.hasMatch((value ?? '').trim())
          ? null
          : 'Enter a valid 10-digit mobile number';

  static String? email(String? value) =>
      _email.hasMatch((value ?? '').trim()) ? null : 'Enter a valid email';

  /// Zero or more, up to what the database accepts.
  static String? amount(String? value) {
    final parsed = double.tryParse((value ?? '').trim());
    return parsed == null || !(parsed >= 0 && parsed <= 1000000)
        ? 'Enter an amount, or 0'
        : null;
  }

  static String? price(String? value) {
    final parsed = double.tryParse((value ?? '').trim());
    return parsed == null || !parsed.isFinite || parsed <= 0
        ? 'Enter a price above 0'
        : null;
  }
}
