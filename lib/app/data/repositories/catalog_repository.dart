import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../utils/catalog_csv.dart';
import '../models/category.dart';
import '../models/product.dart';

/// Products live at `inventory/{category}/items/{productId}`.
class CatalogRepository {
  final _db = FirebaseFirestore.instance;

  /// Firestore allows 500 writes per batch.
  static const _batchSize = 400;

  CollectionReference<Map<String, dynamic>> get _inventory =>
      _db.collection('inventory');

  CollectionReference<Map<String, dynamic>> _items(String category) =>
      _inventory.doc(category).collection('items');

  Product _toProduct(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
      Product.fromMap(
        doc.reference.parent.parent?.id ?? '',
        doc.id,
        doc.data(),
      );

  List<Product> _toProducts(QuerySnapshot<Map<String, dynamic>> snapshot) => [
    for (final doc in snapshot.docs)
      if (_toProduct(doc) case final product when product.name.isNotEmpty)
        product,
  ];

  // ---------------------------------------------------------------- Reading

  Future<List<Category>> categories() async {
    final snapshot = await _inventory.get();
    return Future.wait(
      snapshot.docs.map((doc) async {
        final category = Category.fromMap(doc.id, doc.data());
        if (category.imageUrl.isNotEmpty) return category;
        // Fall back to a picture of something in the category.
        final sample = _toProducts(await _items(doc.id).limit(3).get());
        return Category(
          name: doc.id,
          imageUrl: sample
              .map((p) => p.imageUrl)
              .firstWhere((url) => url.isNotEmpty, orElse: () => ''),
        );
      }),
    );
  }

  Stream<List<Category>> watchCategories() => _inventory.snapshots().map(
    (snapshot) => [
      for (final doc in snapshot.docs) Category.fromMap(doc.id, doc.data()),
    ],
  );

  Future<List<Product>> products(String category) async =>
      _toProducts(await _items(category).get());

  Stream<List<Product>> watchProducts(String category) =>
      _items(category).snapshots().map(_toProducts);

  /// Current state of each product, keyed by [Product.key]. Removed products
  /// map to null.
  Future<Map<String, Product?>> latest(Iterable<Product> products) async {
    final entries = await Future.wait(
      products.map((p) async {
        final data = (await _items(p.category).doc(p.id).get()).data();
        return MapEntry(
          p.key,
          data == null ? null : Product.fromMap(p.category, p.id, data),
        );
      }),
    );
    return Map.fromEntries(entries);
  }

  /// Returns null when the product no longer exists.
  Future<Product?> product(String category, String id) async {
    final data = (await _items(category).doc(id).get()).data();
    return data == null ? null : Product.fromMap(category, id, data);
  }

  final _imageUrls = <String, Future<String>>{};

  /// The product's image, or an empty string if it is gone. Remembered while
  /// the app runs, because order lists ask for the same products repeatedly.
  Future<String> imageUrlOf(String category, String id) {
    final key = '$category/$id';
    return _imageUrls[key] ??= () async {
      try {
        return (await product(category, id))?.imageUrl ?? '';
      } catch (_) {
        // Do not remember a failure, so that it is tried again next time.
        _imageUrls.remove(key)?.ignore();
        return '';
      }
    }();
  }

  /// A random selection, at most two per category.
  Future<List<Product>> picks({int count = 8}) async {
    final snapshot = await _db.collectionGroup('items').limit(60).get();
    final pool =
        _toProducts(snapshot).where((p) => p.canBuy).toList()
          ..shuffle(Random());
    final perCategory = <String, int>{};
    final picks = <Product>[];
    for (final product in pool) {
      final used = perCategory[product.category] ?? 0;
      if (used >= 2) continue;
      perCategory[product.category] = used + 1;
      picks.add(product);
      if (picks.length == count) break;
    }
    return picks;
  }

  /// Prefix search on the name, falling back to a contains-match over part of
  /// the catalogue. Firestore has no full-text search.
  Future<List<Product>> search(String query, {int limit = 24}) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final items = _db.collectionGroup('items');
    final byPrefix = _toProducts(
      await items
          .orderBy('nameLower')
          .startAt([q])
          .endAt(['$q\uf8ff'])
          .limit(limit)
          .get(),
    );
    if (byPrefix.isNotEmpty) return byPrefix;
    final pool = _toProducts(await items.limit(300).get());
    return pool
        .where((p) => p.name.toLowerCase().contains(q))
        .take(limit)
        .toList();
  }

  // ------------------------------------------------------------------ Admin

  Future<void> addCategory(String name) => _inventory
      .doc(CatalogCsv.categoryId(name))
      .set({'name': name.trim()}, SetOptions(merge: true));

  Future<void> setTaxRate(String category, double rate) =>
      _inventory.doc(category).update({'taxRate': rate});

  Future<void> setInStock(Product product, {required bool inStock}) =>
      _items(product.category).doc(product.id).update({'stock': inStock});

  /// Deletes the category and every product in it.
  Future<void> deleteCategory(String name) async {
    while (true) {
      final page = await _items(name).limit(_batchSize).get();
      if (page.docs.isEmpty) break;
      final batch = _db.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await _inventory.doc(name).delete();
  }

  /// Creates the product when [id] is null. The images are left untouched
  /// unless a new [image] is given.
  Future<void> saveProduct({
    required String category,
    required String? id,
    required String name,
    required double price,
    required double mrp,
    required String weight,
    required String description,
    required bool inStock,
    File? image,
  }) async {
    final ref = _items(category).doc(id);
    final data = <String, dynamic>{
      'name': name,
      'nameLower': name.toLowerCase(),
      'price': price,
      'mrp': mrp,
      'weight': weight,
      'description': description,
      'stock': inStock,
    };
    if (image != null) {
      final url = await uploadImage(image, 'items/${ref.id}');
      data['imageUrls'] = [url];
      data['imageUrl'] = url;
    }
    await ref.set(data, SetOptions(merge: true));
  }

  Future<void> deleteProduct(Product product) =>
      _items(product.category).doc(product.id).delete();

  Future<void> import(
    List<CatalogRow> rows, {
    void Function(int done)? onProgress,
  }) async {
    await Future.wait(rows.map((r) => r.category).toSet().map(addCategory));
    for (var start = 0; start < rows.length; start += _batchSize) {
      final end = min(start + _batchSize, rows.length);
      final batch = _db.batch();
      for (final row in rows.getRange(start, end)) {
        batch.set(
          _items(row.category).doc(row.id),
          row.data,
          SetOptions(merge: true),
        );
      }
      await batch.commit();
      onProgress?.call(end);
    }
  }
}

/// Uploads [image] under [folder] and returns its download URL.
Future<String> uploadImage(File image, String folder) async {
  final path = image.path.toLowerCase();
  final (extension, type) =
      path.endsWith('.png')
          ? ('png', 'image/png')
          : path.endsWith('.webp')
          ? ('webp', 'image/webp')
          : ('jpg', 'image/jpeg');
  final ref = FirebaseStorage.instance.ref(
    '$folder/${DateTime.now().millisecondsSinceEpoch}.$extension',
  );
  await ref.putFile(image, SettableMetadata(contentType: type));
  return ref.getDownloadURL();
}
