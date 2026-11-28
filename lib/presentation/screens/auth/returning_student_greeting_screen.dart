import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:studentsyncsa/core/theme/app_theme.dart';
import 'package:studentsyncsa/data/datasources/local/hive_database.dart';
import 'package:studentsyncsa/presentation/widgets/common_widgets.dart';

/// Shown only once, after a returning student logs in with a completed profile.
class ReturningStudentGreetingScreen extends StatelessWidget {
  const ReturningStudentGreetingScreen({super.key});

  static const flag = 'returningStudentGreetingShown';

  static void markShown() {
    HiveDatabase.settings.put(flag, 'true');
  }

  @override
  Widget build(BuildContext context) {
    const beforeStar =
        'Now that your profile is up to date, you can work straight from '
        'your dashboard. And remember to just keep following the ';

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StarAvatar(size: 96, pulse: true),
                  const SizedBox(height: 28),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 16, height: 1.6),
                      children: [
                        const TextSpan(text: beforeStar),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Image.asset(
                              'assets/images/star_avatar.png',
                              width: 20,
                              height: 20,
                            ),
                          ),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 34),
                  ElevatedButton.icon(
                    onPressed: () {
                      markShown();
                      if (context.mounted) context.go('/dashboard');
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Go to Dashboard'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.starGold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 11),
                      textStyle: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
