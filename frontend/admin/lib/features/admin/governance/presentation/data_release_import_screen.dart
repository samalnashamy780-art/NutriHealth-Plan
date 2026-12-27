import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../reference_data/data/data_release_repository.dart';
import '../../reference_data/domain/data_release.dart';

class DataReleaseImportScreen extends StatefulWidget {
  const DataReleaseImportScreen({required this.repository, super.key});

  final DataReleaseRepository repository;

  @override
  State<DataReleaseImportScreen> createState() =>
      _DataReleaseImportScreenState();
}

class _DataReleaseImportScreenState extends State<DataReleaseImportScreen> {
  final _jsonController = TextEditingController(
    text: '[\n  {"food_code": "F-NEW-1", "name_ar": "صنف جديد", "name_en": "New item"}\n]',
  );
  late final Future<DataReleasePage> _releasesFuture;
  int? _releaseId;
  bool _submitting = false;
  String? _error;
  String? _successMessage;
  List<Map<String, dynamic>> _blockingErrors = const [];
  List<Map<String, dynamic>> _warnings = const [];

  @override
  void initState() {
    super.initState();
    _releasesFuture = widget.repository.list(
      releaseStatus: 'draft',
      perPage: 100,
    );
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _submit(AdminLocale locale) async {
    if (_releaseId == null) {
      setState(() => _error = AdminStrings.importNoDrafts(locale));
      return;
    }
    List<Map<String, Object?>> items;
    try {
      final decoded = jsonDecode(_jsonController.text);
      if (decoded is! List) {
        throw const FormatException('Expected JSON array.');
      }
      items = decoded
          .map((e) => Map<String, Object?>.from(e as Map))
          .toList();
    } catch (_) {
      setState(() {
        _error = AdminStrings.importInvalidJson(locale);
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _successMessage = null;
      _blockingErrors = const [];
      _warnings = const [];
    });
    try {
      final result = await widget.repository.importBatch(
        dataReleaseId: _releaseId!,
        foodItems: items,
      );
      if (!mounted) return;
      if (result['failed'] == true) {
        setState(() {
          _blockingErrors = ((result['blocking_errors'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _warnings = ((result['warnings'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _error = result['message']?.toString();
        });
      } else {
        final data = Map<String, dynamic>.from(result['data'] as Map);
        final count = (data['imported_count'] as num).toInt();
        setState(() {
          _successMessage = AdminStrings.importSuccess(locale, count);
          _warnings = ((data['warnings'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'import_release')),
      ),
      body: FutureBuilder<DataReleasePage>(
        future: _releasesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: AdminSurfaceCard(child: Text(snapshot.error.toString())),
            );
          }
          final drafts = snapshot.data!.releases;
          return ListView(
            padding: const EdgeInsets.all(AdminTokens.spacingLg),
            children: [
              AdminSurfaceCard(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AdminStrings.importNotice(locale),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AdminTokens.spacingMd),
                    if (drafts.isEmpty)
                      Text(
                        AdminStrings.importNoDrafts(locale),
                        style: TextStyle(color: colorScheme.error),
                      )
                    else
                      DropdownButtonFormField<int>(
                        initialValue: _releaseId,
                        decoration: InputDecoration(
                          labelText: AdminStrings.importDraftRelease(locale),
                        ),
                        items: drafts
                            .map(
                              (r) => DropdownMenuItem(
                                value: r.dataReleaseId,
                                child: Text('${r.sourceName} · ${r.versionLabel}'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _releaseId = value),
                      ),
                    const SizedBox(height: AdminTokens.spacingMd),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextField(
                        controller: _jsonController,
                        maxLines: 10,
                        decoration: InputDecoration(
                          labelText: AdminStrings.importJsonLabel(locale),
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: AdminTokens.spacingMd),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        onPressed: _submitting || drafts.isEmpty
                            ? null
                            : () => _submit(locale),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file_outlined),
                        label: Text(AdminStrings.importRun(locale)),
                      ),
                    ),
                  ],
                ),
              ),
              if (_successMessage != null) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                AdminSurfaceCard(
                  padding: const EdgeInsets.all(AdminTokens.spacingMd),
                  child: AdminStatusBadge(
                    label: _successMessage!,
                    icon: Icons.check_circle_outline,
                    tone: AdminStatusTone.success,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                Text(_error!, style: TextStyle(color: colorScheme.error)),
              ],
              if (_blockingErrors.isNotEmpty) ...[
                const SizedBox(height: AdminTokens.spacingSm),
                AdminSurfaceCard(
                  padding: const EdgeInsets.all(AdminTokens.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AdminStrings.importBlockingErrors(locale),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: AdminTokens.spacingXs),
                      for (final e in _blockingErrors)
                        Text(
                          '#${e['row']} (${e['field']}): ${e['message']}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (_warnings.isNotEmpty) ...[
                const SizedBox(height: AdminTokens.spacingSm),
                AdminSurfaceCard(
                  padding: const EdgeInsets.all(AdminTokens.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AdminStrings.importWarnings(locale),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AdminTokens.spacingXs),
                      for (final w in _warnings)
                        Text(
                          '#${w['row']} (${w['field']}): ${w['message']}',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
