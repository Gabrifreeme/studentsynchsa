import 'package:flutter/foundation.dart';
import 'package:studentsyncsa/data/datasources/local/hive_database.dart';
import 'package:studentsyncsa/services/notification_service.dart';

/// Which dashboard card a notice belongs to once it has been read in ACEsi.
enum AcesiBadgeTarget { acesi, email, progress, community }

/// A notice that ACEsi explains to the student inside the ACEsi chat screen.
class AcesiNotice {
  final String id;
  final String title;
  final String body;
  final AcesiBadgeTarget badgeTarget;
  const AcesiNotice({
    required this.id,
    required this.title,
    required this.body,
    this.badgeTarget = AcesiBadgeTarget.acesi,
  });
}

/// Turns the notifications the app already has (email alerts from ACEsi's
/// watcher, plus the progress reminders) into ACEsi notices. Two separate
/// states are tracked:
///  - shown-in-chat: the notice was read inside ACEsi (chat message not repeated)
///  - badge: red badge on the dashboard, kept until the student acts on it
class AcesiNoticeService {
  /// Bumped whenever badge state changes so the dashboard rebuilds its badges
  /// immediately when the student returns from ACEsi.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static const _shownPrefix = 'acesiNoticeShown_';
  static const _badgePrefix = 'acesiNoticeBadge_';
  static const _acesiReady = 'acesiNoticeReadyForCards';

  static List<AcesiNotice> get _testNotices => const [
        AcesiNotice(
          id: 'email-venda',
          title: 'Email from Venda',
          body: 'You have received an email from Venda. Open the Email card '
              'on your dashboard to read it, then follow the instructions in '
              'the message.',
          badgeTarget: AcesiBadgeTarget.email,
        ),
        AcesiNotice(
          id: 'consent-form',
          title: 'Consent form reminder',
          body: 'Reminder to upload the consent form. Open My Profile, go to '
              'the Upload Documents page, attach the signed consent form and '
              'tap Save so your application is complete.',
          badgeTarget: AcesiBadgeTarget.progress,
        ),
        AcesiNotice(
          id: 'chat-messages',
          title: 'Chat notifications',
          body: 'You have three chat notifications in Community. Open '
              'Community from your dashboard to read and reply to them.',
          badgeTarget: AcesiBadgeTarget.community,
        ),
        AcesiNotice(
          id: 'nbt-booking',
          title: 'NBT booking',
          body: 'Your booking for NBT is at the Plaza in Braamfontein. I will '
              'notify you 24 hours in advance. Make sure you have your ID and '
              'proof of booking ready, and check the venue and time again the '
              'day before.',
          badgeTarget: AcesiBadgeTarget.progress,
        ),
        AcesiNotice(
          id: 'progress-updated',
          title: 'Progress updated',
          body: 'Your Progress has been updated. Open Your Progress on your '
              'dashboard to see the latest applications and what is still '
              'outstanding.',
          badgeTarget: AcesiBadgeTarget.progress,
        ),
      ];

  static Future<List<AcesiNotice>> fetch() async {
    final notices = <AcesiNotice>[..._testNotices];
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
          badgeTarget: AcesiBadgeTarget.email,
        ));
      }
    } catch (_) {}
    return notices;
  }

  static bool isShownInChat(AcesiNotice notice) =>
      HiveDatabase.settings.get('$_shownPrefix${notice.id}') == 'true';

  static Future<void> markShownInChat(AcesiNotice notice) async {
    await HiveDatabase.settings.put('$_shownPrefix${notice.id}', 'true');
  }

  /// Notices that still need to be shown inside ACEsi chat.
  static Future<List<AcesiNotice>> fetchForChat() async {
    final notices = await fetch();
    return notices.where((n) => !isShownInChat(n)).toList();
  }

  /// After ACEsi has been read, badges move to their respective cards.
  static bool get badgesReadyForCards =>
      HiveDatabase.settings.get(_acesiReady) == 'true';

  static Future<void> markBadgesReadyForCards() async {
    for (final n in _testNotices) {
      await HiveDatabase.settings.put('$_badgePrefix${n.id}', 'true');
    }
    await HiveDatabase.settings.put(_acesiReady, 'true');
    revision.value++;
  }

  static bool hasBadge(AcesiNotice notice) {
    if (!badgesReadyForCards) return false;
    if (notice.id.startsWith('email-')) {
      return !NotificationService.isRemoteRead(
          notice.id.substring('email-'.length));
    }
    return HiveDatabase.settings.get('$_badgePrefix${notice.id}') == 'true';
  }

  /// The '!' state shown on the ACEsi card before the student opens chat.
  static Future<bool> hasPendingAcesiBadge() async {
    if (badgesReadyForCards) return false;
    final unread = await fetchForChat();
    return unread.isNotEmpty;
  }

  static Future<int> acesiCardBadgeCount() async {
    if (await hasPendingAcesiBadge()) return -1; // '!' badge
    if (!badgesReadyForCards) return 0;
    final notices = await fetch();
    return notices
        .where((n) => n.badgeTarget == AcesiBadgeTarget.acesi && hasBadge(n))
        .length;
  }

  static Future<int> emailCardBadgeCount() async {
    if (!badgesReadyForCards) return 0;
    final notices = await fetch();
    return notices
        .where((n) => n.badgeTarget == AcesiBadgeTarget.email && hasBadge(n))
        .length;
  }

  static Future<int> progressCardBadgeCount() async {
    if (!badgesReadyForCards) return 0;
    final notices = await fetch();
    return notices
        .where((n) => n.badgeTarget == AcesiBadgeTarget.progress && hasBadge(n))
        .length;
  }

  static Future<int> communityCardBadgeCount() async {
    if (!badgesReadyForCards) return 0;
    final notices = await fetch();
    return notices
        .where((n) => n.badgeTarget == AcesiBadgeTarget.community && hasBadge(n))
        .length;
  }

  /// Reset the test state once so the full notification sequence can be run
  /// again from the start (ACEsi "!" first, then badges on the cards).
  static Future<void> resetTestStateOnce() async {
    const resetFlag = 'acesiNoticeTestReset_v2';
    if (HiveDatabase.settings.get(resetFlag) == 'true') return;
    final keys = HiveDatabase.settings.keys.toList();
    for (final k in keys) {
      if (k.startsWith(_shownPrefix) || k.startsWith(_badgePrefix) || k == _acesiReady) {
        await HiveDatabase.settings.delete(k);
      }
    }
    await HiveDatabase.settings.put(resetFlag, 'true');
  }
}
