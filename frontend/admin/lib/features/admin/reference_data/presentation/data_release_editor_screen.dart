import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../core/session/session_ports.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../data/data_release_repository.dart';
import '../data/data_source_repository.dart';
import '../domain/data_release.dart';
import '../domain/data_source.dart';

class DataReleaseEditorScreen extends StatefulWidget {
  const DataReleaseEditorScreen({
    required this.repository,
    required this.sourceRepository,
    this.sessionStore,
    this.release,
    super.key,
  });

  final DataReleaseRepository repository;
  final DataSourceRepository sourceRepository;
  final SessionStore? sessionStore;
  final DataRelease? release;

  @override
  State<DataReleaseEditorScreen> createState() =>
      _DataReleaseEditorScreenState();
}

class _DataReleaseEditorScreenState extends State<DataReleaseEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _version = TextEditingController();
  final _releaseDate = TextEditingController();
  final _notes = TextEditingController();
  late final Future<List<DataSource>> _sources;
  int? _sourceId;
  bool _dirty = false;
  bool _saving = false;
  String? _error;
  Future<String?>? _roleFuture;
  Future<Map<String, dynamic>>? _validationFuture;

  void _markDirty() {
    if (!_dirty) {
      setState(() => _dirty = true);
    }
  }

  @override
  void initState() {
    super.initState();
    _sources = widget.sourceRepository.listAll();
    _roleFuture = widget.sessionStore?.readRole();
    final release = widget.release;
    if (release != null) {
      _validationFuture = widget.repository.validation(release.dataReleaseId);
    }
    if (release != null) {
      _version.text = release.versionLabel;
      _releaseDate.text = release.releaseDate ?? '';
      _notes.text = release.notes ?? '';
      _sourceId = release.dataSourceId;
    }
    _version.addListener(_markDirty);
    _releaseDate.addListener(_markDirty);
    _notes.addListener(_markDirty);
  }

  @override
  void dispose() {
    _version.removeListener(_markDirty);
    _releaseDate.removeListener(_markDirty);
    _notes.removeListener(_markDirty);
    _version.dispose();
    _releaseDate.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    String? optionalText(String value) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final release = widget.release;
    final payload = <String, Object?>{
      if (release == null) 'data_source_id': _sourceId,
      'version_label': _version.text.trim(),
      'release_date': optionalText(_releaseDate.text),
      'notes': optionalText(_notes.text),
    };

    try {
      if (release == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(release.dataReleaseId, payload);
      }
      if (!mounted) return;
      _dirty = false;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmAndRunAction({
    required AdminLocale locale,
    required String actionKey,
    required Future<DataRelease> Function() action,
    bool destructive = false,
  }) async {
    final confirmed = await confirmSensitiveAction(
      context,
      locale: locale,
      title: AdminStrings.governanceConfirmTitle(locale, actionKey),
      body: AdminStrings.governanceConfirmBody(locale, actionKey),
      confirmLabel: AdminStrings.governanceActionLabel(locale, actionKey),
      destructive: destructive,
    );
    if (!confirmed || !mounted) return;
    await _runAction(action);
  }

  Future<void> _runAction(Future<DataRelease> Function() action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      _dirty = false;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _review(String role) async {
    final decision = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Review decision'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'approved'),
            child: const Text('Approve'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'rejected'),
            child: const Text('Reject'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'needs_changes'),
            child: const Text('Needs changes'),
          ),
        ],
      ),
    );
    if (decision == null || !mounted) return;

    final commentsController = TextEditingController();
    final comments = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review comments'),
        content: TextField(
          controller: commentsController,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Comments'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, commentsController.text),
            child: const Text('Record'),
          ),
        ],
      ),
    );
    commentsController.dispose();
    if (comments == null || comments.trim().length < 3) return;
    await _runAction(
      () => widget.repository.review(
        dataReleaseId: widget.release!.dataReleaseId,
        decision: decision,
        comments: comments.trim(),
      ),
    );
  }

  Widget _governanceActions(DataRelease release, AdminLocale locale) {
    if (_roleFuture == null) return const SizedBox.shrink();
    return FutureBuilder<String?>(
      future: _roleFuture,
      builder: (context, snapshot) {
        final role = snapshot.data;
        if (role == null) return const SizedBox.shrink();
        final isEditor = role == 'data_editor' || role == 'administrator';
        final isReviewer = role == 'reviewer' || role == 'administrator';

        final actions = <Widget>[
          if (release.isDraft && isEditor)
            FilledButton(
              onPressed: _saving
                  ? null
                  : () => _confirmAndRunAction(
                      locale: locale,
                      actionKey: 'submit',
                      action: () =>
                          widget.repository.submit(release.dataReleaseId),
                    ),
              child: Text(AdminStrings.governanceActionLabel(locale, 'submit')),
            ),
          if (release.releaseStatus == 'rejected' && isEditor)
            FilledButton(
              onPressed: _saving
                  ? null
                  : () => _confirmAndRunAction(
                      locale: locale,
                      actionKey: 'return_to_draft',
                      action: () => widget.repository.returnToDraft(
                        release.dataReleaseId,
                      ),
                    ),
              child: Text(
                AdminStrings.governanceActionLabel(locale, 'return_to_draft'),
              ),
            ),
          if (release.releaseStatus == 'in_review' && isReviewer)
            FilledButton(
              onPressed: _saving ? null : () => _review(role),
              child: Text(AdminStrings.governanceActionLabel(locale, 'review')),
            ),
          if (release.releaseStatus == 'approved' && isReviewer)
            FilledButton(
              onPressed: _saving
                  ? null
                  : () => _confirmAndRunAction(
                      locale: locale,
                      actionKey: 'publish',
                      destructive: true,
                      action: () =>
                          widget.repository.publish(release.dataReleaseId),
                    ),
              child: Text(
                AdminStrings.governanceActionLabel(locale, 'publish'),
              ),
            ),
          if (release.releaseStatus == 'published' && role == 'administrator')
            FilledButton(
              onPressed: _saving
                  ? null
                  : () => _confirmAndRunAction(
                      locale: locale,
                      actionKey: 'archive',
                      destructive: true,
                      action: () =>
                          widget.repository.archive(release.dataReleaseId),
                    ),
              child: Text(
                AdminStrings.governanceActionLabel(locale, 'archive'),
              ),
            ),
        ];
        if (actions.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AdminTokens.spacingMd),
            ...actions,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final release = widget.release;
    final editable = release == null || release.isDraft;

    return UnsavedChangesPopScope(
      hasUnsavedChanges: editable && _dirty,
      isBusy: _saving,
      child: Scaffold(
      appBar: AppBar(
        title: Text(
          release == null
              ? AdminStrings.dataReleaseCreate(locale)
              : AdminStrings.dataReleaseEdit(locale),
        ),
      ),
      body: FutureBuilder<List<DataSource>>(
        future: _sources,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                child: AdminSurfaceCard(child: Text(snapshot.error.toString())),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final sources = snapshot.data!;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AdminTokens.spacingLg),
                  children: [
                    AdminSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!editable) ...[
                            Text(
                              AdminStrings.onlyDraftReleaseEditable(locale),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            const SizedBox(height: AdminTokens.spacingMd),
                          ],
                          if (release == null)
                            DropdownButtonFormField<int>(
                              initialValue: _sourceId,
                              decoration: InputDecoration(
                                labelText: AdminStrings.dataReleaseSource(
                                  locale,
                                ),
                              ),
                              items: sources
                                  .map(
                                    (source) => DropdownMenuItem(
                                      value: source.dataSourceId,
                                      child: Text(
                                        '${source.sourceName}'
                                        '${source.sourceCode == null ? '' : ' (${source.sourceCode})'}',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: sources.isEmpty
                                  ? null
                                  : (value) => setState(() {
                                        _sourceId = value;
                                        _dirty = true;
                                      }),
                              validator: (value) => value == null
                                  ? AdminStrings.required(locale)
                                  : null,
                            )
                          else
                            InputDecorator(
                              decoration: InputDecoration(
                                labelText: AdminStrings.dataReleaseSource(
                                  locale,
                                ),
                              ),
                              child: Text(
                                '${release.sourceName}'
                                '${release.sourceCode == null ? '' : ' (${release.sourceCode})'}',
                              ),
                            ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          TextFormField(
                            controller: _version,
                            readOnly: !editable,
                            decoration: InputDecoration(
                              labelText: AdminStrings.dataReleaseVersion(
                                locale,
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? AdminStrings.required(locale)
                                : null,
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          TextFormField(
                            controller: _releaseDate,
                            readOnly: !editable,
                            decoration: InputDecoration(
                              labelText: AdminStrings.dataReleaseDate(locale),
                            ),
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (text.isEmpty) return null;
                              final date = DateTime.tryParse(text);
                              if (date == null ||
                                  date.toIso8601String().substring(0, 10) !=
                                      text) {
                                return AdminStrings.invalidReleaseDate(locale);
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          TextFormField(
                            controller: _notes,
                            readOnly: !editable,
                            decoration: InputDecoration(
                              labelText: AdminStrings.dataReleaseNotes(locale),
                            ),
                            maxLines: 4,
                          ),
                          const SizedBox(height: AdminTokens.spacingMd),
                          InputDecorator(
                            decoration: InputDecoration(
                              labelText: AdminStrings.allReleaseStatuses(
                                locale,
                              ),
                            ),
                            child: Text(
                              AdminStrings.releaseStatusName(
                                locale,
                                release?.releaseStatus ?? 'draft',
                              ),
                            ),
                          ),
                          if (_validationFuture != null)
                            FutureBuilder<Map<String, dynamic>>(
                              future: _validationFuture,
                              builder: (context, snapshot) {
                                if (snapshot.hasError) {
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      top: AdminTokens.spacingMd,
                                    ),
                                    child: Text(
                                      snapshot.error.toString(),
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
                                      ),
                                    ),
                                  );
                                }
                                if (!snapshot.hasData) {
                                  return const Padding(
                                    padding: EdgeInsets.only(
                                      top: AdminTokens.spacingMd,
                                    ),
                                    child: LinearProgressIndicator(),
                                  );
                                }
                                final submission =
                                    snapshot.data!['submission'] as Map;
                                final blockers =
                                    (submission['blockers'] as List)
                                        .cast<Map>();
                                if (blockers.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    top: AdminTokens.spacingMd,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: blockers
                                        .map(
                                          (blocker) => Text(
                                            blocker['message'] as String,
                                            style: TextStyle(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.error,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                );
                              },
                            ),
                          if (release == null && sources.isEmpty) ...[
                            const SizedBox(height: AdminTokens.spacingMd),
                            Text(AdminStrings.noDataSources(locale)),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: AdminTokens.spacingMd),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          if (editable) ...[
                            const SizedBox(height: AdminTokens.spacingMd),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () async {
                                          if (_dirty &&
                                              !await confirmDiscardChanges(
                                                context,
                                                locale,
                                              )) {
                                            return;
                                          }
                                          if (context.mounted) {
                                            Navigator.of(context).pop();
                                          }
                                        },
                                  child: Text(
                                    AdminStrings.cancel(locale),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                FilledButton(
                                  onPressed:
                                      _saving ||
                                          (release == null && sources.isEmpty)
                                      ? null
                                      : _save,
                                  child: Text(
                                    _saving
                                        ? (locale == AdminLocale.ar
                                              ? 'جارٍ الحفظ...'
                                              : 'Saving...')
                                        : (locale == AdminLocale.ar
                                              ? 'حفظ المسودة'
                                              : 'Save draft'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (release != null)
                            _governanceActions(release, locale),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
    );
  }
}
