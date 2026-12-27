import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../reference_data/data/data_release_repository.dart';
import '../../reference_data/domain/data_release.dart';

class DataReleaseCompareScreen extends StatefulWidget {
  const DataReleaseCompareScreen({required this.repository, super.key});

  final DataReleaseRepository repository;

  @override
  State<DataReleaseCompareScreen> createState() =>
      _DataReleaseCompareScreenState();
}

class _DataReleaseCompareScreenState extends State<DataReleaseCompareScreen> {
  late final Future<DataReleasePage> _releasesFuture;
  int? _baseId;
  int? _targetId;
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _releasesFuture = widget.repository.list(perPage: 100);
  }

  Future<void> _compare(AdminLocale locale) async {
    if (_baseId == null || _targetId == null || _baseId == _targetId) {
      setState(() => _error = AdminStrings.compareSelectDifferent(locale));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final data = await widget.repository.compare(
        baseReleaseId: _baseId!,
        targetReleaseId: _targetId!,
      );
      if (!mounted) return;
      setState(() => _result = data);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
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
        title: Text(AdminStrings.navLabel(locale, 'compare_releases')),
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
          final releases = snapshot.data!.releases;
          return ListView(
            padding: const EdgeInsets.all(AdminTokens.spacingLg),
            children: [
              AdminSurfaceCard(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: _baseId,
                      decoration: InputDecoration(
                        labelText: AdminStrings.compareBaseRelease(locale),
                      ),
                      items: releases
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.dataReleaseId,
                              child: Text(
                                '${r.sourceName} · ${r.versionLabel} (${AdminStrings.releaseStatusName(locale, r.releaseStatus)})',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _baseId = value),
                    ),
                    const SizedBox(height: AdminTokens.spacingSm),
                    DropdownButtonFormField<int>(
                      initialValue: _targetId,
                      decoration: InputDecoration(
                        labelText: AdminStrings.compareTargetRelease(locale),
                      ),
                      items: releases
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.dataReleaseId,
                              child: Text(
                                '${r.sourceName} · ${r.versionLabel} (${AdminStrings.releaseStatusName(locale, r.releaseStatus)})',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _targetId = value),
                    ),
                    const SizedBox(height: AdminTokens.spacingMd),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : () => _compare(locale),
                        icon: _loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.compare_arrows),
                        label: Text(AdminStrings.compareAction(locale)),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                Text(_error!, style: TextStyle(color: colorScheme.error)),
              ],
              if (_result != null) ...[
                const SizedBox(height: AdminTokens.spacingMd),
                _buildResult(context, locale, _result!),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildResult(
    BuildContext context,
    AdminLocale locale,
    Map<String, dynamic> data,
  ) {
    final summary = Map<String, dynamic>.from(data['summary'] as Map);
    final added = (summary['added'] as num).toInt();
    final modified = (summary['modified'] as num).toInt();
    final removed = (summary['removed'] as num).toInt();

    final foods = Map<String, dynamic>.from(data['food_items'] as Map);
    final criteria = Map<String, dynamic>.from(
      data['nutrient_criteria'] as Map,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AdminTokens.spacingMd,
          runSpacing: AdminTokens.spacingMd,
          children: [
            _SummaryCard(
              label: AdminStrings.compareAdded(locale),
              count: added,
              tone: AdminStatusTone.success,
            ),
            _SummaryCard(
              label: AdminStrings.compareModified(locale),
              count: modified,
              tone: AdminStatusTone.warning,
            ),
            _SummaryCard(
              label: AdminStrings.compareRemoved(locale),
              count: removed,
              tone: AdminStatusTone.error,
            ),
          ],
        ),
        const SizedBox(height: AdminTokens.spacingMd),
        if (added == 0 && modified == 0 && removed == 0)
          AdminSurfaceCard(
            padding: const EdgeInsets.all(AdminTokens.spacingMd),
            child: Text(AdminStrings.compareEmpty(locale)),
          )
        else ...[
          _DiffSectionCard(
            title: AdminStrings.navLabel(locale, 'food_items'),
            diff: foods,
            locale: locale,
          ),
          const SizedBox(height: AdminTokens.spacingSm),
          _DiffSectionCard(
            title: AdminStrings.navLabel(locale, 'criteria'),
            diff: criteria,
            locale: locale,
          ),
        ],
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.count,
    required this.tone,
  });

  final String label;
  final int count;
  final AdminStatusTone tone;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: AdminSurfaceCard(
        padding: const EdgeInsets.all(AdminTokens.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdminStatusBadge(
              label: label,
              icon: Icons.compare_arrows,
              tone: tone,
            ),
            const SizedBox(height: AdminTokens.spacingXs),
            Text('$count', style: Theme.of(context).textTheme.headlineMedium),
          ],
        ),
      ),
    );
  }
}

class _DiffSectionCard extends StatelessWidget {
  const _DiffSectionCard({
    required this.title,
    required this.diff,
    required this.locale,
  });

  final String title;
  final Map<String, dynamic> diff;
  final AdminLocale locale;

  @override
  Widget build(BuildContext context) {
    final added = List<String>.from(diff['added'] as List);
    final removed = List<String>.from(diff['removed'] as List);
    final modified = (diff['modified'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (added.isEmpty && removed.isEmpty && modified.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return AdminSurfaceCard(
      padding: const EdgeInsets.all(AdminTokens.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (added.isNotEmpty) ...[
            const SizedBox(height: AdminTokens.spacingSm),
            Text(
              '${AdminStrings.compareAdded(locale)}: ${added.join(', ')}',
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (removed.isNotEmpty) ...[
            const SizedBox(height: AdminTokens.spacingSm),
            Text(
              '${AdminStrings.compareRemoved(locale)}: ${removed.join(', ')}',
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (modified.isNotEmpty) ...[
            const SizedBox(height: AdminTokens.spacingSm),
            Text(
              AdminStrings.compareModified(locale),
              style: theme.textTheme.labelLarge,
            ),
            for (final entry in modified) ...[
              const SizedBox(height: 4),
              Text(
                '${entry['key']}: '
                '${(entry['changes'] as List).map((c) {
                  final m = Map<String, dynamic>.from(c as Map);
                  return '${m['field']} (${m['before'] ?? '—'} → ${m['after'] ?? '—'})';
                }).join(', ')}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
