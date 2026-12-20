import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/data_source_repository.dart';
import '../domain/data_source.dart';

class DataSourceEditorScreen extends StatefulWidget {
  const DataSourceEditorScreen({
    required this.repository,
    this.source,
    super.key,
  });

  final DataSourceRepository repository;
  final DataSource? source;

  @override
  State<DataSourceEditorScreen> createState() => _DataSourceEditorScreenState();
}

class _DataSourceEditorScreenState extends State<DataSourceEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _publisher = TextEditingController();
  final _description = TextEditingController();
  final _publicationYear = TextEditingController();
  final _url = TextEditingController();
  final _citation = TextEditingController();
  final _accessedOn = TextEditingController();
  final _licenseNote = TextEditingController();
  String _publisherType = 'other';
  String _sourceType = 'other';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final source = widget.source;
    if (source != null) {
      _code.text = source.sourceCode ?? '';
      _name.text = source.sourceName;
      _publisher.text = source.publisher ?? '';
      _description.text = source.description ?? '';
      _publicationYear.text = source.publicationYear?.toString() ?? '';
      _url.text = source.sourceUrl ?? '';
      _citation.text = source.citationText ?? '';
      _accessedOn.text = source.accessedOn ?? '';
      _licenseNote.text = source.licenseNote ?? '';
      _publisherType = source.publisherType;
      _sourceType = source.sourceType;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _publisher.dispose();
    _description.dispose();
    _publicationYear.dispose();
    _url.dispose();
    _citation.dispose();
    _accessedOn.dispose();
    _licenseNote.dispose();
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

    final source = widget.source;
    final payload = <String, Object?>{
      'source_code': optionalText(_code.text),
      'source_name': _name.text.trim(),
      'publisher': optionalText(_publisher.text),
      'publisher_type': _publisherType,
      'description': optionalText(_description.text),
      'source_type': _sourceType,
      'publication_year': int.tryParse(_publicationYear.text.trim()),
      'source_url': optionalText(_url.text),
      'citation_text': optionalText(_citation.text),
      'accessed_on': optionalText(_accessedOn.text),
      'license_note': optionalText(_licenseNote.text),
    };

    try {
      if (source == null) {
        await widget.repository.create(payload);
      } else {
        await widget.repository.update(source.dataSourceId, payload);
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
    final editing = widget.source != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing
              ? AdminStrings.dataSourceEdit(locale)
              : AdminStrings.dataSourceCreate(locale),
        ),
      ),
      body: Center(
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
                      TextFormField(
                        controller: _name,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceName(locale),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? AdminStrings.required(locale)
                            : null,
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _code,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceCode(locale),
                        ),
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _publisher,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourcePublisher(locale),
                        ),
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      DropdownButtonFormField<String>(
                        initialValue: _publisherType,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourcePublisherType(
                            locale,
                          ),
                        ),
                        items: DataSource.publisherTypes
                            .map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Text(
                                  AdminStrings.publisherTypeName(locale, type),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _publisherType = value);
                          }
                        },
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      DropdownButtonFormField<String>(
                        initialValue: _sourceType,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceType(locale),
                        ),
                        items: DataSource.sourceTypes
                            .map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Text(
                                  AdminStrings.sourceTypeName(locale, type),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _sourceType = value);
                          }
                        },
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _publicationYear,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourcePublicationYear(
                            locale,
                          ),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return null;
                          final year = int.tryParse(text);
                          if (year == null || year < 1900 || year > 2100) {
                            return AdminStrings.invalidPublicationYear(locale);
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _url,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceUrl(locale),
                        ),
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _accessedOn,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceAccessedOn(locale),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return null;
                          final parsed = DateTime.tryParse(text);
                          if (parsed == null ||
                              parsed.toIso8601String().substring(0, 10) !=
                                  text) {
                            return AdminStrings.invalidAccessedOn(locale);
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _description,
                        decoration: InputDecoration(
                          labelText: AdminStrings.description(locale),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _citation,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceCitation(locale),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: AdminTokens.spacingMd),
                      TextFormField(
                        controller: _licenseNote,
                        decoration: InputDecoration(
                          labelText: AdminStrings.dataSourceLicenseNote(locale),
                        ),
                        maxLines: 3,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AdminTokens.spacingMd),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: AdminTokens.spacingMd),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: Text(
                              locale == AdminLocale.ar ? 'إلغاء' : 'Cancel',
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Text(
                              _saving
                                  ? (locale == AdminLocale.ar
                                        ? 'جارٍ الحفظ...'
                                        : 'Saving...')
                                  : (locale == AdminLocale.ar ? 'حفظ' : 'Save'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
