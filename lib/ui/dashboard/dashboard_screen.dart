import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/taximeter_engine.dart';
import '../../app/providers.dart';
import '../common/format.dart';
import '../common/widgets.dart';
import '../map/map_screen.dart';
import '../settings/settings_screen.dart';
import '../traffic/traffic_list_screen.dart';
import '../map/speed_limit_sign.dart';
import '../payment/bank_settings_screen.dart';
import '../trips/trip_list_screen.dart';
import '../payment/payment_dialog.dart';
import 'trip_controller.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Khoi phuc chuyen dang do sau khi app bi tat.
    // Nap san du lieu bien bao/POI de ban do va canh bao khong phai cho.
    ref.read(signIndexProvider);
    ref.read(poiProvider);
    ref.read(autoMaintenanceProvider);
    Future<void>.microtask(() async {
      final TripController c = ref.read(tripControllerProvider.notifier);
      await c.requestPermissionsOnLaunch();
      await c.restoreOnLaunch();
    });
  }

  Future<void> _confirmStop() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext c) => AlertDialog(
        title: const Text('Kết thúc chuyến?'),
        content: const Text('Cước sẽ được chốt và ghi vào sổ. Không thể sửa số tiền sau đó.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tiếp tục chạy')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kết thúc')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(tripControllerProvider.notifier).stopTrip();
    }
  }

  void _open(Widget w) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
  }

  @override
  Widget build(BuildContext context) {
    final TripUiState s = ref.watch(tripControllerProvider);
    final TripController ctl = ref.read(tripControllerProvider.notifier);
    final ThemeData t = Theme.of(context);

    ref.listen<TripUiState>(tripControllerProvider, (TripUiState? prev, TripUiState next) {
      if (next.finished != null && prev?.finished == null) {
        final FareResult f = next.finished!;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext c) => PaymentDialog(
            tripId: next.finishedTripId!,
            startedAtMs: next.finishedStartedAtMs!,
            amountVnd: f.fareTotal,
            distanceM: f.distanceM,
            waitingSec: f.waitingSec,
          ),
        ).then((_) => ctl.dismissFinished());
      }
    });

    final bool overspeed = s.speedLimitKmh > 0 && s.speedMmps >= 0 && s.speedMmps * 36 ~/ 1000 > s.speedLimitKmh * 10;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('TTX TaxiMeter'),
            Text(
              s.running ? 'Đang tính cước' : 'Sẵn sàng chạy',
              style: t.textTheme.labelSmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(padding: const EdgeInsets.only(right: 4), child: _GpsPill(status: s.gps)),
          IconButton(
            key: const Key('settings'),
            tooltip: 'Cài đặt',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _open(const SettingsScreen()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                children: <Widget>[
                  if (s.error != null) ...<Widget>[
                    AppCard(
                      borderColor: t.colorScheme.error.withOpacity(0.5),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.error_outline, color: t.colorScheme.error),
                          const SizedBox(width: 12),
                          Expanded(child: Text(s.error!, style: t.textTheme.bodyMedium)),
                          TextButton(onPressed: ctl.dismissError, child: const Text('Đóng')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (s.restored && s.running) ...<Widget>[
                    Builder(builder: (BuildContext c) {
                      final Color cc = Theme.of(c).colorScheme.tertiary;
                      return Row(
                        children: <Widget>[
                          StatusPill(
                            icon: Icons.restore,
                            label: 'Đã khôi phục chuyến đang chạy',
                            color: cc,
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 12),
                  ],
                  _FareHero(state: s),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        child: StatCard(
                          icon: Icons.straighten,
                          label: 'Quãng đường',
                          value: formatKm(s.distanceM),
                          valueKey: const Key('distance'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icon: Icons.schedule,
                          label: 'Thời gian',
                          value: formatDuration(s.elapsedSec),
                          valueKey: const Key('elapsed'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        child: StatCard(
                          icon: Icons.hourglass_bottom,
                          label: s.waitingNow ? 'Đang chờ' : 'Thời gian chờ',
                          value: formatDuration(s.waitingSec),
                          valueKey: const Key('waiting'),
                          highlight: s.waitingNow,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          icon: Icons.speed,
                          label: 'Tốc độ',
                          value: formatSpeedKmh(s.speedMmps),
                          valueKey: const Key('speed'),
                          danger: overspeed,
                        ),
                      ),
                    ],
                  ),
                  if (s.running && (s.speedLimitKmh > 0 || s.cameraAheadM >= 0)) ...<Widget>[
                    const SizedBox(height: 12),
                    AppCard(
                      child: Row(
                        children: <Widget>[
                          if (s.speedLimitKmh > 0) SpeedLimitSign(kmh: s.speedLimitKmh, size: 56),
                          if (s.speedLimitKmh > 0) const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                if (s.speedLimitKmh > 0)
                                  Text(
                                    overspeed ? 'Vượt giới hạn tốc độ' : 'Giới hạn tốc độ',
                                    style: t.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: overspeed ? t.colorScheme.error : null,
                                    ),
                                  ),
                                if (s.cameraAheadM >= 0)
                                  Row(
                                    key: const Key('camera_warning'),
                                    children: <Widget>[
                                      Icon(Icons.videocam_outlined, size: 16, color: t.colorScheme.tertiary),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Camera cách ${s.cameraAheadM} m',
                                        style: t.textTheme.bodySmall?.copyWith(
                                          color: t.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Thao tác nhanh'),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _QuickAction(
                          buttonKey: const Key('map'),
                          icon: Icons.map_outlined,
                          label: 'Bản đồ',
                          onTap: () => _open(const MapScreen()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAction(
                          buttonKey: const Key('traffic_list'),
                          icon: Icons.traffic_outlined,
                          label: 'Biển báo',
                          onTap: () => _open(const TrafficListScreen()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAction(
                          buttonKey: const Key('trip_list'),
                          icon: Icons.history,
                          label: 'Chuyến đi',
                          onTap: () => _open(const TripListScreen()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAction(
                          buttonKey: const Key('bank_settings'),
                          icon: Icons.account_balance_outlined,
                          label: 'Nhận tiền',
                          onTap: () => _open(const BankSettingsScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                height: 60,
                width: double.infinity,
                child: s.running
                    ? FilledButton.icon(
                        key: const Key('stop'),
                        style: FilledButton.styleFrom(
                          backgroundColor: t.colorScheme.error,
                          foregroundColor: t.colorScheme.onError,
                        ),
                        onPressed: _confirmStop,
                        icon: const Icon(Icons.stop_rounded, size: 26),
                        label: const Text('KẾT THÚC CHUYẾN', style: TextStyle(fontSize: 17)),
                      )
                    : FilledButton.icon(
                        key: const Key('start'),
                        onPressed: s.phase == TripPhase.saving ? null : ctl.startTrip,
                        icon: const Icon(Icons.play_arrow_rounded, size: 28),
                        label: const Text('BẮT ĐẦU CHUYẾN', style: TextStyle(fontSize: 17)),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The cuoc: khoi lon nhat, mau dam, so tien noi bat.
class _FareHero extends StatelessWidget {
  const _FareHero({required this.state});

  final TripUiState state;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    const Color soft = Color(0xFFB8F5DE);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF0A3B31), Color(0xFF11795C)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF0A3B31).withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'CƯỚC HIỆN TẠI',
                style: t.textTheme.labelSmall?.copyWith(
                  color: soft,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              StatusPill(
                label: state.running ? 'ĐANG CHẠY' : 'SẴN SÀNG',
                color: state.running ? const Color(0xFF7CFFC4) : soft,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatVnd(state.fareVnd),
              key: const Key('fare'),
              style: t.textTheme.displayLarge?.copyWith(
                color: Colors.white,
                fontSize: 56,
                fontWeight: FontWeight.w800,
                letterSpacing: -2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            state.running
                ? 'Đồng hồ đang chạy · ${formatDuration(state.elapsedSec)}'
                : 'Bấm BẮT ĐẦU CHUYẾN khi khách lên xe',
            style: t.textTheme.bodySmall?.copyWith(color: soft.withOpacity(0.9)),
          ),
        ],
      ),
    );
  }
}

/// Nut thao tac nhanh: bieu tuong trong o tron + nhan.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: InkWell(
        key: buttonKey,
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.colorScheme.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 21, color: t.colorScheme.primary),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GpsPill extends StatelessWidget {
  const _GpsPill({required this.status});

  final GpsStatus status;

  @override
  Widget build(BuildContext context) {
    late final String text;
    late final Color color;
    switch (status) {
      case GpsStatus.none:
        text = 'GPS chưa chạy';
        color = Theme.of(context).colorScheme.onSurfaceVariant;
      case GpsStatus.searching:
        text = 'GPS đang tìm';
        color = const Color(0xFFE0A800);
      case GpsStatus.good:
        text = 'GPS tốt';
        color = const Color(0xFF22C55E);
      case GpsStatus.weak:
        text = 'GPS yếu';
        color = const Color(0xFFF97316);
    }
    return Container(
      key: const Key('gps'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
          ),
        ],
      ),
    );
  }
}
