import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../app/providers.dart';
import '../../data/trip/trip_models.dart';
import '../../domain/time/local_time.dart';
import '../common/format.dart';
import '../common/widgets.dart';
import '../ledger/reconciliation_screen.dart';
import '../ledger/revenue_screen.dart';
import '../ledger/tombstone_screen.dart';
import '../ledger/trash_screen.dart';
import 'trip_detail_screen.dart';

String paymentLabel(String? method, String? state) {
  if (method == null) return 'Chưa chọn thanh toán';
  final String m = method == 'CASH' ? 'Tiền mặt' : 'Chuyển khoản';
  switch (state) {
    case 'PAID':
      return '$m · đã thu';
    case 'VOID':
      return '$m · hủy';
    default:
      return '$m · chưa thu';
  }
}

class TripListScreen extends ConsumerStatefulWidget {
  const TripListScreen({super.key});

  @override
  ConsumerState<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends ConsumerState<TripListScreen> {
  List<TripListItem>? _trips;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final List<TripListItem> t = await ref.read(tripRepositoryProvider).listTrips();
    if (mounted) setState(() => _trips = t);
  }

  Future<void> _trash(TripListItem t) async {
    await ref.read(tripRepositoryProvider).moveToTrash(t.tripId, null, ref.read(clockProvider)());
    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã chuyển vào thùng rác (giữ 30 ngày)')),
    );
  }

  Future<void> _open(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final List<TripListItem>? trips = _trips;
    final ThemeData t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chuyến đi'),
        actions: <Widget>[
          PopupMenuButton<int>(
            key: const Key('menu'),
            onSelected: (int i) {
              switch (i) {
                case 0:
                  _open(const RevenueScreen());
                case 1:
                  _open(const TrashScreen());
                case 2:
                  _open(const TombstoneScreen());
                case 3:
                  _open(const ReconciliationScreen());
              }
            },
            itemBuilder: (_) => const <PopupMenuEntry<int>>[
              PopupMenuItem<int>(value: 0, child: Text('Doanh thu')),
              PopupMenuItem<int>(value: 1, child: Text('Thùng rác')),
              PopupMenuItem<int>(value: 2, child: Text('Chuyến đã xóa vĩnh viễn')),
              PopupMenuItem<int>(value: 3, child: Text('Đối soát')),
            ],
          ),
        ],
      ),
      body: trips == null
          ? const Center(child: CircularProgressIndicator())
          : trips.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Chưa có chuyến nào',
                  message: 'Chuyến đã chạy xong sẽ hiện ở đây.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 16, 24),
                  itemCount: trips.length,
                  itemBuilder: (BuildContext c, int i) {
                    final TripListItem trip = trips[i];
                    final bool paid = trip.paymentState == 'PAID';
                    // Chua 20px mep trai de khong tranh cu chi quay lai cua Android.
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Slidable(
                        key: ValueKey<String>(trip.tripId),
                        endActionPane: ActionPane(
                          motion: const DrawerMotion(),
                          extentRatio: 0.3,
                          children: <Widget>[
                            SlidableAction(
                              onPressed: (_) => _trash(trip),
                              backgroundColor: t.colorScheme.error,
                              foregroundColor: t.colorScheme.onError,
                              borderRadius: BorderRadius.circular(18),
                              icon: Icons.delete_outline,
                              label: 'Thùng rác',
                            ),
                          ],
                        ),
                        child: AppCard(
                          padding: EdgeInsets.zero,
                          child: InkWell(
                            key: Key('trip_${trip.tripId}'),
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _open(TripDetailScreen(tripId: trip.tripId)),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Row(
                                          children: <Widget>[
                                            Text(
                                              formatVnd(trip.effectiveTotalVnd),
                                              style: t.textTheme.titleLarge?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (trip.isTest) ...<Widget>[
                                              const SizedBox(width: 8),
                                              StatusPill(
                                                label: 'CHẠY THỬ',
                                                color: t.colorScheme.tertiary,
                                                compact: true,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${formatLocalDateTime(trip.startedAt)} · ${formatKm(trip.distanceM)}',
                                          style: t.textTheme.bodySmall?.copyWith(
                                            color: t.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: <Widget>[
                                            Icon(
                                              paid ? Icons.check_circle : Icons.schedule,
                                              size: 13,
                                              color: paid
                                                  ? t.colorScheme.primary
                                                  : t.colorScheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              paymentLabel(trip.paymentMethod, trip.paymentState),
                                              style: t.textTheme.labelSmall?.copyWith(
                                                color: paid
                                                    ? t.colorScheme.primary
                                                    : t.colorScheme.onSurfaceVariant,
                                                letterSpacing: 0,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.chevron_right, color: t.colorScheme.onSurfaceVariant),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
