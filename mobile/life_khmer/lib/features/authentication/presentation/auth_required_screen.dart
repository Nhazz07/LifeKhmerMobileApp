import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation/auth_gate_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_widgets.dart';

class AuthRequiredScreen extends ConsumerStatefulWidget {
  const AuthRequiredScreen({super.key});

  @override
  ConsumerState<AuthRequiredScreen> createState() => _AuthRequiredScreenState();
}

class _AuthRequiredScreenState extends ConsumerState<AuthRequiredScreen> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_shown) {
        _shown = true;
        _showGate();
      }
    });
  }

  Future<void> _showGate() async {
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (sheetContext) {
        final l10n = sheetContext.l10n;
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        return SafeArea(
          child: PopScope(
            canPop: false,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: AppIconBadge(
                        icon: Icons.lock_outline_rounded,
                        size: 64,
                        radius: 20,
                        iconSize: 30,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.guestAuthRequiredTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.guestAuthRequiredBody,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        context.go('/login');
                      },
                      child: Text(l10n.authSignIn),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        context.go('/register');
                      },
                      child: Text(l10n.authSignUp),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () {
                        ref.read(authGateServiceProvider).clear();
                        Navigator.of(sheetContext).pop();
                        context.go('/');
                      },
                      child: Text(l10n.guestContinueExploring),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      final status = ref.read(authGateServiceProvider).pendingLocation;
      if (status == null) context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppBrandMark(size: 64),
              const SizedBox(height: 18),
              Text(
                context.l10n.guestAuthRequiredTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
