import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';

import 'core/services/firebase_service.dart';
import 'core/theme/theme_provider.dart';
import 'routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Turkish date localization
  await initializeDateFormatting('tr_TR', null);
  
  // Initialize Firebase Core safely
  await FirebaseService.initialize();

  runApp(
    const ProviderScope(
      child: FlowCoreApp(),
    ),
  );
}

class FlowCoreApp extends ConsumerWidget {
  const FlowCoreApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeViewModelProvider);

    return MaterialApp.router(
      title: 'FlowCore',
      debugShowCheckedModeBanner: false,
      
      // Theme settings
      themeMode: themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      
      // Routing engine config
      routerConfig: router,
      
      // Localization defaults
      locale: const Locale('tr', 'TR'),
    );
  }
}
