import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation/auth_gate_service.dart';
import '../../../app/theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_widgets.dart';
import '../presentation/auth_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;
  bool _busy = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _continueAsGuest() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      ref.read(authGateServiceProvider).clear();
      await ref.read(authControllerProvider.notifier).continueAsGuest();
      if (mounted) context.go('/');
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.messageFor(error), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() async {
    await ref.read(authControllerProvider.notifier).markOnboardingSeen();
    if (mounted) context.go('/login');
  }

  void _next() {
    if (_page < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _continueAsGuest();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final slides = [
      (
        Icons.restaurant_menu_rounded,
        l10n.guestFeatureCatalogTitle,
        l10n.onboardingFeature1,
        AppColors.emerald,
      ),
      (
        Icons.monitor_heart_rounded,
        l10n.guestFeatureHealthTitle,
        l10n.onboardingFeature2,
        AppColors.coral,
      ),
      (
        Icons.document_scanner_rounded,
        l10n.scanTitle,
        l10n.onboardingFeature3,
        AppColors.blue,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  const AppBrandMark(size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.appName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _continueAsGuest,
                    child: Text(l10n.onboardingSkip),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final minHeight = constraints.maxHeight > 32
                            ? constraints.maxHeight - 32
                            : 0.0;
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: minHeight),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 196,
                                  height: 196,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 186,
                                        height: 186,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: slide.$4.withValues(
                                            alpha: 0.08,
                                          ),
                                          border: Border.all(
                                            color: slide.$4.withValues(
                                              alpha: 0.12,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 122,
                                        height: 122,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: AppColors.brandGradient,
                                          borderRadius: BorderRadius.circular(
                                            38,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: slide.$4.withValues(
                                                alpha: 0.3,
                                              ),
                                              blurRadius: 26,
                                              offset: const Offset(0, 12),
                                              spreadRadius: -6,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          slide.$1,
                                          size: 54,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Positioned(
                                        top: 22,
                                        right: 26,
                                        child: Container(
                                          width: 18,
                                          height: 18,
                                          decoration: BoxDecoration(
                                            color: slide.$4.withValues(
                                              alpha: 0.75,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 30,
                                        left: 24,
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: scheme.primary.withValues(
                                              alpha: 0.35,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 22),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 360,
                                  ),
                                  child: Text(
                                    slide.$2,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 340,
                                  ),
                                  child: Text(
                                    slide.$3,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  slides.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: index == _page ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: index == _page
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _next,
                child: Text(
                  _page == 2 ? l10n.guestExploreButton : l10n.commonNext,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy ? null : _signIn,
                child: Text(l10n.authSignIn),
              ),
              const SizedBox(height: 2),
              TextButton(
                onPressed: _busy ? null : _continueAsGuest,
                child: Text(l10n.authContinueAsGuest),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
