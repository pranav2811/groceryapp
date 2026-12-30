import 'package:get/get.dart';

import '../data/models/product.dart';
import '../modules/address/address_book_view.dart';
import '../modules/admin/admin_controller.dart';
import '../modules/admin/admin_view.dart';
import '../modules/auth/auth_controller.dart';
import '../modules/auth/login_view.dart';
import '../modules/auth/otp_view.dart';
import '../modules/auth/profile_form_view.dart';
import '../modules/auth/splash_view.dart';
import '../modules/auth/welcome_view.dart';
import '../modules/cart/cart_controller.dart';
import '../modules/cart/cart_view.dart';
import '../modules/home/base_view.dart';
import '../modules/home/home_controller.dart';
import '../modules/orders/my_orders_view.dart';
import '../modules/products/product_details_view.dart';
import '../modules/products/products_view.dart';
import 'app_routes.dart';

final appPages = <GetPage<dynamic>>[
  GetPage(name: Routes.splash, page: () => const SplashView()),
  GetPage(name: Routes.welcome, page: () => const WelcomeView()),
  GetPage(
    name: Routes.login,
    page: () => const LoginView(),
    binding: BindingsBuilder.put(AuthController.new),
  ),
  GetPage(name: Routes.otp, page: () => const OtpView()),
  GetPage(
    name: Routes.completeProfile,
    page: () => const ProfileFormView(isNew: true),
  ),
  GetPage(
    name: Routes.base,
    page: () => const BaseView(),
    binding: BindingsBuilder.put(HomeController.new),
  ),
  GetPage(
    name: Routes.products,
    page: () => ProductsView(category: Get.arguments as String),
  ),
  GetPage(
    name: Routes.productDetails,
    page: () => ProductDetailsView(product: Get.arguments as Product),
  ),
  GetPage(
    name: Routes.cart,
    page: () => const CartView(),
    binding: BindingsBuilder.put(CartController.new),
  ),
  GetPage(name: Routes.addresses, page: () => const AddressBookView()),
  GetPage(name: Routes.orders, page: () => const MyOrdersView()),
  GetPage(
    name: Routes.admin,
    page: () => const AdminView(),
    binding: BindingsBuilder.put(AdminController.new),
  ),
];
