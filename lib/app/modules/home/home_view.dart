import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../config/theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../components/app_image.dart';
import '../../components/category_tile.dart';
import '../../components/loader.dart';
import '../../components/message_view.dart';
import '../../components/product_card.dart';
import '../../routes/app_routes.dart';
import '../../services/cart_service.dart';
import '../../services/session_service.dart';
import 'home_controller.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.onSeeAllCategories,
    required this.onPhotoOrder,
  });

  final VoidCallback onSeeAllCategories;
  final VoidCallback onPhotoOrder;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const _searchHeight = 72.0;
  static const _maxCategories = 8;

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
  Widget build(BuildContext context) {
    final greetingHeight = 24 + MediaQuery.textScalerOf(context).scale(48);
    return RefreshIndicator(
      onRefresh: _controller.reload,
      edgeOffset:
          MediaQuery.paddingOf(context).top + greetingHeight + _searchHeight,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // The greeting scrolls away; the search box stays.
          SliverAppBar(
            pinned: true,
            automaticallyImplyLeading: false,
            toolbarHeight: 0,
            expandedHeight: greetingHeight + _searchHeight,
            backgroundColor: AppColors.header,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            flexibleSpace: const FlexibleSpaceBar(background: _Header()),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(_searchHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: _buildSearchBox(),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            sliver: SliverToBoxAdapter(
              child: Obx(() {
                final search = _controller.search.value;
                if (search == null) return _buildBrowse();
                return LoaderView(
                  key: ObjectKey(search),
                  loader: search,
                  loading: const ProductGridSkeleton(),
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox() => ListenableBuilder(
    listenable: _search,
    builder:
        (context, _) => TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: _controller.onSearchChanged,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: 'Search for milk, bread, fruit…',
            hintStyle: Theme.of(context).textTheme.bodyMedium,
            isDense: true,
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Theme.of(context).primaryColor,
            ),
            suffixIcon:
                _search.text.isEmpty
                    ? null
                    : IconButton(
                      tooltip: 'Clear search',
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.close_rounded),
                    ),
          ),
        ),
  );

  Widget _buildBrowse() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Offers(),
      _SectionHeader(
        title: 'Shop by category',
        action: 'See all',
        onTap: widget.onSeeAllCategories,
      ),
      const SizedBox(height: 10),
      LoaderView(
        loader: _controller.categories,
        loading: const CategoryGridSkeleton(count: _maxCategories, columns: 4),
        builder:
            (categories) => CategoryGrid(
              categories: categories.take(_maxCategories).toList(),
              embedded: true,
            ),
      ),
      const SizedBox(height: 20),
      _PhotoOrderBanner(onTap: widget.onPhotoOrder),
      const SizedBox(height: 20),
      _SectionHeader(
        title: 'Fresh picks',
        action: 'Shuffle',
        onTap: _controller.picks.load,
      ),
      const SizedBox(height: 10),
      LoaderView(
        loader: _controller.picks,
        loading: const ProductGridSkeleton(),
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

/// Who is shopping, where it goes, and the cart.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.header, AppColors.headerDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Obx(() {
                    final user = Get.find<SessionService>().user.value;
                    final firstName = (user?.name ?? '').split(' ').first;
                    final address = user?.address;
                    final greeting = greetingFor(DateTime.now());
                    return Column(
                      // Otherwise the column fills the header and the cart
                      // icon, centred beside it, slides under the search box.
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          firstName.isEmpty
                              ? greeting
                              : '$greeting, $firstName',
                          style: text.titleLarge?.copyWith(
                            color: Colors.white,
                            height: 1.4,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        InkWell(
                          onTap: () => Get.toNamed<void>(Routes.addresses),
                          child: Row(
                            children: [
                              if (address != null) ...[
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: 16,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  address == null
                                      ? 'Add your delivery address'
                                      : '${address.type.label} · '
                                          '${address.summary}',
                                  style: text.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(
                                Icons.expand_more_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ),
                IconButton(
                  tooltip: 'Cart',
                  onPressed: () => Get.toNamed<void>(Routes.cart),
                  icon: Obx(() {
                    final count = Get.find<CartService>().cart.count;
                    return Badge.count(
                      count: count,
                      isLabelVisible: count > 0,
                      backgroundColor: AppColors.accent,
                      textColor: AppColors.onAccent,
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Offers extends StatefulWidget {
  const _Offers();

  @override
  State<_Offers> createState() => _OffersState();
}

class _OffersState extends State<_Offers> {
  var _page = 0;

  @override
  Widget build(BuildContext context) => Obx(() {
    final theme = Theme.of(context);
    final offers = Get.find<HomeController>().offers.toList();
    if (offers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          CarouselSlider(
            options: CarouselOptions(
              aspectRatio: 342 / 158,
              viewportFraction: 1,
              enableInfiniteScroll: offers.length > 1,
              autoPlay: offers.length > 1,
              onPageChanged: (page, _) => setState(() => _page = page),
            ),
            items: [
              for (final offer in offers)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AppImage(offer.imageUrl, width: double.infinity),
                ),
            ],
          ),
          if (offers.length > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < offers.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color:
                          i == _page ? theme.primaryColor : theme.dividerColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  });
}

class _PhotoOrderBanner extends StatelessWidget {
  const _PhotoOrderBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Got a handwritten list?',
                      style: text.titleLarge?.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Snap a photo and we will pack it for you.',
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.onAccent,
                child: Icon(
                  Icons.photo_camera_rounded,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      TextButton(onPressed: onTap, child: Text(action)),
    ],
  );
}
