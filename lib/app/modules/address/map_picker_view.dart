import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../config/theme/app_theme.dart';
import '../../components/feedback.dart';
import '../../data/models/delivery_address.dart';
import '../../services/location_service.dart';
import 'map_style.dart';

class PickedPlace {
  const PickedPlace(this.pin, this.area);

  final MapPin pin;

  /// Empty when the phone does not know the place.
  final String area;
}

/// The customer moves the map under a fixed pin. Returns a [PickedPlace], or
/// null if they go back.
class MapPickerView extends StatefulWidget {
  const MapPickerView({super.key, this.initial});

  final MapPin? initial;

  @override
  State<MapPickerView> createState() => _MapPickerViewState();
}

class _MapPickerViewState extends State<MapPickerView> {
  /// All of India, until a place is known.
  static const _india = CameraPosition(target: LatLng(22.6, 79.5), zoom: 4.4);
  static const _placeZoom = 17.5;

  /// Further out than this, a pin cannot mean one house.
  static const _minZoom = 14.0;

  final _location = Get.find<LocationService>();
  final _search = TextEditingController();
  GoogleMapController? _map;
  late var _camera = switch (widget.initial) {
    final pin? => CameraPosition(target: _toLatLng(pin), zoom: _placeZoom),
    null => _india,
  };

  var _moving = false;
  var _locating = false;
  var _hasPermission = false;
  LocationProblem? _problem;

  /// Null while it is being looked up.
  String? _area = '';
  var _lookup = 0;
  Timer? _debounce;

  bool get _isPrecise => _camera.zoom >= _minZoom;

  static LatLng _toLatLng(MapPin pin) => LatLng(pin.lat, pin.lng);

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _map = controller;
    if (widget.initial == null) {
      _goToMe();
    } else {
      _describe();
    }
  }

  Future<void> _moveTo(MapPin pin) async => _map?.animateCamera(
    CameraUpdate.newLatLngZoom(_toLatLng(pin), _placeZoom),
  );

  Future<void> _goToMe() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _problem = null;
    });
    try {
      final pin = await _location.currentPin();
      if (!mounted) return;
      setState(() => _hasPermission = true);
      await _moveTo(pin);
    } on LocationException catch (e) {
      if (mounted) setState(() => _problem = e.problem);
    } catch (e) {
      debugPrint('Locating failed: $e');
      if (mounted) setState(() => _problem = LocationProblem.notFound);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _find(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;
    final pin = await _location.find(query);
    if (!mounted) return;
    if (pin == null) {
      showError('Could not find "$query". Try a nearby landmark or area.');
    } else {
      await _moveTo(pin);
    }
  }

  void _onMoveStarted() {
    _debounce?.cancel();
    _lookup++;
    setState(() {
      _moving = true;
      _area = null;
    });
  }

  void _onIdle() {
    setState(() => _moving = false);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _describe);
  }

  Future<void> _describe() async {
    final lookup = ++_lookup;
    if (!_isPrecise) {
      setState(() => _area = '');
      return;
    }
    setState(() => _area = null);
    final target = _camera.target;
    final area = await _location.describe(
      MapPin(target.latitude, target.longitude),
    );
    if (mounted && lookup == _lookup) setState(() => _area = area);
  }

  void _confirm() {
    final target = _camera.target;
    Navigator.pop(
      context,
      PickedPlace(MapPin(target.latitude, target.longitude), _area ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        // The keyboard covers the panel instead of squeezing the map.
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: _camera,
                    style: isDark ? darkMapStyle : null,
                    onMapCreated: _onMapCreated,
                    onCameraMoveStarted: _onMoveStarted,
                    onCameraMove: (camera) => _camera = camera,
                    onCameraIdle: _onIdle,
                    onTap: (_) => FocusScope.of(context).unfocus(),
                    myLocationEnabled: _hasPermission,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    compassEnabled: false,
                    tiltGesturesEnabled: false,
                    rotateGesturesEnabled: false,
                  ),
                  _CenterPin(lifted: _moving),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: _buildSearchBar(theme),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.extended(
                      onPressed: _locating ? null : _goToMe,
                      backgroundColor: theme.cardColor,
                      foregroundColor: theme.primaryColor,
                      icon:
                          _locating
                              ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : const Icon(Icons.my_location_rounded),
                      label: Text(_locating ? 'Locating…' : 'Use my location'),
                    ),
                  ),
                ],
              ),
            ),
            _buildPanel(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) => Material(
    elevation: 3,
    shadowColor: Colors.black45,
    color: theme.cardColor,
    borderRadius: BorderRadius.circular(16),
    child: Row(
      children: [
        const BackButton(),
        Expanded(
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: _find,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
            decoration: const InputDecoration(
              hintText: 'Search an area or landmark',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Search',
          onPressed: () {
            FocusScope.of(context).unfocus();
            _find(_search.text);
          },
          icon: Icon(Icons.search_rounded, color: theme.primaryColor),
        ),
      ],
    ),
  );

  Widget _buildPanel(ThemeData theme) {
    final text = theme.textTheme;
    final problem = _problem;
    final area = _area;
    final (title, subtitle) = switch (area) {
      _ when !_isPrecise && !_moving => (
        'Where should we deliver?',
        'Use your location, search, or zoom in on your home.',
      ),
      null => ('Finding the address…', 'Hold on a second'),
      '' => ('Pin placed', 'You can type the address on the next screen.'),
      _ => (area.split(', ').first, area),
    };
    return Material(
      color: theme.cardColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (problem != null) ...[
                _ProblemNotice(
                  problem: problem,
                  onFix: () => _location.openSettingsFor(problem),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.accent,
                    child: Icon(
                      Icons.location_on_rounded,
                      color: AppColors.onAccent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          subtitle,
                          style: text.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    _moving || area == null || !_isPrecise ? null : _confirm,
                child: const Text('Confirm location'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marks the middle of the map. Its tip is the chosen point.
class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.lifted});

  final bool lifted;

  static const _size = 52.0;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Center(
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 10,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          AnimatedPadding(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            // The icon has a little empty space below its tip.
            padding: EdgeInsets.only(bottom: _size - 8 + (lifted ? 24 : 0)),
            child: const Icon(
              Icons.location_on_rounded,
              size: _size,
              color: AppColors.pin,
              shadows: [Shadow(color: Colors.black38, blurRadius: 8)],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProblemNotice extends StatelessWidget {
  const _ProblemNotice({required this.problem, required this.onFix});

  final LocationProblem problem;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasSetting =
        problem == LocationProblem.turnedOff ||
        problem == LocationProblem.blocked;
    return Row(
      children: [
        Icon(
          Icons.location_off_outlined,
          size: 20,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(problem.message, style: text.bodySmall)),
        if (hasSetting)
          TextButton(onPressed: onFix, child: const Text('Settings')),
      ],
    );
  }
}
