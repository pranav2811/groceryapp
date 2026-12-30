import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/data/local/app_storage.dart';
import 'app/data/repositories/catalog_repository.dart';
import 'app/data/repositories/offer_repository.dart';
import 'app/data/repositories/order_repository.dart';
import 'app/data/repositories/shop_repository.dart';
import 'app/data/repositories/user_repository.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/services/cart_service.dart';
import 'app/services/image_service.dart';
import 'app/services/location_service.dart';
import 'app/services/payment_service.dart';
import 'app/services/session_service.dart';
import 'app/services/shop_service.dart';
import 'app/services/theme_service.dart';
import 'config/theme/app_theme.dart';
import 'firebase_options.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Errors can name addresses and phone numbers, which do not belong in the
  // log of a customer's phone.
  if (kReleaseMode) debugPrint = (_, {wrapWidth}) {};
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _activateAppCheck();
  _registerServices(await SharedPreferences.getInstance());
  runApp(const GroceryApp());
}

Future<void> _activateAppCheck() async {
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid:
          kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
      providerApple:
          kDebugMode
              ? const AppleDebugProvider()
              : const AppleDeviceCheckProvider(),
    );
  } catch (e) {
    // Not a reason to keep the app from starting.
    debugPrint('App Check did not start: $e');
  }
}

void _registerServices(SharedPreferences preferences) {
  Get
    ..put(AppStorage(preferences), permanent: true)
    ..put(UserRepository(), permanent: true)
    ..put(CatalogRepository(), permanent: true)
    ..put(OfferRepository(), permanent: true)
    ..put(OrderRepository(), permanent: true)
    ..put(ShopRepository(), permanent: true)
    ..put(ImageService(), permanent: true)
    ..put(LocationService(), permanent: true)
    ..put(PaymentService(Get.find()), permanent: true)
    ..put(CartService(), permanent: true)
    ..put(ShopService(), permanent: true)
    ..put(ThemeService(), permanent: true)
    ..put(SessionService(), permanent: true);
}

class GroceryApp extends StatelessWidget {
  const GroceryApp({super.key});

  @override
  Widget build(BuildContext context) => GetMaterialApp(
    title: Constants.appName,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: Get.find<ThemeService>().mode,
    initialRoute: Routes.splash,
    getPages: appPages,
  );
}
