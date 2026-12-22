import 'package:flutter/material.dart';

import '../../components/cart_bar.dart';
import '../category/category_view.dart';
import '../photo_order/photo_order_view.dart';
import '../profile/profile_view.dart';
import 'home_view.dart';

/// The customer app: four tabs, with the cart bar above them.
class BaseView extends StatefulWidget {
  const BaseView({super.key});

  @override
  State<BaseView> createState() => _BaseViewState();
}

class _BaseViewState extends State<BaseView> {
  static const _categories = 1;
  static const _photo = 2;

  var _tab = 0;

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => PopScope(
    // Back returns to the home tab before it leaves the app.
    canPop: _tab == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _open(0);
    },
    child: Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeView(
            onSeeAllCategories: () => _open(_categories),
            onPhotoOrder: () => _open(_photo),
          ),
          const CategoryView(),
          const PhotoOrderView(),
          const ProfileView(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CartBar(atScreenEdge: false),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: _open,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Categories',
              ),
              NavigationDestination(
                icon: Icon(Icons.photo_camera_outlined),
                selectedIcon: Icon(Icons.photo_camera_rounded),
                label: 'Photo order',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
