import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/category_tile.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../components/skeleton.dart';
import '../home/home_controller.dart';

class CategoryView extends StatelessWidget {
  const CategoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final loader = Get.find<HomeController>().categories;
    const padding = EdgeInsets.all(16);
    return Scaffold(
      appBar: AppBar(title: const Text('What are you looking for?')),
      body: LoaderView(
        loader: loader,
        loading: SkeletonGrid(
          count: 6,
          delegate: CategoryCard.delegate(context),
          padding: padding,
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
                      child: GridView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: padding,
                        gridDelegate: CategoryCard.delegate(context),
                        itemCount: categories.length,
                        itemBuilder:
                            (_, i) =>
                                CategoryCard(category: categories[i], index: i),
                      ),
                    ),
      ),
    );
  }
}
