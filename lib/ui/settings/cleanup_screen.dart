import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/backup/purge_service.dart';
import '../../platform/files.dart';
import '../common/widgets.dart';

class CleanupScreen extends ConsumerStatefulWidget {
  const CleanupScreen({super.key});

  @override
  ConsumerState<CleanupScreen> createState() => _CleanupScreenState();
}

class _CleanupScreenState extends ConsumerState<CleanupScreen> {
  int _expired = 0;
  int _keepDays = 90;
  String? _msg;
  bool _err = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final int n = await ref.read(purgeServiceProvider).expiredTrashCount(ref.read(clockProvider)());
    if (mounted) setState(() => _expired = n);
  }

  Future<void> _exportAll() async {
    setState(() => _busy = true);
    try {
      final int now = ref.read(clockProvider)();
      final Directory dir = await appSubDir('exports');
      final File f = File('${dir.path}/chuyen-di-${fileStamp(now)}.csv');
      await f.writeAsString(await ref.read(purgeServiceProvider).exportAllTripsCsv(), flush: true);
      setState(() {
        _msg = 'Đã xuất ${f.path.split('/').last}.';
        _err = false;
      });
      await shareFile(f.path);
    } catch (e) {
      setState(() {
        _msg = 'Không xuất được: $e';
        _err = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _purgeTrash() async {
    setState(() => _busy = true);
    try {
      final int now = ref.read(clockProvider)();
      final Directory dir = await appSubDir('exports');
      String? saved;
      final int n = await ref.read(purgeServiceProvider).purgeExpiredTrash(
            nowMs: now,
            saveCsv: (String csv, int count) async {
              final File f = File('${dir.path}/thung-rac-${fileStamp(now)}.csv');
              await f.writeAsString(csv, flush: true);
              saved = f.path.split('/').last;
            },
          );
      setState(() {
        _msg = n == 0 ? 'Không có chuyến nào quá $trashRetentionDays ngày.' : 'Đã xóa $n chuyến (CSV: $saved). Mỗi chuyến đã được ghi vào "chuyến đã xóa".';
        _err = false;
      });
      await _load();
    } catch (e) {
      setState(() {
        _msg = 'Không dọn được, chưa xóa gì: $e';
        _err = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _purgeGps() async {
    setState(() => _busy = true);
    try {
      final int n = await ref
          .read(purgeServiceProvider)
          .purgeRawGps(nowMs: ref.read(clockProvider)(), keepDays: _keepDays);
      setState(() {
        _msg = 'Đã xóa $n điểm GPS thô cũ hơn $_keepDays ngày (giữ mã băm để kiểm chứng).';
        _err = false;
      });
    } catch (e) {
      setState(() {
        _msg = 'Không xóa được: $e';
        _err = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dọn dẹp dữ liệu')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          const SectionHeader(title: 'Thùng rác'),
          Row(
            children: <Widget>[
              Expanded(
                child: StatCard(
                  icon: Icons.delete_outline,
                  label: 'ĐÃ QUÁ HẠN',
                  value: '$_expired',
                  highlight: _expired > 0,
                  danger: _expired > 0,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  icon: Icons.schedule,
                  label: 'GIỮ TRONG',
                  value: '$trashRetentionDays ngày',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ActionCard(
            message: 'Thùng rác giữ chuyến $trashRetentionDays ngày. App tự dọn khi mở; trước khi xóa luôn xuất CSV.',
            actions: <Widget>[
              FilledButton.icon(
                key: const Key('purge_trash'),
                onPressed: _busy || _expired == 0 ? null : _purgeTrash,
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text('Dọn thùng rác quá hạn'),
              ),
            ],
          ),
          const SectionHeader(title: 'Điểm GPS thô'),
          ActionCard(
            message: 'Điểm GPS thô chỉ dùng để kiểm chứng cước; xóa bớt để nhẹ máy. '
                'Mã băm vẫn giữ để đối soát.',
            actions: <Widget>[
              SegmentedButton<int>(
                key: const Key('gps_days'),
                segments: const <ButtonSegment<int>>[
                  ButtonSegment<int>(value: 30, label: Text('30 ngày')),
                  ButtonSegment<int>(value: 90, label: Text('90 ngày')),
                  ButtonSegment<int>(value: 180, label: Text('180 ngày')),
                ],
                selected: <int>{_keepDays},
                onSelectionChanged: (Set<int> v) => setState(() => _keepDays = v.first),
              ),
              OutlinedButton(
                key: const Key('purge_gps'),
                onPressed: _busy ? null : _purgeGps,
                child: Text('Xóa GPS thô cũ hơn $_keepDays ngày'),
              ),
            ],
          ),
          const SectionHeader(title: 'Xuất dữ liệu'),
          ActionCard(
            message: 'Xuất toàn bộ chuyến ra tệp CSV để mở bằng Excel.',
            actions: <Widget>[
              OutlinedButton.icon(
                key: const Key('export_csv'),
                onPressed: _busy ? null : _exportAll,
                icon: const Icon(Icons.table_view),
                label: const Text('Xuất toàn bộ chuyến ra CSV'),
              ),
            ],
          ),
          if (_msg != null)
            NoticeCard(
              message: _msg!,
              tone: _err ? NoticeTone.error : NoticeTone.success,
              filled: true,
              margin: const EdgeInsets.only(top: 14),
            ),
        ],
      ),
    );
  }
}
