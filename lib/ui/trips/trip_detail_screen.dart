import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/trip/trip_models.dart';
import '../../domain/time/local_time.dart';
import '../common/format.dart';
import '../common/widgets.dart';
import 'trip_list_screen.dart' show paymentLabel;

class TripDetailScreen extends ConsumerStatefulWidget {
  const TripDetailScreen({super.key, required this.tripId});
  final String tripId;

  @override
  ConsumerState<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends ConsumerState<TripDetailScreen> {
  TripDetail? _d;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final TripDetail? d = await ref.read(tripRepositoryProvider).getTrip(widget.tripId);
    if (mounted) setState(() => _d = d);
  }

  Future<void> _edit() async {
    final TripDetail d = _d!;
    final TextEditingController note = TextEditingController(text: d.item.note ?? '');
    bool test = d.item.isTest;
    final bool? ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext c) => StatefulBuilder(
        builder: (BuildContext c, StateSetter set) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(c).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text('Sửa thông tin chuyến'),
              TextField(
                key: const Key('note'),
                controller: note,
                decoration: const InputDecoration(labelText: 'Ghi chú'),
              ),
              SwitchListTile(
                key: const Key('test'),
                title: const Text('Chuyến chạy thử (không tính doanh thu)'),
                value: test,
                onChanged: (bool v) => set(() => test = v),
              ),
              const Text('Số tiền cước không sửa được. Muốn đổi tiền hãy dùng "Điều chỉnh tiền".'),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('edit_save'),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Lưu'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await ref.read(tripRepositoryProvider).editMeta(
            tripId: d.item.tripId,
            note: note.text,
            isTest: test,
            nowMs: ref.read(clockProvider)(),
          );
      await _reload();
    }
  }

  Future<void> _adjust() async {
    final TextEditingController amount = TextEditingController();
    final TextEditingController reason = TextEditingController();
    String? err;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext c) => StatefulBuilder(
        builder: (BuildContext c, StateSetter set) => AlertDialog(
          title: const Text('Điều chỉnh tiền'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                key: const Key('adj_amount'),
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(signed: true),
                decoration: const InputDecoration(labelText: 'Số tiền (+ tăng, - giảm), VND'),
              ),
              TextField(
                key: const Key('adj_reason'),
                controller: reason,
                decoration: const InputDecoration(labelText: 'Lý do (bắt buộc)'),
              ),
              if (err != null) Text(err!, style: const TextStyle(color: Colors.redAccent)),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hủy')),
            FilledButton(
              key: const Key('adj_ok'),
              onPressed: () {
                final int? v = int.tryParse(amount.text.trim());
                if (v == null || v == 0 || reason.text.trim().isEmpty) {
                  set(() => err = 'Nhập số tiền khác 0 và lý do.');
                  return;
                }
                Navigator.pop(c, true);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref.read(tripRepositoryProvider).addAdjustment(
            tripId: widget.tripId,
            amountVnd: int.parse(amount.text.trim()),
            reason: reason.text,
            nowMs: ref.read(clockProvider)(),
          );
      await _reload();
    }
  }

  Future<void> _trash() async {
    await ref.read(tripRepositoryProvider).moveToTrash(widget.tripId, null, ref.read(clockProvider)());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final TripDetail? d = _d;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết chuyến')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final TripListItem t = d.item;
    final ThemeData th = Theme.of(context);
    const Color soft = Color(0xFFB8F5DE);
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết chuyến')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFF0A3B31), Color(0xFF11795C)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'TỔNG CƯỚC',
                  style: th.textTheme.labelSmall?.copyWith(
                    color: soft,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatVnd(t.effectiveTotalVnd),
                    key: const Key('total'),
                    style: th.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                if (t.adjustmentVnd != 0) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Cước gốc ${formatVnd(t.fareTotalVnd)} · điều chỉnh ${formatVnd(t.adjustmentVnd)}',
                    style: th.textTheme.bodySmall?.copyWith(color: soft),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    StatusPill(
                      label: paymentLabel(t.paymentMethod, t.paymentState),
                      color: t.paymentState == 'PAID' ? const Color(0xFF7CFFC4) : soft,
                      compact: true,
                    ),
                    if (t.isTest)
                      StatusPill(label: 'CHẠY THỬ', color: const Color(0xFFFFD479), compact: true),
                    if (d.isReconstructed)
                      StatusPill(label: 'ĐÃ KHÔI PHỤC', color: const Color(0xFF9AD6FF), compact: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Chuyến đi'),
          InfoCard(
            rows: <Widget>[
              InfoRow(label: 'Bắt đầu', value: formatLocalDateTime(t.startedAt)),
              InfoRow(label: 'Kết thúc', value: formatLocalDateTime(t.endedAt)),
              InfoRow(label: 'Thời gian', value: formatDuration(t.durationSec)),
              InfoRow(label: 'Quãng đường', value: formatKm(t.distanceM)),
              InfoRow(label: 'Chờ', value: formatDuration(t.waitingSec)),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Chi tiết cước'),
          InfoCard(
            rows: <Widget>[
              InfoRow(label: 'Mở cửa', value: formatVnd(d.fareOpening)),
              InfoRow(label: 'Quãng đường', value: formatVnd(d.fareDistance)),
              InfoRow(label: 'Chờ', value: formatVnd(d.fareWaiting)),
              InfoRow(label: 'Phụ phí', value: formatVnd(d.fareSurcharge)),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Sổ & dấu vết'),
          InfoCard(
            rows: <Widget>[
              InfoRow(label: 'Biểu giá', value: '${d.configId} v${d.configVersion}'),
              InfoRow(
                label: 'Mã băm cước',
                value: d.fareHash.length > 12 ? d.fareHash.substring(0, 12) : d.fareHash,
                monospace: true,
              ),
              if (t.note != null) InfoRow(label: 'Ghi chú', value: t.note!),
            ],
          ),
          if (d.adjustments.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            const SectionHeader(title: 'Điều chỉnh tiền'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < d.adjustments.length; i++) ...<Widget>[
                    if (i > 0) const Divider(indent: 12, endIndent: 12),
                    ListTile(
                      dense: true,
                      title: Text(
                        formatVnd(d.adjustments[i].amountVnd),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${d.adjustments[i].reason} · ${formatLocalDateTime(d.adjustments[i].createdAt)}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
      // Thanh hanh dong luon hien o day man hinh.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: th.colorScheme.surface,
            border: Border(top: BorderSide(color: th.colorScheme.outlineVariant.withOpacity(0.4))),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('btn_edit'),
                  onPressed: _edit,
                  icon: const Icon(Icons.edit_note, size: 18),
                  label: const Text('Sửa ghi chú'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('btn_adjust'),
                  onPressed: _adjust,
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Điều chỉnh'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 52,
                height: 48,
                child: Tooltip(
                  message: 'Chuyển vào thùng rác',
                  child: OutlinedButton(
                    key: const Key('btn_trash'),
                    onPressed: _trash,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: th.colorScheme.error,
                    ),
                    child: const Icon(Icons.delete_outline, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
