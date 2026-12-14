import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/tariff/tariff_repository.dart';
import '../../domain/tariff/default_tariff.dart';
import '../../platform/files.dart';
import '../common/format.dart';
import '../common/widgets.dart';
import 'tariff_edit_screen.dart';

class TariffSettingsScreen extends ConsumerStatefulWidget {
  const TariffSettingsScreen({super.key});

  @override
  ConsumerState<TariffSettingsScreen> createState() => _TariffSettingsScreenState();
}

class _TariffSettingsScreenState extends ConsumerState<TariffSettingsScreen> {
  List<TariffSummary>? _items;
  String? _msg;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final List<TariffSummary> l = await ref.read(tariffRepositoryProvider).listConfigs();
    if (mounted) setState(() => _items = l);
  }

  void _say(String m, {bool error = false}) => setState(() {
        _msg = m;
        _error = error;
      });

  Future<void> _import() async {
    try {
      final bytes = await pickFileBytes(extensions: <String>['json']);
      if (bytes == null) return;
      final cfg = await ref
          .read(tariffRepositoryProvider)
          .importJson(utf8.decode(bytes), nowMs: ref.read(clockProvider)());
      _say('Đã nhập và chọn dùng biểu giá ${cfg.configId} phiên bản ${cfg.configVersion}.');
      await _reload();
    } catch (e) {
      _say(e.toString(), error: true);
    }
  }

  Future<void> _edit(Map<String, dynamic> base, {required bool isNew, required bool active}) async {
    final bool? ok = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
      builder: (_) => TariffEditScreen(base: base, isNew: isNew, wasActive: active),
    ));
    if (ok == true) {
      _say('Đã lưu biểu giá.');
      await _reload();
    }
  }

  Future<void> _select(TariffSummary t) async {
    try {
      await ref.read(tariffRepositoryProvider).select(t.configId, nowMs: ref.read(clockProvider)());
      _say('Đang dùng biểu giá ${t.configId} cho chuyến mới.');
      await _reload();
    } catch (e) {
      _say(e.toString(), error: true);
    }
  }

  String _summary(Map<String, dynamic> j) {
    final int tiers = (j['distanceTiers'] as List<dynamic>).length;
    final Map<String, dynamic> o = j['opening'] as Map<String, dynamic>;
    return 'Mở cửa ${formatVnd(o['fareVnd'] as int)} · $tiers bậc giá';
  }

  Widget _tariffCard(ThemeData t, TariffSummary item) => AppCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        borderColor: item.active ? t.colorScheme.primary.withOpacity(0.45) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(item.configId, style: t.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Phiên bản ${item.version} · ${_summary(item.json)}',
                        style: t.textTheme.bodySmall?.copyWith(
                          color: t.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.active) ...<Widget>[
                  const SizedBox(width: 8),
                  StatusPill(
                    label: 'ĐANG DÙNG',
                    color: t.colorScheme.primary,
                    icon: Icons.check_circle,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: <Widget>[
                if (!item.active)
                  TextButton(
                    key: Key('tariff_use_${item.configId}'),
                    onPressed: () => _select(item),
                    child: const Text('Chọn dùng'),
                  ),
                TextButton(
                  key: Key('tariff_edit_${item.configId}'),
                  onPressed: () => _edit(item.json, isNew: false, active: item.active),
                  child: const Text('Sửa'),
                ),
                TextButton(
                  key: Key('tariff_copy_${item.configId}'),
                  onPressed: () => _edit(
                    <String, dynamic>{...item.json, 'configId': '${item.configId}-ban-sao'},
                    isNew: true,
                    active: false,
                  ),
                  child: const Text('Nhân bản'),
                ),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    final List<TariffSummary>? items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Biểu giá')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('tariff_new'),
        onPressed: () => _edit(defaultTariffJson(effectiveFromMs: 0)..['configId'] = 'bieu-gia-moi', isNew: true, active: false),
        icon: const Icon(Icons.add),
        label: const Text('Thêm biểu giá'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: <Widget>[
          const NoticeCard(
            message: 'Lưu nhiều biểu giá (vd xe 4 chỗ, 7 chỗ) và chọn một biểu giá cho chuyến mới. '
                'Mỗi lần sửa tạo phiên bản mới; mỗi chuyến giữ biểu giá lúc bắt đầu. '
                'Biểu giá mặc định chỉ là mẫu.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('tariff_import'),
            onPressed: _import,
            icon: const Icon(Icons.upload_file),
            label: const Text('Nhập biểu giá từ tệp JSON'),
          ),
          if (_msg != null)
            NoticeCard(
              message: _msg!,
              tone: _error ? NoticeTone.error : NoticeTone.success,
              filled: true,
              margin: const EdgeInsets.only(top: 12),
            ),
          SectionHeader(title: 'Biểu giá đã lưu'),
          if (items == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (items.isEmpty)
            const EmptyState(
              icon: Icons.payments_outlined,
              title: 'Chưa có biểu giá',
              message: 'Bấm "Thêm biểu giá" hoặc nhập từ tệp JSON.',
            )
          else
            for (final TariffSummary item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _tariffCard(t, item),
              ),
        ],
      ),
    );
  }
}
