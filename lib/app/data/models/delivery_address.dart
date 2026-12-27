enum AddressType {
  home('Home'),
  work('Work'),
  hotel('Hotel'),
  other('Other');

  const AddressType(this.label);
  final String label;
}

/// A point the customer chose on the map.
class MapPin {
  const MapPin(this.lat, this.lng);

  final double lat;
  final double lng;

  static MapPin? tryParse(Object? lat, Object? lng) =>
      lat is num && lng is num && lat.abs() <= 90 && lng.abs() <= 180
          ? MapPin(lat.toDouble(), lng.toDouble())
          : null;

  @override
  bool operator ==(Object other) =>
      other is MapPin && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

class DeliveryAddress {
  const DeliveryAddress({
    required this.name,
    required this.phone,
    required this.flat,
    required this.area,
    this.landmark = '',
    this.type = AddressType.home,
    this.pin,
  });

  final String name;
  final String phone;
  final String flat;
  final String area;
  final String landmark;
  final AddressType type;

  /// Null for addresses that were only typed.
  final MapPin? pin;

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
    if (pin case final pin?) ...{'lat': pin.lat, 'lng': pin.lng},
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
      pin: MapPin.tryParse(raw['lat'], raw['lng']),
    );
  }
}

/// Joins the parts of a place name, dropping blanks, repeats and the plus
/// codes that Android gives for unnamed roads.
String joinArea(List<String?> parts) {
  final plusCode = RegExp(r'^[23456789CFGHJMPQRVWX]{4,8}\+[A-Z0-9]*');
  final kept = <String>[];
  for (final part in parts) {
    final text = (part ?? '').trim();
    if (text.isEmpty ||
        text.toLowerCase() == 'unnamed road' ||
        plusCode.hasMatch(text) ||
        kept.contains(text)) {
      continue;
    }
    kept.add(text);
  }
  return kept.join(', ');
}

/// Google Maps directions, to the exact pin when there is one.
Uri directionsUri(DeliveryAddress address) {
  final pin = address.pin;
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination':
        pin == null
            ? '${address.flat}, ${address.area}'
            : '${pin.lat},${pin.lng}',
  });
}
