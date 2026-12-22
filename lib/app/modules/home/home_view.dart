import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../utils/constants.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../components/product_card.dart';
import '../../data/models/category.dart';
import '../../routes/app_routes.dart';
import '../../services/session_service.dart';
import 'home_controller.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key, required this.onSeeAllCategories});

  final VoidCallback onSeeAllCategories;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _controller = Get.find<HomeController>();
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    _controller.onSearchChanged('');
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _controller.reload,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: [
        const _Greeting(),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: _search,
          builder:
              (_, _) => TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: _controller.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search products',
                  prefixIcon: SvgPicture.asset(
                    Constants.searchIcon,
                    fit: BoxFit.none,
                  ),
                  suffixIcon:
                      _search.text.isEmpty
                          ? null
                          : IconButton(
                            tooltip: 'Clear search',
                            onPressed: _clearSearch,
                            icon: const Icon(Icons.close),
                          ),
                ),
              ),
        ),
        const SizedBox(height: 20),
        Obx(() {
          final search = _controller.search.value;
          if (search == null) return _buildBrowse();
          return LoaderView(
            key: ObjectKey(search),
            loader: search,
            builder:
                (products) =>
                    products.isEmpty
                        ? const MessageView(
                          icon: Icons.search_off_rounded,
                          text: 'No products match your search',
                        )
                        : ProductGrid(products: products, embedded: true),
          );
        }),
      ],
    ),
  );

  Widget _buildBrowse() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Offers(),
      _SectionHeader(
        title: 'Categories',
        action: 'See all',
        onTap: widget.onSeeAllCategories,
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 72 + MediaQuery.textScalerOf(context).scale(36),
        child: LoaderView(
          loader: _controller.categories,
          error: Center(
            child: TextButton(
              onPressed: _controller.categories.load,
              child: const Text('Could not load categories. Retry'),
            ),
          ),
          builder:
              (categories) => ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => _CategoryChip(category: categories[i]),
              ),
        ),
      ),
      const SizedBox(height: 16),
      _SectionHeader(
        title: 'Fresh picks',
        action: 'Shuffle',
        onTap: _controller.picks.load,
      ),
      const SizedBox(height: 8),
      LoaderView(
        loader: _controller.picks,
        builder:
            (products) =>
                products.isEmpty
                    ? const MessageView(
                      icon: Icons.shopping_basket_outlined,
                      text: 'New products are on their way',
                    )
                    : ProductGrid(products: products, embedded: true),
      ),
    ],
  );
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${greetingFor(DateTime.now())},', style: text.bodyMedium),
        Obx(
          () => Text(
            Get.find<SessionService>().user.value?.name ?? '',
            style: text.titleLarge,
          ),
        ),
      ],
    );
  }
}

class _Offers extends StatelessWidget {
  const _Offers();

  @override
  Widget build(BuildContext context) => Obx(() {
    final offers = Get.find<HomeController>().offers.toList();
    if (offers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: CarouselSlider(
        options: CarouselOptions(
          aspectRatio: 342 / 158,
          viewportFraction: 1,
          enableInfiniteScroll: offers.length > 1,
          autoPlay: offers.length > 1,
        ),
        items: [
          for (final offer in offers)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AppImage(offer.imageUrl, width: double.infinity),
            ),
        ],
      ),
    );
  });
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onTap,
  });

  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      TextButton(onPressed: onTap, child: Text(action)),
    ],
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Get.toNamed<void>(Routes.products, arguments: category.name),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: theme.cardColor,
              child: ClipOval(
                child: AppImage(category.imageUrl, width: 64, height: 64),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              style: theme.textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
