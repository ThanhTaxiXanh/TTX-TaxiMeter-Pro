import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/widgets.dart';
import '../payment/bank_settings_screen.dart';
import '../traffic/traffic_list_screen.dart';
import 'about_screen.dart';
import 'appearance_screen.dart';
import 'backup_screen.dart';
import 'cleanup_screen.dart';
import 'danger_zone_screen.dart';
import 'map_settings_screen.dart';
import 'tariff_settings_screen.dart';

class _Item {
  const _Item(this.key, this.icon, this.title, this.sub, this.page);

  final String key;
  final IconData icon;
  final String title;
  final String sub;
  final Widget page;
}

class _Group {
  const _Group(this.title, this.items);

  final String title;
  final List<_Item> items;
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<_Group> _groups = <_Group>[
    _Group('Cước & thanh toán', <_Item>[
      _Item('tariff', Icons.payments_outlined, 'Biểu giá', 'Xem và nhập biểu giá', TariffSettingsScreen()),
      _Item('bank', Icons.account_balance_outlined, 'Tài khoản nhận tiền', 'Ngân hàng, số tài khoản, QR', BankSettingsScreen()),
    ]),
    _Group('Bản đồ & giao thông', <_Item>[
      _Item('map', Icons.map_outlined, 'Bản đồ', 'File bản đồ, kiểu, giao diện, cảnh báo biển', MapSettingsScreen()),
      _Item('traffic', Icons.traffic_outlined, 'Biển báo & camera', 'Điểm nhập tay, duyệt báo cáo', TrafficListScreen()),
    ]),
    _Group('Hiển thị', <_Item>[
      _Item('appearance', Icons.palette_outlined, 'Giao diện', 'Tối / Sáng / Theo hệ thống', AppearanceScreen()),
    ]),
    _Group('Dữ liệu', <_Item>[
      _Item('backup', Icons.backup_outlined, 'Sao lưu & khôi phục', 'Tệp ZIP có checksum', BackupScreen()),
      _Item('cleanup', Icons.cleaning_services_outlined, 'Dọn dẹp dữ liệu', 'Thùng rác 30 ngày, GPS thô, xuất CSV', CleanupScreen()),
      _Item('danger', Icons.warning_amber_outlined, 'Vùng nguy hiểm', 'Xóa dữ liệu — phải gõ XOA', DangerZoneScreen()),
    ]),
    _Group('Khác', <_Item>[
      _Item('about', Icons.info_outline, 'Giới thiệu', 'Phiên bản, quyền riêng tư', AboutScreen()),
    ]),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          for (final _Group g in _groups) ...<Widget>[
            SectionHeader(title: g.title),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < g.items.length; i++) ...<Widget>[
                    SettingsTile(
                      key: Key('set_${g.items[i].key}'),
                      icon: g.items[i].icon,
                      title: g.items[i].title,
                      subtitle: g.items[i].sub,
                      danger: g.items[i].key == 'danger',
                      onTap: () => open(g.items[i].page),
                    ),
                    if (i < g.items.length - 1) const Divider(indent: 68, endIndent: 12),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}
