class Category {
  const Category({required this.name, this.imageUrl = ''});

  /// Also the Firestore document id under `inventory`.
  final String name;
  final String imageUrl;
}
