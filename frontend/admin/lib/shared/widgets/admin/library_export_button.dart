import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/localization/admin_strings.dart';
import '../../../core/api/api_consumer.dart';

class LibraryExportScope extends InheritedWidget {
  const LibraryExportScope({
    required this.apiConsumer,
    required super.child,
    super.key,
  });

  final ApiConsumer apiConsumer;

  static ApiConsumer? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LibraryExportScope>()
        ?.apiConsumer;
  }

  @override
  bool updateShouldNotify(LibraryExportScope oldWidget) =>
      oldWidget.apiConsumer != apiConsumer;
}

class LibraryExportButton extends StatefulWidget {
  const LibraryExportButton({
    this.apiConsumer,
    this.asFilledButton = false,
    super.key,
  });

  final ApiConsumer? apiConsumer;
  final bool asFilledButton;

  @override
  State<LibraryExportButton> createState() => _LibraryExportButtonState();
}

class _LibraryExportButtonState extends State<LibraryExportButton> {
  bool _exporting = false;

  Future<void> _export(ApiConsumer apiConsumer, AdminLocale locale) async {
    setState(() => _exporting = true);
    try {
      final response = await apiConsumer.send(
        const ApiRequest(path: '/staff/administration/library-export'),
      );
      if (response.statusCode != 200) {
        throw StateError('Export failed: ${response.statusCode}');
      }
      final encoder = const JsonEncoder.withIndent('  ');
      final formatted = encoder.convert(response.body);
      if (!mounted) return;
      setState(() => _exporting = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AdminStrings.exportLibraryJsonTitle(locale)),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(formatted),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(dialogContext);
                await Clipboard.setData(ClipboardData(text: formatted));
                if (!mounted) return;
                navigator.pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(AdminStrings.exportLibraryJsonCopied(locale)),
                  ),
                );
              },
              child: Text(AdminStrings.auditCopy(locale)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AdminStrings.close(locale)),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AdminStrings.exportLibraryJsonError(locale)} $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apiConsumer = widget.apiConsumer ?? LibraryExportScope.maybeOf(context);
    if (apiConsumer == null) {
      return const SizedBox.shrink();
    }
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final tooltip = AdminStrings.exportLibraryJson(locale);

    if (widget.asFilledButton) {
      return OutlinedButton.icon(
        onPressed: _exporting ? null : () => _export(apiConsumer, locale),
        icon: _exporting
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.download_outlined, size: 18),
        label: Text(tooltip),
      );
    }

    return IconButton(
      tooltip: tooltip,
      onPressed: _exporting ? null : () => _export(apiConsumer, locale),
      icon: _exporting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_outlined),
    );
  }
}
