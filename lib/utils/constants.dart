abstract final class Constants {
  static const appName = 'GroceryGo';
  static const countryCode = '+91';

  /// Region the Cloud Functions are deployed to. Keep in sync with
  /// `functions/index.js`.
  static const functionsRegion = 'asia-south1';

  /// UPI is offered only when the Razorpay functions are deployed. Enable with
  /// `--dart-define=ENABLE_UPI=true`.
  static const upiEnabled = bool.fromEnvironment('ENABLE_UPI');

  // Images
  static const logo = 'assets/images/app_icon.png';
  static const wordmark = 'assets/images/grocerylogo.png';
  static const groceries = 'assets/images/groceries.webp';
  static const background = 'assets/images/background.png';
  static const backgroundDark = 'assets/images/background_dark.png';

  // Icons
  static const homeIcon = 'assets/vectors/home.svg';
  static const categoryIcon = 'assets/vectors/category.svg';
  static const cartIcon = 'assets/vectors/cart.svg';
  static const userIcon = 'assets/vectors/user.svg';
  static const searchIcon = 'assets/vectors/search.svg';
  static const container = 'assets/vectors/container.svg';
}
