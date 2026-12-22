import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../../components/loader.dart';
import '../../data/models/category.dart';
import '../../data/models/product.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/offer_repository.dart';

class HomeController extends GetxController {
  final _catalog = Get.find<CatalogRepository>();

  /// Shared with the categories tab.
  late final categories = Loader<List<Category>>(_catalog.categories);
  late final picks = Loader<List<Product>>(_catalog.freshPicks);
  final offers = <Offer>[].obs;

  /// Null while the search box is empty.
  final search = Rxn<Loader<List<Product>>>();

  Timer? _debounce;
  StreamSubscription<List<Offer>>? _offersSubscription;

  @override
  void onInit() {
    super.onInit();
    categories.load();
    picks.load();
    _offersSubscription = Get.find<OfferRepository>().watch().listen(
      offers.assignAll,
      // Banners are decoration; the screen works without them.
      onError: (Object e) => debugPrint('Loading offers failed: $e'),
    );
  }

  @override
  void onClose() {
    _debounce?.cancel();
    _offersSubscription?.cancel();
    super.onClose();
  }

  Future<void> reload() => Future.wait([categories.load(), picks.load()]);

  void onSearchChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      search.value = null;
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      search.value = Loader(() => _catalog.search(query))..load();
    });
  }
}
