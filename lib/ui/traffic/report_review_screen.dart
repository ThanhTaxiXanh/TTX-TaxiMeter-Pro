import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/traffic/traffic_report_repository.dart';
import '../../domain/time/local_time.dart';
import '../../domain/traffic/traffic_geojson.dart';
import '../../domain/traffic/traffic_models.dart';
import '../../domain/traffic/traffic_overrides.dart';
import '../common/widgets.dart';

/// Duyet bao cao bien/camera tu ban do: dong y -> thanh diem sua tay; tu choi -> bo qua.
class ReportReviewScreen extends ConsumerStatefulWidget {
  const ReportReviewScreen({super.key});

  @override
  ConsumerState<ReportReviewScreen> createState() => _ReportReviewScreenState();
}

class _ReportReviewScreenState extends ConsumerState<ReportReviewScreen> {
  List<TrafficReportItem>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final List<TrafficReportItem> l = await ref.read(trafficReportRepositoryProvider).list();
    if (mounted) setState(() => _items = l);
  }

  String _title(TrafficReportItem r) {
    SignKind? k;
    for (final SignKind v in SignKind.values) {
      if (v.name == r.kind && v != SignKind.other) k = v;
    }
    final Object? pn = r.proposed['name'];
    final String name = k == null ? '${r.kind}${pn is String && pn.isNotEmpty ? ' $pn' : ''}' : signLabel(k);
    final bool remove = r.proposed['action'] == 'REMOVE';
    final Object? sp = r.proposed['speedKmh'];
    return '${remove ? 'Không còn' : 'Thiếu'}: $name${sp != null ? ' $sp km/h' : ''}';
  }

  String _statusLabel(String s) => s == 'PENDING' ? 'Chờ duyệt' : (s == 'APPROVED' ? 'Đã duyệt' : 'Đã từ chối');

  Future<void> _approve(TrafficReportItem r) async {
    try {
      await ref.read(trafficRepositoryProvider).approveReport(r, nowMs: ref.read(clockProvider)());
      ref.invalidate(signIndexProvider);
      setState(() => _error = null);
    } catch (e) {
      setState(() => _error = e.toString());
    }
    await _reload();
  }

  Future<void> _reject(TrafficReportItem r) async {
    await ref.read(trafficRepositoryProvider).rejectReport(r.id, nowMs: ref.read(clockProvider)());
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final List<TrafficReportItem>? items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Duyệt báo cáo')),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? const EmptyState(
                  icon: Icons.rule,
                  title: 'Chưa có báo cáo nào',
                  message: 'Báo cáo gửi từ màn hình bản đồ sẽ hiện ở đây để duyệt.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: <Widget>[
                    if (_error != null)
                      NoticeCard(
                        message: _error!,
                        tone: NoticeTone.error,
                        filled: true,
                        margin: const EdgeInsets.only(bottom: 12),
                      ),
                    const SectionHeader(title: 'Báo cáo gửi lên'),
                    for (final TrafficReportItem r in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      _title(r),
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusPill(
                                    label: _statusLabel(r.status).toUpperCase(),
                                    compact: true,
                                    color: r.status == 'PENDING'
                                        ? const Color(0xFFF0A63C)
                                        : (r.status == 'APPROVED'
                                            ? Theme.of(context).colorScheme.primary
                                            : Theme.of(context).colorScheme.error),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${r.latE7 == null ? '' : '${formatDegreesE7(r.latE7!)}, ${formatDegreesE7(r.lngE7 ?? 0)} · '}'
                                '${formatLocalDateTime(r.reportedAt)}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              if (r.proposed['note'] != null)
                                Text(
                                  'Ghi chú: ${r.proposed['note']}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              if (r.status == 'PENDING')
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: <Widget>[
                                    TextButton(
                                      key: Key('reject_${r.id}'),
                                      onPressed: () => _reject(r),
                                      child: const Text('Từ chối'),
                                    ),
                                    const SizedBox(width: 6),
                                    FilledButton(
                                      key: Key('approve_${r.id}'),
                                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                                      onPressed: () => _approve(r),
                                      child: const Text('Đồng ý'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}
