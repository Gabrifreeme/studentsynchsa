import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studentsyncsa/core/theme/app_theme.dart';
import 'package:studentsyncsa/presentation/providers/profile_provider.dart';
import 'package:studentsyncsa/presentation/widgets/common_widgets.dart';
import 'package:studentsyncsa/services/acesi_notice_service.dart';
import 'package:studentsyncsa/services/ai_service.dart';

class AiRecommendationsScreen extends ConsumerStatefulWidget {
  final String? initialMessage;
  /// Only the dashboard ACEsi card (with the red badge) opens notifications.
  /// The big Star and all other entry points open a plain chat.
  final bool showNotices;
  const AiRecommendationsScreen({
    super.key,
    this.initialMessage,
    this.showNotices = false,
  });

  @override
  ConsumerState<AiRecommendationsScreen> createState() =>
      _AiRecommendationsScreenState();
}

class _AiRecommendationsScreenState
    extends ConsumerState<AiRecommendationsScreen> {
  final List<_ChatMessage> _messages = [
    _ChatMessage(
      text: "Hi there! I'm ACEsi\n\n"
          "First things first — complete your profile so I can give you the best recommendations for your needs!",
      isUser: false,
    ),
  ];
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _loading = false;
  String? _lastUserText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialMessage != null &&
          widget.initialMessage!.trim().isNotEmpty) {
        setState(() {
          _messages[0] = _ChatMessage(
            text: widget.initialMessage!.trim(),
            isUser: false,
          );
        });
        return;
      }
      if (widget.showNotices) {
        _loadNotices();
      } else {
        // Plain chat (from the Star): show the trimmed greeting only.
        final profile = ref.read(profileProvider).valueOrNull;
        final name = profile?.personal.firstName.isNotEmpty == true
            ? profile!.personal.firstName
            : 'there';
        setState(() {
          _messages[0] = _ChatMessage(
            text: 'Hi, $name\n\nWhenever you see me, just tap and ask away.',
            isUser: false,
          );
        });
      }
    });
  }

  /// Show ACEsi notices in chat once. The red dashboard badges stay visible
  /// (tracked separately) at their respective places until the student acts.
  Future<void> _loadNotices() async {
    final unread = await AcesiNoticeService.fetchForChat();
    if (!mounted) return;

    if (unread.isEmpty) {
      // No notices: normal greeting. Existing students skip the onboarding
      // "first things first" line entirely.
      final profile = ref.read(profileProvider).valueOrNull;
      final name = profile?.personal.firstName.isNotEmpty == true
          ? profile!.personal.firstName
          : 'there';
      final greeting = "Hi, $name\n\n"
          "Whenever you see me, just tap and ask away.";
      if (_messages.isNotEmpty && !_messages.first.text.contains(name)) {
        setState(() {
          _messages[0] = _ChatMessage(text: greeting, isUser: false);
        });
      }
      return;
    }

    final profile = ref.read(profileProvider).valueOrNull;
    final name = profile?.personal.firstName.isNotEmpty == true
        ? profile!.personal.firstName
        : 'there';
    setState(() {
      // Replace the old onboarding greeting with the notification intro.
      _messages[0] = _ChatMessage(
        text: 'For these topics\n\nHi, $name — a few notifications to take note of.',
        isUser: false,
      );
      for (final n in unread) {
        _messages.add(_ChatMessage(
          text: '${n.title}\n\n${n.body}',
          isUser: false,
          isNotice: true,
        ));
      }
      _messages.add(const _ChatMessage(
        text: 'You can access them all on your dashboard.',
        isUser: false,
      ));
    });
    _scrollDown();
    for (final n in unread) {
      await AcesiNoticeService.markShownInChat(n);
    }
  }

  Future<void> _sendMessage(String text) async {
    _lastUserText = text;
    final profile = ref.read(profileProvider).valueOrNull;
    final userMsg = _ChatMessage(text: text, isUser: true);
    final starMsg = _ChatMessage(text: '', isUser: false);
    setState(() {
      _messages.add(userMsg);
      _messages.add(starMsg);
      _loading = true;
    });
    _scrollDown();

    final contextInfo = profile != null
        ? 'The student is ${profile.personal.firstName}, studying ${profile.grade12Subjects.map((s) => s.subject).join(", ")}, APS: ${profile.apsScore}, interested in ${profile.careerInterests.join(", ")}.'
        : '';

    String accumulated = '';
    try {
      await AiService.askStream(
        prompt: '$contextInfo\nStudent asks: $text',
        onToken: (token) {
          accumulated += token;
          // Keep the real error visible so we can diagnose it.
          setState(() {
            _messages.last = _ChatMessage(
              text: accumulated,
              isUser: false,
            );
          });
          _scrollDown();
        },
      );

      if (accumulated.trim().isEmpty) {
        accumulated = 'Sorry, no reply came through. Please try again.';
      }

      setState(() {
        _messages.last = _ChatMessage(
          text: accumulated,
          isUser: false,
        );
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _messages.last = _ChatMessage(
          text: accumulated.isEmpty ? 'Something went wrong. Tap retry to try again.' : accumulated,
          isUser: false,
          state: StarMessageState.error,
        );
        _loading = false;
      });
    }
  }

  Future<void> _askInitial() async {
    final profile = ref.read(profileProvider).valueOrNull;
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Complete your profile first so ACEsi can help you!'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final subjects = profile.grade12Subjects.isNotEmpty
        ? profile.grade12Subjects.map((s) => '${s.subject} (${s.mark}%)').toList()
        : profile.grade11Subjects.map((s) => '${s.subject} (${s.mark}%)').toList();

    final prompt = AiService.buildPrompt(
      firstName: profile.personal.firstName,
      apsScore: profile.apsScore,
      subjects: subjects,
      careerInterests: profile.careerInterests,
      province: profile.address.province,
    );

    final starMsg = _ChatMessage(text: '', isUser: false);
    setState(() {
      _messages.add(starMsg);
      _loading = true;
    });

    String accumulated = '';
    try {
      await AiService.askStream(
        prompt: prompt,
        onToken: (token) {
          accumulated += token;
          // Keep the real error visible so we can diagnose it.
          setState(() {
            _messages.last = _ChatMessage(
              text: accumulated,
              isUser: false,
            );
          });
          _scrollDown();
        },
      );

      if (accumulated.trim().isEmpty) {
        accumulated = 'Sorry, no reply came through. Please try again.';
      }

      setState(() {
        _messages.last = _ChatMessage(
          text: accumulated,
          isUser: false,
        );
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _messages.last = _ChatMessage(
          text: accumulated.isEmpty ? 'Something went wrong. Tap retry to try again.' : accumulated,
          isUser: false,
          state: StarMessageState.error,
        );
        _loading = false;
      });
    }
  }

  Future<void> _retry() async {
    if (_lastUserText != null) {
      await _sendMessage(_lastUserText!);
    } else {
      await _askInitial();
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    // Once the student has read the notices and leaves ACEsi, move the red
    // badges to their respective dashboard cards.
    AcesiNoticeService.markBadgesReadyForCards();
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StarAvatar(size: 28),
              SizedBox(width: 6),
              Text('ACEsi'),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(11),
                      itemCount: _messages.length,
                      itemBuilder: (context, i) {
                        final msg = _messages[i];
                        return _ChatBubble(
                          message: msg,
                          onRetry: msg.state == StarMessageState.error ? _retry : null,
                        );
                      },
                    ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                    top: BorderSide(color: AppColors.surfaceLight, width: 1)),
              ),
              padding: EdgeInsets.only(
                left: 12,
                right: 12,
                top: 8,
                bottom: MediaQuery.of(context).padding.bottom + 8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 13),
                      textInputAction: TextInputAction.send,
                      onSubmitted: _loading
                          ? null
                          : (v) {
                              if (v.trim().isNotEmpty) {
                                _sendMessage(v.trim());
                                _ctrl.clear();
                              }
                            },
                      decoration: const InputDecoration(
                        hintText: 'Ask ACEsi anything...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: _loading
                        ? null
                        : () {
                            if (_ctrl.text.trim().isNotEmpty) {
                              _sendMessage(_ctrl.text.trim());
                              _ctrl.clear();
                            }
                          },
                    icon: const Icon(Icons.send_rounded,
                        color: AppColors.starGold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum StarMessageState { success, error }

class _ChatMessage {
  final String text;
  final bool isUser;
  final bool isNotice;
  final StarMessageState state;
  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.isNotice = false,
    this.state = StarMessageState.success,
  });
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage message;
  final VoidCallback? onRetry;
  const _ChatBubble({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            const StarAvatar(size: 28),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: message.isNotice
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : message.isUser
                        ? AppColors.primary.withValues(alpha: 0.2)
                        : AppColors.card,
                border: message.isNotice
                    ? Border.all(color: AppColors.starGold.withValues(alpha: 0.6))
                    : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(
                      message.isUser ? 16 : 4),
                  bottomRight: Radius.circular(
                      message.isUser ? 4 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.isNotice)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text(
                        'ACEsi notification',
                        style: TextStyle(
                            color: AppColors.starGold,
                            fontSize: 9,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  Text(
                    message.text,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  if (message.state == StarMessageState.error && onRetry != null) ...[
                    const SizedBox(height: 7),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Retry'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.starGold,
                          side: const BorderSide(color: AppColors.starGold),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (message.isUser) const SizedBox(width: 6),
        ],
      ),
    );
  }
}
