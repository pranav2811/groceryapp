import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/app_image.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../data/models/category.dart';
import '../../routes/app_routes.dart';
import '../home/home_controller.dart';

class CategoryView extends StatelessWidget {
  const CategoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final loader = Get.find<HomeController>().categories;
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: LoaderView(
        loader: loader,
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
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 240,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              mainAxisExtent: 190,
                            ),
                        itemCount: categories.length,
                        itemBuilder: (_, i) => _CategoryCard(categories[i]),
                      ),
                    ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard(this.category);

  final Category category;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: () => Get.toNamed<void>(Routes.products, arguments: category.name),
      child: Column(
        children: [
          Expanded(child: AppImage(category.imageUrl, width: double.infinity)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              category.name,
              style: Theme.of(context).textTheme.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );
}
