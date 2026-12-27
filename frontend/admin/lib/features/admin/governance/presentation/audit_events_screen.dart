import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/audit_event_repository.dart';
import '../domain/audit_event.dart';

class AuditEventsScreen extends StatefulWidget {
  const AuditEventsScreen({required this.repository, super.key});

  final AuditEventRepository repository;

  @override
  State<AuditEventsScreen> createState() => _AuditEventsScreenState();
}

class _AuditEventsScreenState extends State<AuditEventsScreen> {
  final _searchController = TextEditingController();
  late Future<AuditEventPage> _events;
  String _query = '';
  String? _eventTypeFilter;
  String _sort = 'date';
  bool _descending = true;
  SmartDataView _view = SmartDataView.compactCards;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _events = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<AuditEventPage> _load() {
    return widget.repository.list(eventType: _eventTypeFilter, perPage: 50);
  }

  void _reload() {
    setState(() {
      _events = _load();
    });
  }

  List<AuditEvent> _applyLocalFilters(List<AuditEvent> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((e) {
      if (q.isEmpty) return true;
      return e.eventType.toLowerCase().contains(q) ||
          (e.actorName?.toLowerCase().contains(q) ?? false) ||
          (e.actorEmail?.toLowerCase().contains(q) ?? false) ||
          (e.comments?.toLowerCase().contains(q) ?? false) ||
          (e.reviewDecision?.toLowerCase().contains(q) ?? false);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'type' => a.eventType.compareTo(b.eventType),
        _ => a.eventAt.compareTo(b.eventAt),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  Future<void> _openFilters(AdminLocale locale) async {
    const types = ['import', 'change', 'review', 'publish', 'archive'];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AdminStrings.toolbarFilters(locale)),
          content: Wrap(
            spacing: AdminTokens.spacingXs,
            runSpacing: AdminTokens.spacingXs,
            children: [
              ChoiceChip(
                label: Text(AdminStrings.filterAll(locale)),
                selected: _eventTypeFilter == null,
                onSelected: (_) {
                  setState(() {
                    _eventTypeFilter = null;
                    _events = _load();
                  });
                  setDialogState(() {});
                },
              ),
              for (final type in types)
                ChoiceChip(
                  label: Text(type),
                  selected: _eventTypeFilter == type,
                  onSelected: (_) {
                    setState(() {
                      _eventTypeFilter = type;
                      _events = _load();
                    });
                    setDialogState(() {});
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _eventTypeFilter = null;
                  _events = _load();
                });
                Navigator.of(dialogContext).pop();
              },
              child: Text(AdminStrings.filterClear(locale)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AdminStrings.filterDone(locale)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(AdminLocale locale, String format) async {
    setState(() => _exporting = true);
    try {
      final exported = await widget.repository.export(
        format: format,
        eventType: _eventTypeFilter,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            '${AdminStrings.auditExportTitle(locale)} (${format.toUpperCase()})',
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(exported),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(dialogContext);
                await Clipboard.setData(ClipboardData(text: exported));
                if (!mounted) return;
                navigator.pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(AdminStrings.auditExportCopied(locale)),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'audit_events')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            enabled: !_exporting,
            tooltip: AdminStrings.auditExport(locale),
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            onSelected: (format) => _export(locale, format),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'json', child: Text('JSON')),
              PopupMenuItem(value: 'csv', child: Text('CSV')),
            ],
          ),
        ],
      ),
      body: FutureBuilder<AuditEventPage>(
        future: _events,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: AdminSurfaceCard(child: Text(snapshot.error.toString())),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final events = _applyLocalFilters(snapshot.data!.events);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AdminTokens.spacingMd,
                  AdminTokens.spacingSm,
                  AdminTokens.spacingMd,
                  AdminTokens.spacingXs,
                ),
                child: AdminSurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AdminTokens.spacingSm,
                    vertical: 6,
                  ),
                  child: SmartDataToolbar(
                    searchController: _searchController,
                    onSearch: (v) => setState(() => _query = v),
                    onClear: () {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _eventTypeFilter = null;
                        _events = _load();
                      });
                    },
                    onFilters: () => _openFilters(locale),
                    sort: _sort,
                    sortOptions: [
                      SmartDataSortOption(
                        'date',
                        locale == AdminLocale.ar ? 'التاريخ' : 'Date',
                      ),
                      SmartDataSortOption(
                        'type',
                        locale == AdminLocale.ar ? 'النوع' : 'Type',
                      ),
                    ],
                    onSortChanged: (v) => setState(() => _sort = v),
                    descending: _descending,
                    onDirectionChanged: () =>
                        setState(() => _descending = !_descending),
                    view: _view,
                    onViewChanged: (v) => setState(() => _view = v),
                    activeFilterCount: _eventTypeFilter == null ? 0 : 1,
                    resultCountLabel: AdminStrings.dataSourceResultsCount(
                      locale,
                      events.length,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: events.isEmpty
                    ? Center(child: Text(AdminStrings.auditNoEvents(locale)))
                    : _buildResults(context, locale, events),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    List<AuditEvent> events,
  ) {
    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          columns: [
            DataColumn(label: Text(locale == AdminLocale.ar ? 'العملية' : 'Event')),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'الفاعل' : 'Actor')),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'التاريخ' : 'Date')),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'التعليق' : 'Comments')),
          ],
          rows: events.map((event) {
            final actor =
                event.actorName ?? event.actorEmail ?? '${event.actorUserId}';
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    '${event.eventType}${event.reviewDecision == null ? '' : ' • ${event.reviewDecision}'}',
                  ),
                ),
                DataCell(Text(actor)),
                DataCell(
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(event.eventAt),
                  ),
                ),
                DataCell(Text(event.comments ?? '—')),
              ],
            );
          }).toList(),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AdminTokens.spacingMd),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: AdminTokens.spacingXs),
      itemBuilder: (context, index) {
        final event = events[index];
        final actor =
            event.actorName ?? event.actorEmail ?? '${event.actorUserId}';
        return AdminSurfaceCard(
          padding: const EdgeInsets.all(AdminTokens.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${event.eventType}${event.reviewDecision == null ? '' : ' • ${event.reviewDecision}'}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if (event.dataReleaseId != null)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        locale == AdminLocale.ar
                            ? 'إصدار ${event.dataReleaseId}'
                            : 'Release ${event.dataReleaseId}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '$actor • ${event.eventAt}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (event.comments != null && event.comments!.isNotEmpty) ...[
                const SizedBox(height: AdminTokens.spacingXs),
                Text(event.comments!),
              ],
            ],
          ),
        );
      },
    );
  }
}
