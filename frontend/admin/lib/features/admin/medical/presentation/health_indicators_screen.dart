import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../config/localization/admin_strings.dart';
import '../../../../../config/theme/admin_tokens.dart';
import '../../../../../shared/widgets/admin/design_system.dart';
import '../../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/health_indicator_repository.dart';
import '../domain/health_indicator.dart';

class HealthIndicatorsScreen extends StatefulWidget {
  const HealthIndicatorsScreen({required this.repository, super.key});

  final HealthIndicatorRepository repository;

  @override
  State<HealthIndicatorsScreen> createState() => _HealthIndicatorsScreenState();
}

class _HealthIndicatorsScreenState extends State<HealthIndicatorsScreen> {
  final _searchController = TextEditingController();
  late Future<HealthIndicatorPage> _page;
  String _query = '';
  String? _typeFilter;
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void initState() {
    super.initState();
    _page = widget.repository.list();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _page = widget.repository.list();
    });
  }

  List<HealthIndicator> _applyFilters(List<HealthIndicator> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((item) {
      if (_typeFilter != null && item.indicatorType != _typeFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.nameAr.toLowerCase().contains(q) ||
          (item.nameEn?.toLowerCase().contains(q) ?? false) ||
          item.indicatorCode.toLowerCase().contains(q) ||
          item.indicatorType.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => a.indicatorCode.compareTo(b.indicatorCode),
        'type' => a.indicatorType.compareTo(b.indicatorType),
        _ => a.nameAr.compareTo(b.nameAr),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  Future<void> _openFilters(
    AdminLocale locale,
    List<HealthIndicator> allIndicators,
  ) async {
    final types = allIndicators.map((i) => i.indicatorType).toSet().toList()
      ..sort();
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
                selected: _typeFilter == null,
                onSelected: (_) {
                  setState(() => _typeFilter = null);
                  setDialogState(() {});
                },
              ),
              for (final type in types)
                ChoiceChip(
                  label: Text(type),
                  selected: _typeFilter == type,
                  onSelected: (_) {
                    setState(() => _typeFilter = type);
                    setDialogState(() {});
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _typeFilter = null);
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

  Future<void> _openEditor({HealthIndicator? indicator}) async {
    final saved = await context.push<bool>(
      indicator == null
          ? '/health-indicators/new'
          : '/health-indicators/edit',
      extra: indicator,
    );
    if (saved == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'health_indicators')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          const LibraryExportButton(section: 'health_indicators'),
          IconButton(
            tooltip: locale == AdminLocale.ar
                ? 'إضافة مؤشر صحي'
                : 'Create health indicator',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: FutureBuilder<HealthIndicatorPage>(
        future: _page,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allIndicators = snapshot.data!.indicators;
          final indicators = _applyFilters(allIndicators);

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
                        _typeFilter = null;
                      });
                    },
                    onFilters: () => _openFilters(locale, allIndicators),
                    sort: _sort,
                    sortOptions: [
                      SmartDataSortOption(
                        'name',
                        AdminStrings.dataSourceSortName(locale),
                      ),
                      SmartDataSortOption(
                        'code',
                        AdminStrings.dataSourceColumnCode(locale),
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
                    activeFilterCount: _typeFilter == null ? 0 : 1,
                    resultCountLabel: AdminStrings.dataSourceResultsCount(
                      locale,
                      indicators.length,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: indicators.isEmpty
                    ? Center(
                        child: Text(
                          locale == AdminLocale.ar
                              ? 'لا توجد مؤشرات صحية مطابقة.'
                              : 'No matching health indicators found.',
                        ),
                      )
                    : _buildResults(context, locale, indicators),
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
    List<HealthIndicator> indicators,
  ) {
    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          columns: [
            DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
            DataColumn(label: Text(AdminStrings.dataSourceColumnCode(locale))),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'النوع' : 'Type')),
            DataColumn(
              label: Text(locale == AdminLocale.ar ? 'نوع القيمة' : 'Value kind'),
            ),
          ],
          rows: indicators
              .map(
                (i) => DataRow(
                  onSelectChanged: (_) => _openEditor(indicator: i),
                  cells: [
                    DataCell(
                      Text(i.nameEn == null ? i.nameAr : '${i.nameAr} • ${i.nameEn}'),
                    ),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(i.indicatorCode),
                      ),
                    ),
                    DataCell(Text(i.indicatorType)),
                    DataCell(Text(i.valueKind)),
                  ],
                ),
              )
              .toList(),
        ),
      );
    }

    final large = _view == SmartDataView.largeCards;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = large
            ? (constraints.maxWidth >= 720 ? 2 : 1)
            : (constraints.maxWidth >= 980
                  ? 3
                  : constraints.maxWidth >= 600
                  ? 2
                  : 1);
        return GridView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: AdminTokens.spacingMd,
            vertical: AdminTokens.spacingXs,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: AdminTokens.spacingSm,
            mainAxisSpacing: AdminTokens.spacingSm,
            childAspectRatio: large ? 2.1 : 3.0,
          ),
          itemCount: indicators.length,
          itemBuilder: (context, index) {
            final indicator = indicators[index];
            return AdminSurfaceCard(
              onTap: () => _openEditor(indicator: indicator),
              padding: const EdgeInsets.all(AdminTokens.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    indicator.nameEn == null
                        ? indicator.nameAr
                        : '${indicator.nameAr} • ${indicator.nameEn}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${indicator.indicatorCode} • ${indicator.indicatorType} • ${indicator.valueKind}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
