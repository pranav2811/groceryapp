enum AddressType {
  home('Home'),
  work('Work'),
  hotel('Hotel'),
  other('Other');

  const AddressType(this.label);
  final String label;
}

class DeliveryAddress {
  const DeliveryAddress({
    required this.name,
    required this.phone,
    required this.flat,
    required this.area,
    this.landmark = '',
    this.type = AddressType.home,
  });

  final String name;
  final String phone;
  final String flat;
  final String area;
  final String landmark;
  final AddressType type;

  /// People often type "near" into the landmark themselves.
  String get _landmarkText =>
      landmark.toLowerCase().startsWith('near') ? landmark : 'near $landmark';

  String get summary => [
    flat,
    area,
    if (landmark.isNotEmpty) _landmarkText,
  ].where((part) => part.isNotEmpty).join(', ');

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'flatHouseFloorBuilding': flat,
    'areaSectorLocality': area,
    'nearbyLandmark': landmark,
    'type': type.name,
  };

  /// Returns null when [raw] is not a usable address. Early orders nested the
  /// address one level deeper, under another `address` key.
  static DeliveryAddress? tryParse(Object? raw) {
    if (raw is! Map) return null;
    if (raw['address'] is Map) return tryParse(raw['address']);
    String read(String key) => (raw[key] ?? '').toString().trim();

    final flat = read('flatHouseFloorBuilding');
    final area = read('areaSectorLocality');
    if (flat.isEmpty && area.isEmpty) return null;
    return DeliveryAddress(
      name: read('name'),
      phone: read('phone'),
      flat: flat,
      area: area,
      landmark: read('nearbyLandmark'),
      type: AddressType.values.firstWhere(
        (t) => t.name == read('type'),
        orElse: () => AddressType.home,
      ),
    );
  }
}
