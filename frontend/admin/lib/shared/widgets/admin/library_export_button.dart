import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/localization/admin_strings.dart';
import '../../../config/theme/admin_tokens.dart';
import '../../../core/api/api_consumer.dart';
import 'library_export_path_controller.dart';
import 'library_file_saver.dart';

class LibraryExportScope extends InheritedWidget {
  const LibraryExportScope({
    required this.apiConsumer,
    required this.pathController,
    required super.child,
    super.key,
  });

  final ApiConsumer apiConsumer;
  final LibraryExportPathController pathController;

  static LibraryExportScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<LibraryExportScope>();
  }

  @override
  bool updateShouldNotify(LibraryExportScope oldWidget) =>
      oldWidget.apiConsumer != apiConsumer ||
      oldWidget.pathController != pathController;
}

class LibraryExportButton extends StatefulWidget {
  const LibraryExportButton({
    this.apiConsumer,
    this.pathController,
    this.section,
    this.asFilledButton = false,
    this.onSaveFile,
    super.key,
  });

  final ApiConsumer? apiConsumer;
  final LibraryExportPathController? pathController;
  final String? section;
  final bool asFilledButton;
  final Future<String> Function({
    required String pathOrName,
    required String content,
  })? onSaveFile;

  @override
  State<LibraryExportButton> createState() => _LibraryExportButtonState();
}

class _LibraryExportButtonState extends State<LibraryExportButton> {
  final LibraryExportPathController _fallbackController =
      LibraryExportPathController();
  bool _loading = false;

  @override
  void dispose() {
    _fallbackController.dispose();
    super.dispose();
  }

  LibraryExportPathController _resolveController(LibraryExportScope? scope) {
    return widget.pathController ?? scope?.pathController ?? _fallbackController;
  }

  String _endpointPath() {
    final section = widget.section?.trim();
    if (section != null && section.isNotEmpty) {
      return '/staff/administration/library-export?section=$section';
    }
    return '/staff/administration/library-export';
  }

  Future<String> _fetchFormattedJson(ApiConsumer apiConsumer) async {
    final response = await apiConsumer.send(
      ApiRequest(path: _endpointPath()),
    );
    if (response.statusCode != 200) {
      throw StateError('Export failed: ${response.statusCode}');
    }
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(response.body);
  }

  Future<void> _openExportDialog(
    ApiConsumer apiConsumer,
    LibraryExportPathController pathController,
    AdminLocale locale,
  ) async {
    setState(() => _loading = true);
    try {
      await pathController.ensureLoaded();
      final formatted = await _fetchFormattedJson(apiConsumer);
      if (!mounted) return;
      setState(() => _loading = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _LibraryExportDialog(
          content: formatted,
          locale: locale,
          section: widget.section,
          pathController: pathController,
          onSaveFile: widget.onSaveFile,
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
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _quickDownload(
    ApiConsumer apiConsumer,
    LibraryExportPathController pathController,
    AdminLocale locale,
  ) async {
    await pathController.ensureLoaded();
    if (kIsWeb) {
      await restoreLibraryExportDirectory();
    }
    var targetPath = pathController.resolveFilePath(section: widget.section);
    final defaultName = buildLibraryExportFileName(section: widget.section);

    // If a directory handle exists on web, make sure we still have permission
    // instead of reopening the directory picker.
    if (kIsWeb && hasPickedDirectory) {
      final granted = await ensureDirectoryPermission();
      if (!granted) {
        return;
      }
    }

    // Only open the picker when no directory/path has been chosen at all.
    final needsFolderPick = widget.onSaveFile == null &&
        ((!kIsWeb && targetPath.isEmpty) ||
            (kIsWeb && supportsNativePathPicker && !hasPickedDirectory));

    if (needsFolderPick) {
      if (supportsNativePathPicker) {
        try {
          final picked = await pickLibraryExportPath(
            targetPath,
            defaultFileName: defaultName,
          );
          if (picked == null || picked.trim().isEmpty) {
            return;
          }
          targetPath = picked.trim();
          await pathController.savePathOrDirectory(targetPath);
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${AdminStrings.exportSaveError(locale)} $error'),
            ),
          );
          return;
        }
      } else if (targetPath.isEmpty) {
        await _openExportDialog(apiConsumer, pathController, locale);
        return;
      }
    }

    if (targetPath.isEmpty) {
      targetPath = defaultName;
    }

    if (!isValidSavePath(targetPath)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AdminStrings.exportInvalidPath(locale))),
      );
      await _openExportDialog(apiConsumer, pathController, locale);
      return;
    }

    setState(() => _loading = true);
    try {
      final formatted = await _fetchFormattedJson(apiConsumer);
      final saver = widget.onSaveFile ?? saveLibraryJsonFile;
      final savedTarget = await saver(
        pathOrName: targetPath,
        content: formatted,
      );
      await pathController.savePathOrDirectory(savedTarget);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AdminStrings.exportSavedSuccess(locale, savedTarget)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AdminStrings.exportSaveError(locale)} $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = LibraryExportScope.maybeOf(context);
    final apiConsumer = widget.apiConsumer ?? scope?.apiConsumer;
    if (apiConsumer == null) {
      return const SizedBox.shrink();
    }
    final pathController = _resolveController(scope);
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final borderColor = colorScheme.primary.withValues(alpha: 0.62);
    final radius = BorderRadius.circular(AdminTokens.radiusInput);
    final height = widget.asFilledButton ? 40.0 : 34.0;

    return Padding(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: widget.asFilledButton ? 0 : 4,
      ),
      child: Material(
        color: colorScheme.primaryContainer.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: AdminStrings.exportLibraryJson(locale),
                child: InkWell(
                  onTap: _loading
                      ? null
                      : () => _openExportDialog(
                          apiConsumer,
                          pathController,
                          locale,
                        ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.asFilledButton
                          ? AdminTokens.spacingMd
                          : AdminTokens.spacingSm,
                    ),
                    child: Center(
                      child: _loading
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            )
                          : Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                widget.asFilledButton
                                    ? AdminStrings.exportLibraryJson(locale)
                                    : 'json',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: borderColor,
              ),
              Tooltip(
                message: AdminStrings.exportQuickDownload(locale),
                child: InkWell(
                  onTap: _loading
                      ? null
                      : () => _quickDownload(
                          apiConsumer,
                          pathController,
                          locale,
                        ),
                  child: SizedBox(
                    width: height,
                    height: height,
                    child: Icon(
                      Icons.download,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryExportDialog extends StatefulWidget {
  const _LibraryExportDialog({
    required this.content,
    required this.locale,
    required this.pathController,
    this.section,
    this.onSaveFile,
  });

  final String content;
  final AdminLocale locale;
  final LibraryExportPathController pathController;
  final String? section;
  final Future<String> Function({
    required String pathOrName,
    required String content,
  })? onSaveFile;

  @override
  State<_LibraryExportDialog> createState() => _LibraryExportDialogState();
}

class _LibraryExportDialogState extends State<_LibraryExportDialog> {
  late final TextEditingController _pathController;
  bool _busy = false;
  bool _editingLocally = false;
  String? _statusMessage;
  bool _isError = false;

  String get _defaultFileName =>
      buildLibraryExportFileName(section: widget.section);

  @override
  void initState() {
    super.initState();
    final resolved = widget.pathController.resolveFilePath(
      section: widget.section,
    );
    _pathController = TextEditingController(
      text: resolved.isNotEmpty
          ? resolved
          : defaultLibraryExportPath(section: widget.section),
    );
    widget.pathController.addListener(_syncFromController);
  }

  void _syncFromController() {
    if (!mounted || _editingLocally) return;
    final resolved = widget.pathController.resolveFilePath(
      section: widget.section,
    );
    if (resolved.isNotEmpty && _pathController.text != resolved) {
      _pathController.text = resolved;
    }
  }

  @override
  void dispose() {
    widget.pathController.removeListener(_syncFromController);
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _browse() async {
    final locale = widget.locale;
    if (!supportsNativePathPicker) {
      setState(() {
        _isError = false;
        _statusMessage = AdminStrings.exportWebBrowseHint(locale);
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final selected = await pickLibraryExportPath(
        _pathController.text,
        defaultFileName: _defaultFileName,
      );
      if (selected != null && mounted) {
        _editingLocally = true;
        _pathController.text = selected;
        await widget.pathController.savePathOrDirectory(selected);
        _editingLocally = false;
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isError = true;
          _statusMessage = '${AdminStrings.exportSaveError(locale)} $error';
        });
      }
    } finally {
      _editingLocally = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadOrSave() async {
    final locale = widget.locale;
    var target = _pathController.text.trim();

    if (target.isEmpty) {
      if (supportsNativePathPicker) {
        await _browse();
        target = _pathController.text.trim();
        if (target.isEmpty) return;
      } else {
        setState(() {
          _isError = true;
          _statusMessage = AdminStrings.exportPathRequired(locale);
        });
        return;
      }
    }

    if (!isValidSavePath(target)) {
      setState(() {
        _isError = true;
        _statusMessage = AdminStrings.exportInvalidPath(locale);
      });
      return;
    }

    final resolvedTarget = resolveLibraryExportPath(
      savedPathOrDir: target,
      defaultFileName: _defaultFileName,
    );

    // On Chromium web, restore any persisted directory handle from IndexedDB first.
    if (kIsWeb && widget.onSaveFile == null && supportsNativePathPicker) {
      await restoreLibraryExportDirectory();
      if (hasPickedDirectory) {
        final granted = await ensureDirectoryPermission();
        if (!granted) return;
      } else {
        await _browse();
        if (!hasPickedDirectory) return;
      }
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final saver = widget.onSaveFile ?? saveLibraryJsonFile;
      final savedTarget = await saver(
        pathOrName: kIsWeb && hasPickedDirectory
            ? '$pickedDirectoryLabel/$_defaultFileName'
            : resolvedTarget,
        content: widget.content,
      );
      await widget.pathController.savePathOrDirectory(savedTarget);
      if (!mounted) return;
      setState(() {
        _isError = false;
        _statusMessage = AdminStrings.exportSavedSuccess(locale, savedTarget);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AdminStrings.exportSavedSuccess(locale, savedTarget)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = '${AdminStrings.exportSaveError(locale)} $error';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.locale;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      title: Text(
        '${AdminStrings.exportLibraryJsonTitle(locale)} · $_defaultFileName',
      ),
      content: SizedBox(
        width: 640,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextField(
                      controller: _pathController,
                      enabled: !_busy,
                      onChanged: (value) {
                        _editingLocally = true;
                        if (value.trim().isEmpty || isValidSavePath(value)) {
                          widget.pathController.savePathOrDirectory(value);
                        }
                        _editingLocally = false;
                        if (_isError && _statusMessage != null) {
                          setState(() {
                            _isError = false;
                            _statusMessage = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: AdminStrings.exportSavePathLabel(locale),
                        prefixIcon: const Icon(
                          Icons.folder_open_outlined,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AdminTokens.spacingSm),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _browse,
                  icon: const Icon(Icons.drive_folder_upload_outlined, size: 18),
                  label: Text(AdminStrings.exportBrowse(locale)),
                ),
              ],
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AdminTokens.spacingXs),
              Text(
                _statusMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _isError ? colorScheme.error : colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: AdminTokens.spacingMd),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.35,
                    ),
                    borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AdminTokens.spacingSm),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: SelectableText(
                        widget.content,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(AdminStrings.close(locale)),
        ),
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: widget.content));
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        AdminStrings.exportLibraryJsonCopied(locale),
                      ),
                    ),
                  );
                },
          icon: const Icon(Icons.copy_outlined, size: 18),
          label: Text(AdminStrings.auditCopy(locale)),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _downloadOrSave,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined, size: 18),
          label: Text(AdminStrings.exportDownload(locale)),
        ),
      ],
    );
  }
}
