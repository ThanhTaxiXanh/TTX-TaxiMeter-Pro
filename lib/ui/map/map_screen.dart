import 'dart:async';
import 'dart:math' as math show sin, cos;
import 'dart:math' show Point;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../app/providers.dart';
import '../../core/geo.dart';
import '../../data/map/map_source_service.dart';
import '../../data/map/pmtiles_reader.dart';
import '../../domain/traffic/speed_limit.dart';
import '../../domain/traffic/traffic_geojson.dart';
import '../../domain/traffic/traffic_models.dart';
import '../common/format.dart';
import '../common/theme.dart';
import '../common/widgets.dart';
import 'map_icons.dart';
import 'report_sheet.dart';
import 'speed_limit_sign.dart';

/// Ban do offline 3D (MapLibre doc PMTiles qua may chu tile 127.0.0.1) + bien bao,
/// camera, POI. Cac nut tu an sau 5 giay, cham vao ban do de hien lai.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const Duration _hideAfter = Duration(seconds: 5);
  static const double _tilt = 60;
  static const double _followZoom = 18.2;
  static const double _maxZoom = 20.5;

  /// Xe nam o ~75% chieu cao ban do (tinh tu tren xuong); khoang nhin xa duoc tu hieu chinh.
  static const double _carFraction = 0.75;
  double _lookAheadM = 75;
  bool _calibrating = false;
  final SpeedLimitTracker _limit = SpeedLimitTracker();
  String? _roadKey;
  int _lastLimitLat = 0, _lastLimitLng = 0;
  bool _hasLimitPos = false;

  late final MapSourceService _service = ref.read(mapSourceServiceProvider);
  String? _baseUrl;
  PmTilesHeader? _header;
  String? _error;
  bool _loading = true;

  String _theme = 'auto'; // auto | light | dark
  String _family = 'standard'; // standard | modern
  Timer? _themeTimer;
  Timer? _hideTimer;
  bool _uiVisible = true;
  bool _following = true;

  MapLibreMapController? _map;
  bool _styleReady = false;
  final Set<String> _icons = <String>{};
  final HeadingTracker _heading = HeadingTracker();

  int _speedKmh = 0;
  int _limitKmh = 0;
  String _street = '';
  NearestPoi? _fuel;
  NearestPoi? _ev;
  List<NearbySign> _ahead = const <NearbySign>[];
  int _lat = 0, _lng = 0;
  bool _hasPos = false;
  int _lastStreetMs = 0;
  int _warnM = 300;
  List<NearbySign> _aheadAll = const <NearbySign>[];
  bool _pushed = false;
  int _pushLat = 0, _pushLng = 0, _pushHeading = -1;
  int _cmdLat = 0, _cmdLng = 0;
  int _heading_ = -1;
  int _streetLat = 0, _streetLng = 0;
  bool _hasStreetPos = false;

  @override
  void initState() {
    super.initState();
    _start();
    _showUi();
    _themeTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_theme == 'auto' && mounted) _applyTheme();
    });
  }

  bool get _light {
    if (_theme == 'light') return true;
    if (_theme == 'dark') return false;
    return !isNightVn(ref.read(clockProvider)());
  }

  String? get _styleUrl => _baseUrl == null ? null : _service.styleUrlFor(light: _light, family: _family);

  Future<void> _start() async {
    try {
      _theme = await _service.loadTheme();
      _family = await _service.loadFamily();
      _warnM = await _service.loadWarnM();
      final String? path = await _service.savedPath();
      if (path == null) {
        setState(() => _loading = false);
        return;
      }
      final String url = await _service.startFromPath(path);
      if (!mounted) return;
      setState(() {
        _baseUrl = url;
        _header = _service.header;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Không mở được file bản đồ: $e';
        });
      }
    }
  }

  Future<void> _pick() async {
    setState(() => _loading = true);
    try {
      final String? dest = await _service.pickAndImport();
      if (dest == null) {
        setState(() => _loading = false);
        return;
      }
      _styleReady = false;
      _map = null;
      await _start();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'File không phải bản đồ PMTiles hợp lệ: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _themeTimer?.cancel();
    _service.stop();
    super.dispose();
  }

  // ---- giao dien tu an sau 5 giay ----
  void _showUi() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_hideAfter, () {
      if (mounted) setState(() => _uiVisible = false);
    });
    if (!_uiVisible && mounted) setState(() => _uiVisible = true);
  }

  // ---- giao dien Sang / Toi / Tu dong ----
  void _cycleTheme() {
    _showUi();
    setState(() => _theme = _theme == 'auto' ? 'light' : (_theme == 'light' ? 'dark' : 'auto'));
    _service.saveTheme(_theme);
    _applyTheme();
  }

  void _applyTheme() {
    // Doi styleString -> MapLibre nap lai style, goi onStyleLoaded.
    _styleReady = false;
    _icons.clear();
    if (mounted) setState(() {});
  }

  // ---- lop du lieu tren ban do ----
  Future<void> _onStyleLoaded() async {
    final MapLibreMapController? m = _map;
    if (m == null) return;
    await m.addGeoJsonSource('signs', signsGeoJson(const <NearbySign>[]));
    await m.addSymbolLayer(
      'signs',
      'signs-layer',
      const SymbolLayerProperties(
        iconImage: <Object>['get', 'icon'],
        iconSize: 0.6,
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
        iconPitchAlignment: 'viewport',
      ),
    );
    await m.addGeoJsonSource('poi', poiGeoJson(const <Poi>[]));
    await m.addSymbolLayer(
      'poi',
      'poi-layer',
      const SymbolLayerProperties(
        iconImage: <Object>['get', 'icon'],
        iconSize: 0.65,
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
        iconPitchAlignment: 'viewport',
      ),
    );
    _styleReady = true;
    await _refreshOverlays();
  }

  Future<void> _ensureIcons(Iterable<String> names) async {
    final MapLibreMapController? m = _map;
    if (m == null) return;
    for (final String n in names) {
      if (_icons.contains(n)) continue;
      final bytes = await renderMapIcon(n);
      if (bytes == null) continue;
      await m.addImage(n, bytes);
      _icons.add(n);
    }
  }

  void _onCameraIdle() {
    final CameraPosition? c = _map?.cameraPosition;
    if (_following && c != null && _hasPos) {
      final int lat = (c.target.latitude * 10000000).round();
      final int lng = (c.target.longitude * 10000000).round();
      // Camera lech xa diem dich da lenh -> nguoi dung tu keo ban do: thoi bam theo xe.
      if (distanceMm(lat, lng, _cmdLat, _cmdLng) > 80000) {
        setState(() => _following = false);
      }
    }
    _calibrate();
    _refreshOverlays();
  }

  /// Do vi tri xe tren man hinh va chinh khoang nhin xa de xe nam ~75% chieu cao.
  Future<void> _calibrate() async {
    final MapLibreMapController? m = _map;
    if (m == null || !_following || !_hasPos || _heading_ < 0 || _calibrating || !mounted) return;
    _calibrating = true;
    try {
      final Size size = MediaQuery.of(context).size;
      final double dpr = MediaQuery.of(context).devicePixelRatio;
      final Point<num> sp = await m.toScreenLocation(LatLng(_lat / 10000000.0, _lng / 10000000.0));
      final double y = sp.y.toDouble();
      final double h = y > size.height ? size.height * dpr : size.height;
      final double off = y / h - 0.5;
      if (off > 0.04 && off < 0.6) {
        final double ratio = (_carFraction - 0.5) / off;
        _lookAheadM = (_lookAheadM * (1 + (ratio - 1) * 0.6)).clamp(10.0, 300.0);
      }
    } catch (_) {
    } finally {
      _calibrating = false;
    }
  }

  bool _refreshing = false;
  bool _pending = false;

  Future<void> _refreshOverlays() async {
    final MapLibreMapController? m = _map;
    final CameraPosition? cam = m?.cameraPosition;
    if (m == null || cam == null || !_styleReady) return;
    if (_following && _hasPos) {
      // Dang bam theo xe: chi ve bien/POI phia truoc xe (<= 2 km), nap lai khi xe di chuyen.
      _pushed = false;
      await _pushAhead(_lat, _lng, _heading_);
      return;
    }
    if (_refreshing) {
      _pending = true;
      return;
    }
    _refreshing = true;
    try {
      final int lat = (cam.target.latitude * 10000000).round();
      final int lng = (cam.target.longitude * 10000000).round();
      final SignIndex? idx = ref.read(signIndexProvider).valueOrNull;
      if (idx != null) {
        final List<NearbySign> v = viewportSigns(idx, lat, lng, cam.zoom);
        await _ensureIcons(v.map((NearbySign n) => signIconName(n.sign)).toSet());
        await m.setGeoJsonSource('signs', signsGeoJson(v));
      }
      final List<Poi>? poi = ref.read(poiProvider).valueOrNull;
      if (poi != null) {
        final List<Poi> v = viewportPoi(poi, lat, lng, cam.zoom);
        await _ensureIcons(v.map(poiIconName).toSet());
        await m.setGeoJsonSource('poi', poiGeoJson(v));
      }
    } catch (_) {
      // Ve lai o lan camera dung tiep theo.
    } finally {
      _refreshing = false;
    }
    if (_pending && mounted) {
      _pending = false;
      await _refreshOverlays();
    }
  }

  // ---- vi tri nguoi dung ----
  Future<void> _onLocation(UserLocation loc) async {
    final int lat = (loc.position.latitude * 10000000).round();
    final int lng = (loc.position.longitude * 10000000).round();
    _lat = lat;
    _lng = lng;
    final bool first = !_hasPos;
    _hasPos = true;
    _heading.update(lat, lng);
    final double? b = loc.bearing;
    final int h = (b != null && b >= 0 && (loc.speed ?? 0) > 1) ? b.round() % 360 : _heading.headingDeg;
    final int kmh = ((loc.speed ?? 0) * 3.6).round();

    _heading_ = h;
    final SignIndex? idx = ref.read(signIndexProvider).valueOrNull;
    List<NearbySign> all = _aheadAll;
    if (idx != null) {
      if (h >= 0) {
        // Bien toc do chi co hieu luc sau khi xe da qua bien (hoac ngay tai bien), cung huong di.
        for (final NearbySign n in idx.nearby(lat, lng, 80)) {
          if (n.sign.kind != SignKind.maxSpeed || n.sign.speedKmh <= 0) continue;
          if (n.sign.dirDeg >= 0 && angleDiffDeg(n.sign.dirDeg, h) > 60) continue;
          final bool passed = n.distanceM <= 12 || angleDiffDeg(n.bearingDeg, h) > 100;
          if (!passed) continue;
          if (_limit.limitKmh != n.sign.speedKmh || !_limit.fromSign) _limit.onSignPassed(n.sign.speedKmh);
          break;
        }
      }
      all = aheadSigns(idx, lat, lng, h);
    }
    await _updateLimitRoad(lat, lng);
    final int limit = _limit.limitKmh;
    final List<Poi>? poi = ref.read(poiProvider).valueOrNull;
    NearestPoi? fuel = _fuel, ev = _ev;
    if (poi != null) {
      fuel = nearestPoi(poi, lat, lng, <String>{'fuel'});
      ev = nearestPoi(poi, lat, lng, <String>{'charging_station', 'charging_station_motorcycle'});
    }
    if (!mounted) return;
    setState(() {
      _speedKmh = kmh;
      _limitKmh = limit;
      _aheadAll = all;
      _ahead = all.where((NearbySign n) => n.distanceM > 5 && n.distanceM <= _warnM).take(3).toList();
      _fuel = fuel;
      _ev = ev;
    });

    if (first || _following) {
      // Goc nhin 3D nghieng, huong theo chieu di, xe nam thap hon giua man hinh.
      LatLng target = loc.position;
      if (h >= 0) {
        final double r = h * 3.141592653589793 / 180.0;
        final double dLat = _lookAheadM * _cos(r) / 111320.0;
        final double dLng = _lookAheadM * _sin(r) / (111320.0 * _cos(loc.position.latitude * 3.141592653589793 / 180.0));
        target = LatLng(loc.position.latitude + dLat, loc.position.longitude + dLng);
      }
      _cmdLat = (target.latitude * 10000000).round();
      _cmdLng = (target.longitude * 10000000).round();
      await _map?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
        target: target,
        zoom: first ? _followZoom : (_map?.cameraPosition?.zoom ?? _followZoom),
        tilt: _tilt,
        bearing: h >= 0 ? h.toDouble() : 0,
      )));
    }
    if (_following) {
      final bool need = needsAheadRefresh(
        hasLast: _pushed,
        lastLatE7: _pushLat,
        lastLngE7: _pushLng,
        lastHeadingDeg: _pushHeading,
        latE7: lat,
        lngE7: lng,
        headingDeg: h,
      );
      if (need) await _pushAhead(lat, lng, h);
    }
    await _updateStreet(loc.position, lat, lng);
  }

  /// Doc duong hien tai tu tile (offline): cap nhat gioi han toc do theo loai duong / khu dan cu.
  Future<void> _updateLimitRoad(int lat, int lng) async {
    if (_hasLimitPos && distanceMm(_lastLimitLat, _lastLimitLng, lat, lng) < 6000) return;
    final int moved = _hasLimitPos ? distanceMm(_lastLimitLat, _lastLimitLng, lat, lng) ~/ 1000 : 0;
    _lastLimitLat = lat;
    _lastLimitLng = lng;
    _hasLimitPos = true;
    final RoadInfo? road = await _service.roadInfoAt(lat, lng, preferKey: _roadKey);
    _limit.onRoad(road, movedM: moved);
    _roadKey = _limit.road?.key;
  }

  /// Ve bien + POI phia truoc xe (<= 2 km) len ban do.
  Future<void> _pushAhead(int lat, int lng, int h) async {
    final MapLibreMapController? m = _map;
    if (m == null || !_styleReady || _refreshing) return;
    _refreshing = true;
    try {
      final SignIndex? idx = ref.read(signIndexProvider).valueOrNull;
      if (idx != null) {
        final List<NearbySign> v = aheadSigns(idx, lat, lng, h);
        await _ensureIcons(v.map((NearbySign n) => signIconName(n.sign)).toSet());
        await m.setGeoJsonSource('signs', signsGeoJson(v));
      }
      final List<Poi>? poi = ref.read(poiProvider).valueOrNull;
      if (poi != null) {
        final List<Poi> v = poiAhead(poi, lat, lng, h);
        await _ensureIcons(v.map(poiIconName).toSet());
        await m.setGeoJsonSource('poi', poiGeoJson(v));
      }
      _pushed = true;
      _pushLat = lat;
      _pushLng = lng;
      _pushHeading = h;
    } catch (_) {
      // Thu lai o lan cap nhat vi tri ke tiep.
    } finally {
      _refreshing = false;
    }
  }

  static double _sin(double r) => math.sin(r);
  static double _cos(double r) => math.cos(r);

  /// Ten duong: doc truc tiep tu tile PMTiles (offline), du phong bang lop dang hien thi.
  Future<void> _updateStreet(LatLng pos, int lat, int lng) async {
    final int now = ref.read(clockProvider)();
    if (now - _lastStreetMs < 1200) return;
    if (_hasStreetPos && distanceMm(_streetLat, _streetLng, lat, lng) < 8000) return;
    _lastStreetMs = now;
    String? name = await _service.streetNameAt(lat, lng);
    final MapLibreMapController? m = _map;
    if (name == null && m != null && _styleReady) {
      try {
        final Point<num> sp = await m.toScreenLocation(pos);
        final List<dynamic> feats = await m.queryRenderedFeatures(
            Point<double>(sp.x.toDouble(), sp.y.toDouble()), <String>[], null);
        for (final dynamic f in feats) {
          final dynamic props = f is Map ? f['properties'] : null;
          if (props is Map) {
            final dynamic n = props['name:vi'] ?? props['name'] ?? props['name_vi'];
            if (n is String && n.isNotEmpty) {
              name = n;
              break;
            }
          }
        }
      } catch (_) {}
    }
    _streetLat = lat;
    _streetLng = lng;
    _hasStreetPos = true;
    if (mounted && name != null && name != _street) setState(() => _street = name!);
  }

  Future<void> _chooseFamily() async {
    _showUi();
    await showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext c) => StatefulBuilder(
        builder: (BuildContext c, StateSetter set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(c).colorScheme.onSurfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                SectionHeader(title: 'Kiểu bản đồ'),
                SegmentedButton<String>(
                  key: const Key('family_picker'),
                  segments: const <ButtonSegment<String>>[
                    ButtonSegment<String>(value: 'standard', label: Text('Chuẩn 3D')),
                    ButtonSegment<String>(value: 'modern', label: Text('Hiện đại 3D')),
                  ],
                  selected: <String>{_family},
                  onSelectionChanged: (Set<String> v) {
                    set(() {});
                    setState(() => _family = v.first);
                    _service.saveFamily(v.first);
                    _applyTheme();
                  },
                ),
                const SizedBox(height: 8),
                SectionHeader(title: 'Cảnh báo khoảng cách tới biển'),
                SegmentedButton<int>(
                  key: const Key('warn_picker'),
                  segments: const <ButtonSegment<int>>[
                    ButtonSegment<int>(value: 200, label: Text('200 m')),
                    ButtonSegment<int>(value: 300, label: Text('300 m')),
                    ButtonSegment<int>(value: 500, label: Text('500 m')),
                  ],
                  selected: <int>{_warnM},
                  onSelectionChanged: (Set<int> v) {
                    set(() {});
                    setState(() {
                      _warnM = v.first;
                      _ahead = _aheadAll.where((NearbySign n) => n.distanceM > 5 && n.distanceM <= _warnM).take(3).toList();
                    });
                    _service.saveWarnM(v.first);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _recenter() async {
    _showUi();
    setState(() => _following = true);
    _pushed = false;
    if (_hasPos) {
      await _map?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
        target: LatLng(_lat / 1e7, _lng / 1e7),
        zoom: _followZoom,
        tilt: _tilt,
        bearing: _heading.headingDeg >= 0 ? _heading.headingDeg.toDouble() : 0,
      )));
    }
  }

  Future<void> _report() async {
    _showUi();
    if (!_hasPos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có vị trí GPS để báo cáo.')),
      );
      return;
    }
    final bool saved = await showReportSheet(context, ref, latE7: _lat, lngE7: _lng);
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu báo cáo biển báo.')),
      );
    }
  }

  // ---- giao dien ----
  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SignIndex>>(signIndexProvider, (_, __) => _refreshOverlays());
    ref.listen<AsyncValue<List<Poi>>>(poiProvider, (_, __) => _refreshOverlays());
    return Scaffold(
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_styleUrl == null || _header == null) {
      return SafeArea(
        child: Stack(
          children: <Widget>[
            Positioned(top: 8, left: 8, child: BackButton(onPressed: () => Navigator.maybePop(context))),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const EmptyState(
                      icon: Icons.map_outlined,
                      title: 'Chưa có bản đồ offline',
                      message: 'Tải file vietnam.pmtiles về điện thoại rồi bấm nút bên dưới để chọn file. '
                          'Bản đồ chạy hoàn toàn trên máy, không cần mạng.',
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    FilledButton.icon(
                      key: const Key('pick_map_body'),
                      onPressed: _pick,
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Chọn file bản đồ'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    final PmTilesHeader h = _header!;
    final bool over = _limitKmh > 0 && _speedKmh > _limitKmh;
    return Stack(
      children: <Widget>[
        MapLibreMap(
          key: const ValueKey<String>('map'),
          styleString: _styleUrl!,
          initialCameraPosition: CameraPosition(
            target: LatLng(h.centerLatE7 / 1e7, h.centerLonE7 / 1e7),
            zoom: h.centerZoom.toDouble().clamp(h.minZoom.toDouble(), h.maxZoom.toDouble()),
            tilt: _tilt,
          ),
          minMaxZoomPreference: MinMaxZoomPreference(h.minZoom.toDouble(), _maxZoom),
          trackCameraPosition: true,
          compassEnabled: false,
          myLocationEnabled: true,
          myLocationTrackingMode: MyLocationTrackingMode.none,
          myLocationRenderMode: MyLocationRenderMode.gps,
          onMapCreated: (MapLibreMapController c) => _map = c,
          onStyleLoadedCallback: _onStyleLoaded,
          onCameraIdle: _onCameraIdle,
          onUserLocationUpdated: _onLocation,
          onMapClick: (_, __) => _showUi(),
          onCameraTrackingDismissed: () {
            if (mounted) setState(() => _following = false);
          },
        ),
        // Thong tin luon hien; chi nhom nut ben phai tu an sau 5 giay (cham ban do de hien lai).
        SafeArea(child: _overlay(over)),
      ],
    );
  }

  /// Khung kinh mo (kinh mo toi) giu chu doc duoc tren moi kieu ban do.
  Widget _glass({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(10),
    double radius = 16,
    bool pill = false,
  }) =>
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.62),
          borderRadius: BorderRadius.circular(pill ? 999 : radius),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
      );

  Widget _roundButton(Key key, IconData icon, VoidCallback onTap, {String? tooltip, bool active = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.62),
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? TtxTheme.seed : Colors.white.withOpacity(0.16),
              width: active ? 2 : 1,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3)),
            ],
          ),
          child: IconButton(
            key: key,
            tooltip: tooltip,
            iconSize: 26,
            color: active ? const Color(0xFF7BF0CB) : Colors.white,
            icon: Icon(icon),
            onPressed: onTap,
          ),
        ),
      );

  Widget _poiChip(Key key, IconData icon, Color color, String label, NearestPoi? p) {
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: _glass(
        pill: true,
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
        child: Row(
          key: key,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                p.poi.name.isEmpty ? label : p.poi.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Text(formatDistance(p.distanceM), style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _overlay(bool over) {
    final IconData themeIcon = _theme == 'auto'
        ? Icons.brightness_auto
        : (_theme == 'light' ? Icons.light_mode : Icons.dark_mode);
    return Stack(
      children: <Widget>[
        // Tren: quay lai + POI gan nhat kem khoang cach.
        Positioned(
          top: 8,
          left: 8,
          right: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _roundButton(const Key('back'), Icons.arrow_back, () => Navigator.maybePop(context)),
              _poiChip(const Key('poi_fuel'), Icons.local_gas_station, Colors.lightBlueAccent, 'Trạm xăng', _fuel),
              _poiChip(const Key('poi_ev'), Icons.ev_station, Colors.greenAccent, 'Trạm sạc', _ev),
            ],
          ),
        ),
        // Phai: vi tri, giao dien, chon ban do.
        Positioned(
          right: 12,
          top: 120,
          child: AnimatedOpacity(
            opacity: _uiVisible ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: IgnorePointer(
              ignoring: !_uiVisible,
              child: Column(
                children: <Widget>[
              _roundButton(const Key('locate'), Icons.my_location, _recenter,
                  tooltip: 'Vị trí của tôi', active: _following),
              _roundButton(const Key('theme'), themeIcon, _cycleTheme,
                  tooltip: _theme == 'auto' ? 'Tự động theo giờ' : (_theme == 'light' ? 'Sáng' : 'Tối')),
              _roundButton(const Key('map_style'), Icons.layers, _chooseFamily, tooltip: 'Kiểu bản đồ'),
              _roundButton(const Key('pick_map'), Icons.folder_open, _pick, tooltip: 'Chọn file bản đồ'),
                ],
              ),
            ),
          ),
        ),
        // Trai duoi: bien phia truoc, gioi han toc do, toc do, bao cao.
        Positioned(
          left: 12,
          bottom: 84,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (_ahead.isNotEmpty)
                _glass(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    key: const Key('ahead'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (final NearbySign n in _ahead)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text('${signDisplayName(n.sign)}  ${formatDistance(n.distanceM)}'),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              if (_limitKmh > 0) SpeedLimitSign(kmh: _limitKmh, size: 76),
              const SizedBox(height: 10),
              Container(
                key: const Key('speedometer'),
                width: 84,
                height: 84,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.66),
                  border: Border.all(
                    color: over ? const Color(0xFFFF6B6B) : Colors.white.withOpacity(0.22),
                    width: 4,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: over
                          ? const Color(0x66FF5252)
                          : Colors.black.withOpacity(0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('$_speedKmh',
                        style: TextStyle(
                            color: over ? const Color(0xFFFF8A80) : Colors.white,
                            fontSize: 30,
                            height: 1.0,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    const Text('km/h',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 11, letterSpacing: 0.4)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Material(
                color: Colors.black.withOpacity(0.55),
                shape: const CircleBorder(),
                child: IconButton(
                  key: const Key('report'),
                  iconSize: 28,
                  color: Colors.white,
                  icon: const Icon(Icons.add_location_alt),
                  tooltip: 'Báo cáo biển báo',
                  onPressed: _report,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 4, top: 2),
                child: Text('Báo cáo', style: TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ],
          ),
        ),
        // Duoi: ten duong.
        Positioned(
          left: 110,
          right: 12,
          bottom: 16,
          child: _glass(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              key: const Key('street'),
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF7BF0CB),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('ĐANG ĐI',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 10, letterSpacing: 1.1)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _street.isEmpty ? '—' : _street,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
