import 'package:flutter/material.dart';

import '../common/widgets.dart';

const String appVersion = '0.1.0+1';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const List<String> _points = <String>[
    'Mọi dữ liệu (chuyến, biểu giá, tài khoản nhận tiền, báo cáo) chỉ lưu trên máy này; ứng dụng không gửi dữ liệu lên máy chủ nào.',
    'Bản đồ và mã QR tạo ngay trên máy, không cần mạng.',
    'Tiền cước tính bằng số nguyên; sổ cái chuyến bất biến, đổi tiền chỉ qua điều chỉnh có lý do.',
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Giới thiệu')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          AppCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: t.colorScheme.primary.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.local_taxi, color: t.colorScheme.primary, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('TTX TaxiMeter Pro', style: t.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      StatusPill(label: 'PHIÊN BẢN $appVersion', color: t.colorScheme.primary),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const SectionHeader(title: 'Quyền riêng tư & cách tính'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < _points.length; i++) ...<Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: t.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _points[i],
                          style: t.textTheme.bodyMedium?.copyWith(height: 1.45),
                        ),
                      ),
                    ],
                  ),
                  if (i < _points.length - 1)
                    Divider(
                      height: 18,
                      color: t.colorScheme.outlineVariant.withOpacity(0.4),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
