class Category {
  const Category({required this.name, this.imageUrl = '', this.taxRate});

  /// Also the Firestore document id under `inventory`.
  final String name;
  final String imageUrl;

  /// GST in percent, included in the prices. Null until the shop has set it.
  final double? taxRate;

  factory Category.fromMap(String name, Map<String, dynamic> data) => Category(
    name: name,
    imageUrl: (data['imageUrl'] ?? '').toString(),
    taxRate: switch (data['taxRate']) {
      final num rate => rate.toDouble(),
      _ => null,
    },
  );
}
