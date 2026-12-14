import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../common/widgets.dart';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode m = ref.watch(themeModeProvider);
    final ThemeData t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Giao diện')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          SectionHeader(title: 'Chế độ hiển thị'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    key: const Key('theme_mode'),
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment<ThemeMode>(value: ThemeMode.dark, label: Text('Tối'), icon: Icon(Icons.dark_mode)),
                      ButtonSegment<ThemeMode>(value: ThemeMode.light, label: Text('Sáng'), icon: Icon(Icons.light_mode)),
                      ButtonSegment<ThemeMode>(value: ThemeMode.system, label: Text('Hệ thống'), icon: Icon(Icons.phone_android)),
                    ],
                    selected: <ThemeMode>{m},
                    onSelectionChanged: (Set<ThemeMode> v) => ref.read(themeModeProvider.notifier).set(v.first),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Hệ thống theo cài đặt sáng/tối của điện thoại.',
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SectionHeader(title: 'Bản đồ'),
          const NoticeCard(
            icon: Icons.map_outlined,
            message: 'Giao diện bản đồ (Sáng / Tối / Tự động) chỉnh ở mục Bản đồ trong Cài đặt.',
          ),
        ],
      ),
    );
  }
}
