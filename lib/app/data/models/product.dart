class Product {
  const Product({
    required this.id,
    required this.category,
    required this.name,
    required this.price,
    this.description = '',
    this.weight = '',
    this.imageUrls = const [],
    this.inStock = true,
  });

  /// Firestore document id, unique only within [category].
  final String id;
  final String category;
  final String name;
  final double price;
  final String description;
  final String weight;
  final List<String> imageUrls;
  final bool inStock;

  /// Unique across the whole catalogue.
  String get key => '$category/$id';

  String get imageUrl => imageUrls.isEmpty ? '' : imageUrls.first;

  bool get canBuy => inStock && price > 0;

  /// Reads an `inventory/{category}/items/{id}` document. The field names vary
  /// because older items were imported straight from CSV headers.
  factory Product.fromMap(
    String category,
    String id,
    Map<String, dynamic> data,
  ) {
    String text(List<String> keys) {
      for (final key in keys) {
        final value = (data[key] ?? '').toString().trim();
        if (value.isNotEmpty) return value;
      }
      return '';
    }

    return Product(
      id: id,
      category: category,
      name: text(['name', 'Name', 'title']),
      description: text(['description', 'Description', 'desc']),
      weight: text(['weight', 'Weight', 'unit']),
      price: parsePrice(
        data['price'] ??
            data['productPrice'] ??
            data['sellingPrice'] ??
            data['salePrice'] ??
            data['mrp'],
      ),
      imageUrls: _parseImages(data),
      inStock: data['stock'] != false,
    );
  }

  static double parsePrice(Object? raw) {
    if (raw is num) return raw.toDouble();
    final match = RegExp(
      r'\d+(\.\d+)?',
    ).firstMatch((raw ?? '').toString().replaceAll(',', ''));
    return match == null ? 0 : double.parse(match.group(0)!);
  }

  static List<String> _parseImages(Map<String, dynamic> data) {
    bool isUrl(String s) => s.startsWith('https://') || s.startsWith('http://');

    final list = data['imageUrls'];
    if (list is List) {
      final urls = [
        for (final url in list)
          if (isUrl('$url'.trim())) '$url'.trim(),
      ];
      // In imported catalogues the first of several images is a disclaimer.
      if (urls.isNotEmpty) return urls.length > 1 ? urls.sublist(1) : urls;
    }
    final single = (data['imageUrl'] ?? data['image'] ?? '').toString().trim();
    return isUrl(single) ? [single] : const [];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'name': name,
    'price': price,
    'weight': weight,
    'image': imageUrl,
    'stock': inStock,
  };

  factory Product.fromJson(Map<String, dynamic> json) =>
      Product.fromMap(json['category'] as String, json['id'] as String, json);
}
