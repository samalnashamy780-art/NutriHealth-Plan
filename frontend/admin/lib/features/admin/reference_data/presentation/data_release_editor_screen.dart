import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/data_release_repository.dart';
import '../data/data_source_repository.dart';
import '../domain/data_release.dart';
import '../domain/data_source.dart';

class DataReleaseEditorScreen extends StatefulWidget {
  const DataReleaseEditorScreen({
    required this.repository,
    required this.sourceRepository,
    this.release,
    super.key,
  });

  final DataReleaseRepository repository;
  final DataSourceRepository sourceRepository;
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
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sources = widget.sourceRepository.listAll();
    final release = widget.release;
    if (release != null) {
      _version.text = release.versionLabel;
      _releaseDate.text = release.releaseDate ?? '';
      _notes.text = release.notes ?? '';
      _sourceId = release.dataSourceId;
    }
  }

  @override
  void dispose() {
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
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final release = widget.release;
    final editable = release == null || release.isDraft;

    return Scaffold(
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
                                  : (value) =>
                                        setState(() => _sourceId = value),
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
    );
  }
}
