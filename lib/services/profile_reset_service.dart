import 'package:studentsyncsa/data/datasources/local/hive_database.dart';

/// One-time test helper: clears the saved profile so the app behaves as a
/// brand-new student. Guarded by a Hive flag so it can only ever run once.
class ProfileResetService {
  static const _flag = 'profileResetForNewStudentTest';

  static Future<void> run() async {
    try {
      if (HiveDatabase.settings.get(_flag) == 'true') return;
      await HiveDatabase.settings.put(_flag, 'true');
      await HiveDatabase.profile.delete('profile');
    } catch (_) {}
  }
}
