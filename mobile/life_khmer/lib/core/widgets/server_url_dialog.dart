import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_base_url_controller.dart';
import '../config/app_config.dart';
import '../l10n/l10n.dart';
import 'app_widgets.dart';

Future<void> showServerUrlDialog(BuildContext context, WidgetRef ref) async {
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) =>
        _ServerUrlDialog(initialValue: ref.read(apiBaseUrlProvider)),
  );
  if (result == null || !context.mounted) return;
  final updated = await ref
      .read(apiBaseUrlProvider.notifier)
      .setBaseUrl(result);
  if (updated && context.mounted) {
    showAppSnackBar(context, context.l10n.settingsServerUrlSaved);
  }
}

class _ServerUrlDialog extends StatefulWidget {
  const _ServerUrlDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends State<_ServerUrlDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Row(
        children: [
          AppIconBadge(
            icon: Icons.dns_outlined,
            color: theme.colorScheme.primary,
            size: 36,
            iconSize: 18,
            radius: 11,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(l10n.settingsServerUrl)),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: l10n.settingsServerUrl,
                  hintText: l10n.settingsServerUrlHint,
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
                validator: (value) =>
                    AppConfig.normalizeApiBaseUrl(value) == null
                    ? l10n.settingsServerUrlInvalid
                    : null,
              ),
              const SizedBox(height: 12),
              AppNotice(
                icon: Icons.info_outline_rounded,
                message: l10n.settingsServerUrlHelp,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
      ],
    );
  }
}
