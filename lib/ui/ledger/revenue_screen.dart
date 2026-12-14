import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/trip/trip_models.dart';
import '../../domain/time/local_time.dart';
import '../common/format.dart';
import '../common/widgets.dart';

enum RevenuePeriod { today, week, month }

class RevenueScreen extends ConsumerStatefulWidget {
  const RevenueScreen({super.key});

  @override
  ConsumerState<RevenueScreen> createState() => _RevenueScreenState();
}

class _RevenueScreenState extends ConsumerState<RevenueScreen> {
  RevenuePeriod _p = RevenuePeriod.today;
  RevenueSummary? _s;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final int now = ref.read(clockProvider)();
    final int dayStart = localDayStartMs(now);
    const int day = 86400000;
    late final int from;
    switch (_p) {
      case RevenuePeriod.today:
        from = dayStart;
      case RevenuePeriod.week:
        from = dayStart - 6 * day;
      case RevenuePeriod.month:
        from = localMonthStartMs(now);
    }
    final List<TripListItem> trips =
        await ref.read(tripRepositoryProvider).tripsInRange(from, dayStart + day);
    if (mounted) setState(() => _s = RevenueSummary.from(trips));
  }

  @override
  Widget build(BuildContext context) {
    final RevenueSummary? s = _s;
    final ThemeData t = Theme.of(context);
    const Color soft = Color(0xFFB8F5DE);
    return Scaffold(
      appBar: AppBar(title: const Text('Doanh thu')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          SegmentedButton<RevenuePeriod>(
            segments: const <ButtonSegment<RevenuePeriod>>[
              ButtonSegment<RevenuePeriod>(value: RevenuePeriod.today, label: Text('Hôm nay')),
              ButtonSegment<RevenuePeriod>(value: RevenuePeriod.week, label: Text('7 ngày')),
              ButtonSegment<RevenuePeriod>(value: RevenuePeriod.month, label: Text('Tháng này')),
            ],
            selected: <RevenuePeriod>{_p},
            onSelectionChanged: (Set<RevenuePeriod> v) {
              setState(() => _p = v.first);
              _reload();
            },
          ),
          const SizedBox(height: 16),
          if (s == null)
            const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...<Widget>[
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
                    'TỔNG DOANH THU',
                    style: t.textTheme.labelSmall?.copyWith(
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
                      formatVnd(s.totalVnd),
                      key: const Key('rev_total'),
                      style: t.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: StatCard(
                    icon: Icons.receipt_long_outlined,
                    label: 'Số chuyến',
                    value: '${s.tripCount}'.toString(),
                    valueKey: const Key('rev_count'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    icon: Icons.straighten,
                    label: 'Quãng đường',
                    value: formatKm(s.distanceM),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Tiền đã thu'),
            InfoCard(
              rows: <Widget>[
                InfoRow(
                  label: 'Tiền mặt đã thu',
                  value: formatVnd(s.cashVnd),
                  valueKey: const Key('rev_cash'),
                ),
                InfoRow(
                  label: 'Chuyển khoản đã nhận',
                  value: formatVnd(s.qrPaidVnd),
                  valueKey: const Key('rev_qr'),
                ),
                InfoRow(
                  label: 'Chưa thu',
                  value: formatVnd(s.unpaidVnd),
                  valueKey: const Key('rev_unpaid'),
                  valueColor: s.unpaidVnd > 0 ? t.colorScheme.error : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const NoticeCard(
              message: 'Không tính chuyến chạy thử và chuyến trong thùng rác.',
            ),
          ],
        ],
      ),
    );
  }
}
