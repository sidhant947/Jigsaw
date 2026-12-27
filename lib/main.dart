import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/services/hive_service.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/views/home_view.dart';
import 'ui/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final hiveService = HiveService();
  await hiveService.init();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  runApp(
    ProviderScope(
      overrides: [
        hiveServiceProvider.overrideWithValue(hiveService),
      ],
      child: const JigsawApp(),
    ),
  );
}

class JigsawApp extends ConsumerWidget {
  const JigsawApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final skin = ref.watch(appSkinProvider);

    return MaterialApp(
      title: 'Jigsaw',
      theme: AppTheme.getTheme(skin),
      home: const HomeView(),
      debugShowCheckedModeBanner: false,
    );
  }
}
