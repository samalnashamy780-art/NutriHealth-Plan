import 'package:flutter/material.dart';

import '../../../config/localization/admin_strings.dart';

Future<bool> confirmDiscardChanges(
  BuildContext context,
  AdminLocale locale,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(AdminStrings.unsavedChangesTitle(locale)),
      content: Text(AdminStrings.unsavedChangesBody(locale)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(AdminStrings.stay(locale)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(AdminStrings.discard(locale)),
        ),
      ],
    ),
  );
  return result == true;
}

Future<bool> confirmSensitiveAction(
  BuildContext context, {
  required AdminLocale locale,
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final colorScheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(AdminStrings.cancel(locale)),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colorScheme.error,
                  foregroundColor: colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

class UnsavedChangesPopScope extends StatelessWidget {
  const UnsavedChangesPopScope({
    required this.hasUnsavedChanges,
    required this.child,
    this.isBusy = false,
    super.key,
  });

  final bool hasUnsavedChanges;
  final bool isBusy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return PopScope<Object?>(
      canPop: !hasUnsavedChanges && !isBusy,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || isBusy) return;
        final discard = await confirmDiscardChanges(context, locale);
        if (discard && context.mounted) {
          Navigator.of(context).pop(result);
        }
      },
      child: child,
    );
  }
}
