import 'package:url_launcher/url_launcher.dart';

import '../app/components/feedback.dart';
import '../app/data/models/delivery_address.dart';
import 'constants.dart';

/// Opens directions to [address] in Google Maps, or in the browser.
Future<void> openDirections(DeliveryAddress address) =>
    _open(directionsUri(address), 'Could not open the map.');

Future<void> callCustomer(DeliveryAddress address) => _open(
  Uri(scheme: 'tel', path: '${Constants.countryCode}${address.phone}'),
  'Could not start a call.',
);

Future<void> _open(Uri uri, String failure) => guarded(() async {
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw StateError('Nothing can open $uri');
  }
}, failure: failure);
