import 'package:studentsyncsa/data/datasources/local/hive_database.dart';
import 'package:studentsyncsa/services/notification_service.dart';

/// A notice that ACEsi explains to the student inside the ACEsi chat screen.
class AcesiNotice {
  final String id;
  final String title;
  final String body;
  const AcesiNotice({
    required this.id,
    required this.title,
    required this.body,
  });
}

/// Turns the notifications the app already has (email alerts from ACEsi's
/// watcher, plus the progress reminders) into ACEsi notices, and tracks which
/// ones the student has seen in chat.
class AcesiNoticeService {
  // Badge flags: keep the red dashboard badges visible until the student acts.
  static const _nbtFlag = 'acesiNoticeNbtRead';
  static const _consentFlag = 'acesiNoticeConsentRead';
  // Chat flags: a notice is shown inside ACEsi once, then not repeated.
  static const _shownPrefix = 'acesiNoticeShown_';

  static Future<List<AcesiNotice>> fetch() async {
    final notices = <AcesiNotice>[
      const AcesiNotice(
        id: 'nbt',
        title: 'NBT booking',
        body: 'I still notice that you booked your NBT at the Plaza in '
            'Braamfontein. Keep in mind that it is a very important part of '
            'your application. I will notify you 24 hours in advance — '
            'make sure you have your ID and proof of booking ready, and '
            'check the venue and time again the day before.',
      ),
      const AcesiNotice(
        id: 'nsfas-consent',
        title: 'NSFAS consent form',
        body: 'I still notice that you have not uploaded the consent form '
            'for NSFAS. This is a very important part of the application. '
            'Open My Profile, go to the Upload Documents page, attach the '
            'signed consent form and tap Save so your application is complete.',
      ),
    ];

    try {
      final rows = await NotificationService.fetchRemote();
      for (final n in rows) {
        final sender = n.sender?.trim() ?? '';
        notices.add(AcesiNotice(
          id: 'email-${n.id}',
          title: n.title,
          body: sender.isEmpty
              ? '${n.title}. ${n.body} Open the Email card on your dashboard '
                  'to read the full message and follow the instructions there.'
              : 'You have a new email from $sender: ${n.title}. ${n.body} '
                  'Open the Email card on your dashboard to read the full '
                  'message and follow the instructions there.',
        ));
      }
    } catch (_) {}

    return notices;
  }

  static bool isRead(AcesiNotice notice) {
    if (notice.id.startsWith('email-')) {
      return NotificationService.isRemoteRead(
          notice.id.substring('email-'.length));
    }
    final flag = notice.id == 'nbt' ? _nbtFlag : _consentFlag;
    return HiveDatabase.settings.get(flag) == 'true';
  }

  static Future<void> markRead(AcesiNotice notice) async {
    if (notice.id.startsWith('email-')) {
      NotificationService.markRemoteRead(
          notice.id.substring('email-'.length));
      return;
    }
    final flag = notice.id == 'nbt' ? _nbtFlag : _consentFlag;
    await HiveDatabase.settings.put(flag, 'true');
  }

  static Future<int> unreadCount() async {
    final notices = await fetch();
    return notices.where((n) => !isRead(n)).length;
  }

  /// Whether a notice has already been shown inside ACEsi chat. Separate from
  /// the badge-read flag so the red dashboard badge stays at its place while
  /// the chat message is not repeated on the next visit.
  static bool isShownInChat(AcesiNotice notice) {
    return HiveDatabase.settings.get('$_shownPrefix${notice.id}') == 'true';
  }

  static Future<void> markShownInChat(AcesiNotice notice) async {
    await HiveDatabase.settings.put('$_shownPrefix${notice.id}', 'true');
  }

  /// Notices that still need to be shown inside ACEsi chat.
  static Future<List<AcesiNotice>> fetchForChat() async {
    final notices = await fetch();
    return notices.where((n) => !isShownInChat(n)).toList();
  }
}
