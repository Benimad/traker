import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/core/constants/app_routes.dart';
import 'package:pocketflow/providers/settings_provider.dart';

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String message;

  const _OnboardingPage(this.icon, this.title, this.message);
}

/// First-launch introduction with currency selection on the last step.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  String _currencyCode = 'USD';

  static const List<_OnboardingPage> _pages = [
    _OnboardingPage(
      Icons.account_balance_wallet_rounded,
      'Track every dirham, dollar & euro',
      'Log income and expenses in seconds. PocketFlow works 100% offline — your data never leaves your phone.',
    ),
    _OnboardingPage(
      Icons.pie_chart_rounded,
      'Budgets & beautiful insights',
      'Set daily, weekly or monthly budgets and watch interactive charts reveal where your money goes.',
    ),
    _OnboardingPage(
      Icons.savings_rounded,
      'Reach your savings goals',
      'Create goals, track progress and celebrate every milestone. Pick your currency to get started.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.setCurrency(_currencyCode);
    await notifier.completeOnboarding();
    if (mounted) context.go(AppRoutes.dashboard);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child:
                              Icon(page.icon, size: 72, color: scheme.primary),
                        )
                            .animate()
                            .scale(duration: 400.ms, curve: Curves.easeOutBack),
                        const SizedBox(height: 40),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ).animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 16),
                        Text(
                          page.message,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ).animate().fadeIn(delay: 200.ms),
                        if (index == _pages.length - 1) ...[
                          const SizedBox(height: 28),
                          DropdownMenu<String>(
                            initialSelection: _currencyCode,
                            label: const Text('Currency'),
                            onSelected: (code) {
                              if (code != null) {
                                setState(() => _currencyCode = code);
                              }
                            },
                            dropdownMenuEntries: [
                              for (final c in AppConstants.currencies)
                                DropdownMenuEntry(
                                  value: c.code,
                                  label: '${c.code} — ${c.name}',
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < _pages.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.only(right: 6),
                          width: i == _page ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? scheme.primary
                                : scheme.outlineVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  FilledButton(
                    onPressed: () {
                      if (isLast) {
                        _finish();
                      } else {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                    child: Text(isLast ? 'Get Started' : 'Next'),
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
