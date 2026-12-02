import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studentsyncsa/core/router/app_router.dart';
import 'package:studentsyncsa/core/theme/app_theme.dart';
import 'package:studentsyncsa/data/datasources/local/hive_database.dart';
import 'package:studentsyncsa/services/acesi_notice_service.dart';
import 'package:studentsyncsa/services/ai_service.dart';
import 'package:studentsyncsa/services/notification_service.dart';
import 'package:studentsyncsa/services/profile_recovery_service.dart';
import 'package:studentsyncsa/services/sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Render the app first. Nothing below may block or prevent the first frame;
  // a hanging/throwing `await` must never leave a permanent white screen.
  try {
    await HiveDatabase.init().timeout(const Duration(seconds: 5));
  } catch (e) {
    // ignore: avoid_print
    print('HiveDatabase.init failed/timed out: $e');
  }

  runApp(
    const ProviderScope(
      child: StudentSyncSaApp(),
    ),
  );

  // Post-startup init: fire-and-forget, never blocking first frame, never
  // swallowing errors silently.
  Future<void>(() async {
    try {
      await AcesiNoticeService.resetTestStateOnStart();
    } catch (e) {
      // ignore: avoid_print
      print('AcesiNoticeService.resetTestStateOnStart error: $e');
    }
    try {
      await ProfileRecoveryService.run();
    } catch (e) {
      // ignore: avoid_print
      print('ProfileRecoveryService.run error: $e');
    }
    try {
      await NotificationService.init();
    } catch (e) {
      // ignore: avoid_print
      print('NotificationService.init error: $e');
    }
    try {
      SyncService.init();
    } catch (e) {
      // ignore: avoid_print
      print('SyncService.init error: $e');
    }
    try {
      AiService.warmUp();
    } catch (e) {
      // ignore: avoid_print
      print('AiService.warmUp error: $e');
    }
  });
}

class StudentSyncSaApp extends ConsumerWidget {
  const StudentSyncSaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'LibSyncStudent',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      scrollBehavior: const NoScrollbarBehavior(),
      routerConfig: appRouter,
    );
  }
}
