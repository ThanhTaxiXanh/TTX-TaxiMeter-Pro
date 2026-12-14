import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'data/db/open_database.dart';
import 'ui/common/theme.dart';
import 'ui/dashboard/dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ProviderScope(
    overrides: <Override>[
      databaseProvider.overrideWith((Ref ref) {
        final db = openAppDatabase();
        ref.onDispose(db.close);
        return db;
      }),
    ],
    child: const TtxApp(),
  ));
}

class TtxApp extends ConsumerWidget {
  const TtxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'TTX TaxiMeter Pro',
      debugShowCheckedModeBanner: false,
      themeMode: ref.watch(themeModeProvider),
      theme: TtxTheme.light(),
      darkTheme: TtxTheme.dark(),
      home: const DashboardScreen(),
    );
  }
}
