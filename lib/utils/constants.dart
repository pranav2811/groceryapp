abstract final class Constants {
  static const appName = 'DR Grocers Go';
  static const tagline = '75 years of trust. Now at your door.';
  static const countryCode = '+91';

  /// Region the Cloud Functions are deployed to. Keep in sync with
  /// `functions/index.js`.
  static const functionsRegion = 'asia-south1';

  /// Needs the Razorpay functions. Build with
  /// `--dart-define=ONLINE_PAYMENTS=false` to offer cash only.
  static const onlinePayments = bool.fromEnvironment(
    'ONLINE_PAYMENTS',
    defaultValue: true,
  );

  // Images
  static const logo = 'assets/images/app_icon.png';
  static const wordmark = 'assets/images/wordmark.png';
  static const cart = 'assets/images/cart.png';
  static const groceries = 'assets/images/groceries.webp';

  // Icons
  static const homeIcon = 'assets/vectors/home.svg';
  static const categoryIcon = 'assets/vectors/category.svg';
  static const cartIcon = 'assets/vectors/cart.svg';
  static const userIcon = 'assets/vectors/user.svg';
  static const searchIcon = 'assets/vectors/search.svg';
  static const container = 'assets/vectors/container.svg';
}
