import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';
import '../category/category_view.dart';
import '../photo_order/photo_order_view.dart';
import '../profile/profile_view.dart';
import 'home_view.dart';

/// The customer app: four tabs around a central cart button.
class BaseView extends StatefulWidget {
  const BaseView({super.key});

  @override
  State<BaseView> createState() => _BaseViewState();
}

class _BaseViewState extends State<BaseView> {
  var _tab = 0;

  Widget _svg(String asset, Color? color) => SvgPicture.asset(
    asset,
    colorFilter:
        color == null ? null : ColorFilter.mode(color, BlendMode.srcIn),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget tab(int index, String label, Widget Function(Color color) icon) {
      final selected = _tab == index;
      return Expanded(
        child: IconButton(
          tooltip: label,
          isSelected: selected,
          onPressed: () => setState(() => _tab = index),
          icon: icon(
            selected
                ? theme.primaryColor
                : theme.hintColor.withValues(alpha: 0.6),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            HomeView(onSeeAllCategories: () => setState(() => _tab = 1)),
            const CategoryView(),
            const PhotoOrderView(),
            const ProfileView(),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        height: 64,
        color: theme.scaffoldBackgroundColor,
        child: Row(
          children: [
            tab(0, 'Home', (c) => _svg(Constants.homeIcon, c)),
            tab(1, 'Categories', (c) => _svg(Constants.categoryIcon, c)),
            const SizedBox(width: 72),
            tab(
              2,
              'Order by photo',
              (c) => Icon(Icons.photo_camera_outlined, color: c),
            ),
            tab(3, 'Profile', (c) => _svg(Constants.userIcon, c)),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Cart',
        elevation: 2,
        shape: const CircleBorder(),
        backgroundColor: theme.primaryColor,
        onPressed: () => Get.toNamed<void>(Routes.cart),
        child: Obx(() {
          final count = Get.find<CartService>().cart.count;
          return Badge.count(
            count: count,
            isLabelVisible: count > 0,
            child: _svg(Constants.cartIcon, theme.colorScheme.onPrimary),
          );
        }),
      ),
    );
  }
}
