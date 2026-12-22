import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/category_tile.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../home/home_controller.dart';

class CategoryView extends StatelessWidget {
  const CategoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final loader = Get.find<HomeController>().categories;
    return Scaffold(
      appBar: AppBar(title: const Text('All categories')),
      body: LoaderView(
        loader: loader,
        loading: const CategoryGridSkeleton(
          count: 9,
          columns: 3,
          padding: EdgeInsets.all(16),
        ),
        builder:
            (categories) =>
                categories.isEmpty
                    ? const MessageView(
                      icon: Icons.category_outlined,
                      text: 'No categories yet',
                    )
                    : RefreshIndicator(
                      onRefresh: loader.load,
                      child: CategoryGrid(categories: categories, columns: 3),
                    ),
      ),
    );
  }
}
