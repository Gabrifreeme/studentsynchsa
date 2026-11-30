import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:studentsyncsa/core/theme/app_theme.dart';
import 'package:studentsyncsa/data/datasources/mock_bursary_data.dart';
import 'package:studentsyncsa/presentation/widgets/common_widgets.dart';
import 'package:studentsyncsa/presentation/screens/funding/funding_webview_screen.dart';
import 'package:studentsyncsa/presentation/screens/funding/funding_offline_guide.dart';

class FundingDetailScreen extends StatelessWidget {
  final String bursaryId;
  const FundingDetailScreen({super.key, required this.bursaryId});

  @override
  Widget build(BuildContext context) {
    final bursary = MockBursaryData.all.where((b) => b.id == bursaryId).firstOrNull;

    if (bursary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Funding Details')),
        body: const Center(child: Text('Not found')),
      );
    }

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(bursary.name),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width < 600
                  ? double.infinity
                  : 620,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const StarIcon(Icons.arrow_back_rounded, size: 20),
                  ),
                  const SizedBox(height: 8),
                  // 1. Provider identity card with logo — same style as universities
                  AppCard(
                    child: SizedBox(
                      width: double.infinity,
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              'assets/logos/${bursary.id}.png',
                              width: 40,
                              height: 40,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const SizedBox(width: 28),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(bursary.name,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary)),
                                const SizedBox(height: 3),
                                Text(bursary.provider,
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 10)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // 2. Offline funding guide — same card as the universities' guide
                  AppCard(
                    child: SizedBox(
                      width: double.infinity,
                      child: FundingOfflineGuide(
                        bursaryId: bursary.id,
                        title: '${bursary.name} Offline Guide',
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // 3. Info chips
                  _infoChip(Icons.account_balance_wallet_outlined,
                      'Type: ${bursary.type}'),
                  const SizedBox(height: 6),
                  if (bursary.coverage.isNotEmpty) ...[
                    _infoChip(Icons.monetization_on_outlined,
                        'Coverage: ${bursary.coverage}'),
                    const SizedBox(height: 6),
                  ],
                  if (bursary.deadline != null) ...[
                    _infoChip(
                        Icons.calendar_today_outlined,
                        'Deadline: ${bursary.deadline!.day}/${bursary.deadline!.month}/${bursary.deadline!.year}'),
                    const SizedBox(height: 6),
                  ],
                  // 4. Two preview images, like the universities' cards
                  AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset('assets/images/${bursary.id}_1.png',
                                width: double.infinity,
                                height: 120,
                                fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset('assets/images/${bursary.id}_2.png',
                                width: double.infinity,
                                height: 120,
                                fit: BoxFit.cover),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  // 5. Apply button with ACEsi Star alongside it
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _openApplication(context, bursary),
                        icon: const StarIcon(Icons.auto_awesome_rounded, size: 16),
                        label: const Text('Apply'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(120, 36),
                          side: const BorderSide(color: AppColors.primary),
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          final message =
                              'Ask me anything about ${bursary.name}, its eligibility or how to apply.';
                          context.push(
                              '/ai-recommendations?message=${Uri.encodeComponent(message)}');
                        },
                        child: const StarAvatar(size: 40, pulse: true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Opens ${bursary.provider}\'s official application page',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 9),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// On web, go straight to the provider's application site — no intermediate
  /// "Open Portal" page, so the student never has to hunt for the form.
  /// On mobile the in-app WebView with Star auto-fill is used instead.
  void _openApplication(BuildContext context, dynamic bursary) async {
    if (kIsWeb) {
      final uri = Uri.parse(bursary.applicationUrl as String);
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {}
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open ${bursary.applicationUrl}')),
        );
      }
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FundingWebViewScreen(
          url: bursary.applicationUrl,
          name: bursary.name,
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.starGold),
          const SizedBox(width: 7),
          Flexible(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
