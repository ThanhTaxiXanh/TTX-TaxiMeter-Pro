import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/map/map_source_service.dart';
import '../common/widgets.dart';

class MapSettingsScreen extends ConsumerStatefulWidget {
  const MapSettingsScreen({super.key});

  @override
  ConsumerState<MapSettingsScreen> createState() => _MapSettingsScreenState();
}

class _MapSettingsScreenState extends ConsumerState<MapSettingsScreen> {
  String _theme = 'auto';
  String _family = 'standard';
  int _warn = 300;
  bool _hasFile = false;
  String? _msg;
  bool _err = false;
  bool _loaded = false;

  MapSourceService get _svc => ref.read(mapSourceServiceProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String t = await _svc.loadTheme();
    final String f = await _svc.loadFamily();
    final int w = await _svc.loadWarnM();
    final bool has = await _svc.savedPath() != null;
    if (mounted) {
      setState(() {
        _theme = t;
        _family = f;
        _warn = w;
        _hasFile = has;
        _loaded = true;
      });
    }
  }

  Future<void> _pick() async {
    try {
      final String? dest = await _svc.pickAndImport();
      if (dest != null) {
        setState(() {
          _hasFile = true;
          _msg = 'Đã nhận file bản đồ.';
          _err = false;
        });
      }
    } catch (e) {
      setState(() {
        _msg = 'File không phải bản đồ PMTiles hợp lệ: $e';
        _err = true;
      });
    }
  }

  Widget _segmentGroup(ThemeData t, {required String title, String? hint, required Widget child}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(title: title),
          AppCard(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(width: double.infinity, child: child),
                if (hint != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    hint,
                    style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bản đồ')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final ThemeData t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Bản đồ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          SectionHeader(title: 'Dữ liệu bản đồ'),
          AppCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (_hasFile ? t.colorScheme.primary : t.colorScheme.error).withOpacity(0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    _hasFile ? Icons.check_circle : Icons.error_outline,
                    color: _hasFile ? t.colorScheme.primary : t.colorScheme.error,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        _hasFile ? 'Đã có file bản đồ' : 'Chưa có file bản đồ',
                        style: t.textTheme.titleMedium?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _hasFile
                            ? 'Bản đồ offline chạy trên máy, không cần mạng.'
                            : 'Chọn file .pmtiles để dùng bản đồ offline.',
                        style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('map_pick'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                  onPressed: _pick,
                  child: Text(_hasFile ? 'Đổi file' : 'Chọn file'),
                ),
              ],
            ),
          ),
          if (_msg != null)
            NoticeCard(
              message: _msg!,
              tone: _err ? NoticeTone.error : NoticeTone.success,
              filled: true,
              margin: const EdgeInsets.only(top: 10),
            ),
          const SizedBox(height: 6),
          _segmentGroup(
            t,
            title: 'Giao diện bản đồ',
            hint: 'Tự động đổi theo giờ trong ngày.',
            child: SegmentedButton<String>(
              key: const Key('map_theme'),
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'auto', label: Text('Tự động')),
                ButtonSegment<String>(value: 'light', label: Text('Sáng')),
                ButtonSegment<String>(value: 'dark', label: Text('Tối')),
              ],
              selected: <String>{_theme},
              onSelectionChanged: (Set<String> v) {
                setState(() => _theme = v.first);
                _svc.saveTheme(v.first);
              },
            ),
          ),
          _segmentGroup(
            t,
            title: 'Kiểu bản đồ',
            hint: 'Hiện đại 3D dùng màu và khối nổi mạnh hơn.',
            child: SegmentedButton<String>(
              key: const Key('map_family'),
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'standard', label: Text('Chuẩn 3D')),
                ButtonSegment<String>(value: 'modern', label: Text('Hiện đại 3D')),
              ],
              selected: <String>{_family},
              onSelectionChanged: (Set<String> v) {
                setState(() => _family = v.first);
                _svc.saveFamily(v.first);
              },
            ),
          ),
          _segmentGroup(
            t,
            title: 'Cảnh báo khoảng cách tới biển',
            hint: 'Biển phía trước trong khoảng này sẽ hiện trên màn hình bản đồ.',
            child: SegmentedButton<int>(
              key: const Key('map_warn'),
              segments: const <ButtonSegment<int>>[
                ButtonSegment<int>(value: 200, label: Text('200 m')),
                ButtonSegment<int>(value: 300, label: Text('300 m')),
                ButtonSegment<int>(value: 500, label: Text('500 m')),
              ],
              selected: <int>{_warn},
              onSelectionChanged: (Set<int> v) {
                setState(() => _warn = v.first);
                _svc.saveWarnM(v.first);
              },
            ),
          ),
        ],
      ),
    );
  }
}
