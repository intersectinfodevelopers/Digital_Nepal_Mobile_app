import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/enums.dart';
import '../../../core/di/injection.dart';
import '../../../core/session/session_manager.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../data/datasources/local/reference_data_service.dart';
import '../../analytics/screens/ward_analytics_screen.dart';
import '../data/map_local_datasource.dart';
import '../poi_style.dart';

/// Map tab — strictly scoped to the signed-in admin's own jurisdiction.
///
/// A Ward Admin's map shows ONLY their ward: its boundary, its landmarks,
/// its registered households. No other wards are drawn, dimmed, or shown as
/// locked/disabled — a ward admin's jurisdiction genuinely is that one ward,
/// so there is nothing else to show (an interface that displays 31 other
/// wards an operator can never open reads as a game, not a field tool).
///
/// A Local Body Admin's jurisdiction genuinely IS the whole municipality —
/// every ward is real, live data they can act on, none of it locked — so
/// their map is the full choropleth: every ward drawn and colour-coded, with
/// a tap-to-drill index list to switch which ward's data is in focus, in the
/// style of administrative-boundary map projects (colored per-ward fills,
/// dark highlight border on the focused unit).
///
/// Layers, bottom to top: OSM tiles → ward boundary polygon(s) → landmark
/// and citizen-household markers. Tiles need a network; the boundary/marker
/// data is on-device, so the map still means something offline.
class WardMapTab extends StatefulWidget {
  const WardMapTab({super.key});

  @override
  State<WardMapTab> createState() => _WardMapTabState();
}

class _WardMapTabState extends State<WardMapTab> {
  final MapLocalDatasource _local = MapLocalDatasource();
  final ReferenceDataService _reference = ReferenceDataService();
  final MapController _mapController = MapController();

  List<WardPoi> _pois = const [];
  List<CitizenPin> _pins = const [];
  Map<String, List<LatLng>> _boundaries = const {};
  Map<String, int> _wardNumbers = const {};
  String? _municipalityName;
  Set<PoiCategory> _hiddenCategories = {};
  bool _showCitizens = true;
  bool _loading = true;
  bool _mapReady = false;

  /// Ward being viewed. Ward admins are locked to their own.
  String? _wardId;

  Object? _selected; // WardPoi | CitizenPin | null

  bool get _isWardAdmin =>
      getIt<SessionManager>().currentUser?.role == UserRole.wardAdmin;

  String? get _ownWardId => getIt<SessionManager>().currentUser?.wardId;

  @override
  void initState() {
    super.initState();
    _wardId = getIt<SessionManager>().currentUser?.wardId ?? 'ward-1';
    SyncEngine.instance.addListener(_reload);
    _reload();
    _loadMunicipalityName();
  }

  @override
  void dispose() {
    SyncEngine.instance.removeListener(_reload);
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _reload({bool refit = false}) async {
    final pois = await _local.pois(wardId: _wardId);
    final pins = await _local.citizenPins(wardId: _wardId);
    final wards = await _local.wardNumbers();
    // Ward admins only ever see their own ward's shape — never load the
    // other 31 as dimmed/locked scenery. Local Body Admins genuinely
    // oversee the whole municipality, so they get every boundary.
    Map<String, List<LatLng>> boundaries;
    if (_isWardAdmin) {
      final ownRing = _wardId == null ? null : await _local.boundary(_wardId!);
      boundaries = ownRing == null ? {} : {_wardId!: ownRing};
    } else {
      boundaries = await _local.allBoundaries();
    }
    if (!mounted) return;
    setState(() {
      _pois = pois;
      _pins = pins;
      _wardNumbers = wards;
      _boundaries = boundaries;
      _loading = false;
      _selected = null;
    });
    if (refit) _fitWard();
  }

  Future<void> _loadMunicipalityName() async {
    final user = getIt<SessionManager>().currentUser;
    final name = await _reference.municipalityName(user?.municipalityId);
    if (!mounted) return;
    setState(() => _municipalityName = name);
  }

  List<WardPoi> get _visiblePois =>
      _pois.where((p) => !_hiddenCategories.contains(p.category)).toList();

  /// Camera fit over the focused ward's boundary plus every visible point.
  CameraFit get _wardCameraFit {
    final points = [
      ...?_boundaries[_wardId],
      for (final poi in _pois) LatLng(poi.latitude, poi.longitude),
      if (_showCitizens)
        for (final pin in _pins) LatLng(pin.latitude, pin.longitude),
    ];
    if (points.isEmpty) {
      // Kathmandu city centre as a safe default.
      return CameraFit.bounds(
        bounds: LatLngBounds(
          const LatLng(27.70, 85.30),
          const LatLng(27.74, 85.34),
        ),
      );
    }
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: const EdgeInsets.all(40),
      maxZoom: 17,
    );
  }

  /// Camera fit over every ward in the municipality — the "zoomed out"
  /// choropleth view.
  CameraFit get _municipalityCameraFit {
    final points = [for (final ring in _boundaries.values) ...ring];
    if (points.isEmpty) return _wardCameraFit;
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: const EdgeInsets.all(24),
    );
  }

  /// Re-centres the camera on the focused ward.
  void _fitWard() {
    if (_mapReady) _mapController.fitCamera(_wardCameraFit);
  }

  /// Zooms out to show every ward in the municipality at once.
  void _fitMunicipality() {
    if (_mapReady) _mapController.fitCamera(_municipalityCameraFit);
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom + delta);
  }

  /// Selects [target] and glides the camera onto it (list → map jump).
  void _focusOn(Object target, LatLng point) {
    setState(() => _selected = target);
    if (_mapReady) {
      final zoom = _mapController.camera.zoom;
      _mapController.move(point, zoom < 16.2 ? 16.2 : zoom);
    }
  }

  /// Switches the focused ward (Local Body Admin only) and flies to it —
  /// shared by the polygon tap, the index-list tap, and the ward chips.
  void _drillInto(String wardId) {
    if (wardId == _wardId) return;
    if (_isWardAdmin && wardId != _ownWardId) return;
    setState(() => _wardId = wardId);
    _reload(refit: true);
  }

  /// Ray-casting point-in-polygon test, used to turn a map tap into a ward
  /// selection (the "click a region to drill in" interaction).
  static bool _pointInPolygon(LatLng point, List<LatLng> polygon) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final pi = polygon[i];
      final pj = polygon[j];
      final crosses = (pi.latitude > point.latitude) !=
              (pj.latitude > point.latitude) &&
          point.longitude <
              (pj.longitude - pi.longitude) *
                      (point.latitude - pi.latitude) /
                      (pj.latitude - pi.latitude) +
                  pi.longitude;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  void _onMapTap(TapPosition _, LatLng point) {
    for (final entry in _boundaries.entries) {
      if (_pointInPolygon(point, entry.value)) {
        _drillInto(entry.key);
        return;
      }
    }
    setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final wardNo = _wardNumbers[_wardId];
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- breadcrumb identity: municipality › ward ----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              _municipalityName ?? ' ',
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    wardNo != null ? 'Ward $wardNo' : 'Ward Map',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (wardNo != null)
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            WardAnalyticsScreen(wardId: _wardId!),
                      ),
                    ),
                    icon: const Icon(Icons.insights_outlined, size: 16),
                    label: const Text('Analytics'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(color: AppColors.navy),
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else ...[
            // ---- the choropleth map ----
            //
            // Deliberately OUTSIDE the scrolling list below: flutter_map's
            // pinch-to-zoom is a two-finger ScaleGestureRecognizer, and if
            // any Scrollable ancestor is competing for the same pointers the
            // gesture arena hands the drag to the list instead of the map —
            // pinch silently does nothing (though taps, like the +/- zoom
            // buttons, still work fine). Giving the map a Scrollable-free
            // parent removes that conflict entirely.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 340,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCameraFit: _wardCameraFit,
                          interactionOptions: const InteractionOptions(
                            flags:
                                InteractiveFlag.all & ~InteractiveFlag.rotate,
                          ),
                          onMapReady: () => _mapReady = true,
                          onTap: _onMapTap,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName:
                                'com.example.platform_mobile',
                          ),
                          // Every ward in the municipality, colour-coded —
                          // the focused ward gets the dark highlight border.
                          PolygonLayer(polygons: [
                            for (final entry in _boundaries.entries)
                              Polygon(
                                points: entry.value,
                                color: _wardColor(_wardNumbers[entry.key] ?? 1)
                                    .withValues(
                                        alpha:
                                            entry.key == _wardId ? 0.30 : 0.15),
                                borderColor: entry.key == _wardId
                                    ? AppColors.navy
                                    : _wardColor(_wardNumbers[entry.key] ?? 1),
                                borderStrokeWidth:
                                    entry.key == _wardId ? 2.6 : 1.4,
                                label: _wardNumbers[entry.key] != null
                                    ? 'Ward ${_wardNumbers[entry.key]}'
                                    : null,
                                labelStyle: TextStyle(
                                  color: entry.key == _wardId
                                      ? AppColors.navy
                                      : AppColors.textMuted,
                                  fontSize: entry.key == _wardId ? 13 : 11,
                                  fontWeight: entry.key == _wardId
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                          ]),
                          MarkerLayer(markers: [
                            // Citizen households under the landmarks.
                            if (_showCitizens)
                              for (final pin in _pins)
                                Marker(
                                  point:
                                      LatLng(pin.latitude, pin.longitude),
                                  width: 18,
                                  height: 18,
                                  child: GestureDetector(
                                    onTap: () => _focusOn(pin,
                                        LatLng(pin.latitude, pin.longitude)),
                                    child: _CitizenDot(
                                      pin: pin,
                                      selected: identical(_selected, pin),
                                    ),
                                  ),
                                ),
                            for (final poi in _visiblePois)
                              Marker(
                                point: LatLng(poi.latitude, poi.longitude),
                                width: 34,
                                height: 34,
                                child: GestureDetector(
                                  onTap: () => setState(() => _selected =
                                      identical(_selected, poi)
                                          ? null
                                          : poi),
                                  child: _PoiBadge(
                                    poi: poi,
                                    selected: identical(_selected, poi),
                                  ),
                                ),
                              ),
                          ]),
                          const SimpleAttributionWidget(
                            source: Text('OpenStreetMap contributors'),
                          ),
                        ],
                      ),
                      // ---- navigation controls ----
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Column(
                          children: [
                            _MapButton(
                              icon: Icons.add,
                              tooltip: 'Zoom in',
                              onTap: () => _zoomBy(1),
                            ),
                            const SizedBox(height: 6),
                            _MapButton(
                              icon: Icons.remove,
                              tooltip: 'Zoom out',
                              onTap: () => _zoomBy(-1),
                            ),
                            const SizedBox(height: 6),
                            _MapButton(
                              icon: Icons.crop_free,
                              tooltip: 'Fit ward',
                              onTap: _fitWard,
                            ),
                            // Local Body Admin only — a ward admin's map
                            // never shows anything beyond their own ward, so
                            // there is no wider "municipality" view to fit.
                            if (!_isWardAdmin) ...[
                              const SizedBox(height: 6),
                              _MapButton(
                                icon: Icons.travel_explore,
                                tooltip: 'Whole municipality',
                                onTap: _fitMunicipality,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // ---- everything below the map scrolls on its own ----
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  // ---- ward index panel: tap to drill in (Local Body only —
                  // a ward admin's jurisdiction is a single ward, so there is
                  // nothing else in this list to switch to) ----
                  if (!_isWardAdmin) ...[
                    Text(
                      'Wards in ${_municipalityName ?? 'this municipality'}',
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in _wardNumbers.entries)
                          _WardChip(
                            wardNo: entry.value,
                            color: _wardColor(entry.value),
                            selected: entry.key == _wardId,
                            onTap: () => _drillInto(entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  // ---- layer toggles ----
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final category in PoiCategory.values)
                        if (_pois.any((p) => p.category == category))
                          FilterChip(
                            avatar: Icon(
                              poiCategoryIcon(category),
                              size: 15,
                              color: poiCategoryColor(category),
                            ),
                            label: Text(category.label),
                            selected:
                                !_hiddenCategories.contains(category),
                            showCheckmark: false,
                            labelStyle: const TextStyle(fontSize: 12),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() {
                              _hiddenCategories = {..._hiddenCategories};
                              if (!_hiddenCategories.remove(category)) {
                                _hiddenCategories.add(category);
                              }
                            }),
                          ),
                      FilterChip(
                        avatar: const Icon(Icons.home,
                            size: 15, color: AppColors.navy),
                        label: Text('Citizens (${_pins.length})'),
                        selected: _showCitizens,
                        showCheckmark: false,
                        labelStyle: const TextStyle(fontSize: 12),
                        visualDensity: VisualDensity.compact,
                        onSelected: (v) => setState(() => _showCitizens = v),
                      ),
                    ],
                  ),
                  if (_selected != null) ...[
                    const SizedBox(height: 10),
                    _SelectionCard(selected: _selected!),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Places in this ward (${_visiblePois.length})',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_pois.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'No landmarks recorded for this ward yet.',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13),
                      ),
                    ),
                  for (final poi in _visiblePois)
                    _PoiTile(
                      poi: poi,
                      selected: identical(_selected, poi),
                      // Tapping a place glides the map onto it.
                      onTap: () => _focusOn(
                          poi, LatLng(poi.latitude, poi.longitude)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Small round control button floating over the map.
class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.white,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 20, color: AppColors.navy),
          ),
        ),
      ),
    );
  }
}

/// Ward index-list entry — the sidebar-style chip a Local Body Admin taps to
/// drill into a ward. Only ever shown to Local Body Admins, whose
/// jurisdiction genuinely is every ward, so every chip here is always a real,
/// reachable ward — nothing to grey out or lock.
class _WardChip extends StatelessWidget {
  const _WardChip({
    required this.wardNo,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final int wardNo;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.14) : AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                'Ward $wardNo',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.navy : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- markers -----------------------------------------------------------------

class _PoiBadge extends StatelessWidget {
  const _PoiBadge({required this.poi, required this.selected});

  final WardPoi poi;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = poiCategoryColor(poi.category);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: selected ? 3 : 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: selected ? 0.4 : 0.25),
            blurRadius: selected ? 6 : 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        poiCategoryIcon(poi.category),
        size: selected ? 18 : 16,
        color: AppColors.white,
      ),
    );
  }
}

class _CitizenDot extends StatelessWidget {
  const _CitizenDot({required this.pin, required this.selected});

  final CitizenPin pin;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = switch (pin.syncStatus) {
      'conflict' || 'failed' => AppColors.danger,
      'pending' => AppColors.warning,
      _ => AppColors.navy,
    };
    return Center(
      child: Container(
        width: selected ? 16 : 11,
        height: selected ? 16 : 11,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white, width: 1.5),
        ),
      ),
    );
  }
}

// ---- selection + list widgets ------------------------------------------------

class _SelectionCard extends StatelessWidget {
  const _SelectionCard({required this.selected});

  final Object selected;

  @override
  Widget build(BuildContext context) {
    final (icon, color, title, subtitle) = switch (selected) {
      WardPoi poi => (
          poiCategoryIcon(poi.category),
          poiCategoryColor(poi.category),
          '${poi.name}${poi.nameNp != null ? ' · ${poi.nameNp}' : ''}',
          '${poi.category.label} · ${poi.category.labelNp}'
              '${poi.description != null ? '\n${poi.description}' : ''}',
        ),
      CitizenPin pin => (
          Icons.home,
          AppColors.navy,
          pin.name,
          'Registered household · ${pin.syncStatus}',
        ),
      _ => (Icons.place, AppColors.textMuted, '', ''),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PoiTile extends StatelessWidget {
  const _PoiTile({
    required this.poi,
    required this.selected,
    required this.onTap,
  });

  final WardPoi poi;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = poiCategoryColor(poi.category);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: selected ? color : AppColors.border,
                  width: selected ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child:
                      Icon(poiCategoryIcon(poi.category), size: 18, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poi.name,
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${poi.category.label}'
                        '${poi.nameNp != null ? ' · ${poi.nameNp}' : ''}',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${poi.latitude.toStringAsFixed(4)}, '
                  '${poi.longitude.toStringAsFixed(4)}',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 10.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---- ward styling (category icon/colour lives in poi_style.dart) -------------

/// Ward choropleth palette — D3's 20-colour "category20" set, chosen because
/// Kathmandu Metropolitan City has 32 real wards; a 9- or 10-colour palette
/// would repeat every third ward and make neighbours hard to tell apart.
/// Assigned by ward number so a ward always gets the same colour regardless
/// of view.
const List<Color> _wardPalette = [
  Color(0xFF1F77B4),
  Color(0xFFAEC7E8),
  Color(0xFFFF7F0E),
  Color(0xFFFFBB78),
  Color(0xFF2CA02C),
  Color(0xFF98DF8A),
  Color(0xFFD62728),
  Color(0xFFFF9896),
  Color(0xFF9467BD),
  Color(0xFFC5B0D5),
  Color(0xFF8C564B),
  Color(0xFFC49C94),
  Color(0xFFE377C2),
  Color(0xFFF7B6D2),
  Color(0xFF7F7F7F),
  Color(0xFFC7C7C7),
  Color(0xFFBCBD22),
  Color(0xFFDBDB8D),
  Color(0xFF17BECF),
  Color(0xFF9EDAE5),
];

Color _wardColor(int wardNo) => _wardPalette[(wardNo - 1) % _wardPalette.length];
