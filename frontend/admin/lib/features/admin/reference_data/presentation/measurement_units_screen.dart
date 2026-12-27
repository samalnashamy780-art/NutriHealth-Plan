import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/measurement_unit_repository.dart';
import '../domain/measurement_unit.dart';
import 'measurement_units_cubit.dart';

class MeasurementUnitsScreen extends StatefulWidget {
  const MeasurementUnitsScreen({required this.repository, super.key});

  final MeasurementUnitRepository repository;

  @override
  State<MeasurementUnitsScreen> createState() => _MeasurementUnitsScreenState();
}

class _MeasurementUnitsScreenState extends State<MeasurementUnitsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _dimensionFilter;
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor(
    BuildContext context, {
    MeasurementUnit? unit,
  }) async {
    final saved = await context.push<bool>(
      unit == null ? '/measurement-units/new' : '/measurement-units/edit',
      extra: unit,
    );
    if (saved == true && context.mounted) {
      await context.read<MeasurementUnitsCubit>().load();
    }
  }

  Future<void> _openImport(BuildContext context) async {
    await context.push<void>('/measurement-units/import');
    if (context.mounted) {
      await context.read<MeasurementUnitsCubit>().load();
    }
  }

  List<MeasurementUnit> _applyFilters(List<MeasurementUnit> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((u) {
      if (_dimensionFilter != null && u.dimension != _dimensionFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return u.nameAr.toLowerCase().contains(q) ||
          u.unitCode.toLowerCase().contains(q) ||
          u.symbol.toLowerCase().contains(q) ||
          u.dimension.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => a.unitCode.compareTo(b.unitCode),
        'dimension' => a.dimension.compareTo(b.dimension),
        _ => a.nameAr.compareTo(b.nameAr),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  Future<void> _openFilters(
    AdminLocale locale,
    List<MeasurementUnit> allUnits,
  ) async {
    final dimensions =
        allUnits.map((u) => u.dimension).toSet().toList()..sort();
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
                selected: _dimensionFilter == null,
                onSelected: (_) {
                  setState(() => _dimensionFilter = null);
                  setDialogState(() {});
                },
              ),
              for (final dim in dimensions)
                ChoiceChip(
                  label: Text(dim),
                  selected: _dimensionFilter == dim,
                  onSelected: (_) {
                    setState(() => _dimensionFilter = dim);
                    setDialogState(() {});
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _dimensionFilter = null);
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

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return BlocProvider(
      create: (_) =>
          MeasurementUnitsCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(AdminStrings.navLabel(locale, 'measurement_units')),
            actions: [
              IconButton(
                tooltip: AdminStrings.refresh(locale),
                onPressed: () => context.read<MeasurementUnitsCubit>().load(),
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                tooltip: locale == AdminLocale.ar
                    ? 'استيراد CSV'
                    : 'Import CSV',
                onPressed: () => _openImport(context),
                icon: const Icon(Icons.upload_file),
              ),
              const LibraryExportButton(section: 'measurement_units'),
              IconButton(
                tooltip: locale == AdminLocale.ar ? 'إضافة وحدة' : 'Create',
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: BlocBuilder<MeasurementUnitsCubit, MeasurementUnitsState>(
            builder: (context, state) {
              if (state.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.error != null) {
                return Center(child: Text(state.error!));
              }
              final units = _applyFilters(state.units);
              final activeFilters = _dimensionFilter == null ? 0 : 1;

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
                            _dimensionFilter = null;
                          });
                        },
                        onFilters: () => _openFilters(locale, state.units),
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
                            'dimension',
                            locale == AdminLocale.ar ? 'البُعد' : 'Dimension',
                          ),
                        ],
                        onSortChanged: (v) => setState(() => _sort = v),
                        descending: _descending,
                        onDirectionChanged: () =>
                            setState(() => _descending = !_descending),
                        view: _view,
                        onViewChanged: (v) => setState(() => _view = v),
                        activeFilterCount: activeFilters,
                        resultCountLabel: AdminStrings.dataSourceResultsCount(
                          locale,
                          units.length,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: units.isEmpty
                        ? Center(
                            child: Text(
                              locale == AdminLocale.ar
                                  ? 'لا توجد وحدات قياس.'
                                  : 'No measurement units',
                            ),
                          )
                        : _buildResults(context, locale, units),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    List<MeasurementUnit> units,
  ) {
    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          columns: [
            DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
            DataColumn(label: Text(AdminStrings.dataSourceColumnCode(locale))),
            DataColumn(
              label: Text(locale == AdminLocale.ar ? 'البُعد' : 'Dimension'),
            ),
            DataColumn(
              label: Text(locale == AdminLocale.ar ? 'الرمز المختصر' : 'Symbol'),
            ),
          ],
          rows: units
              .map(
                (unit) => DataRow(
                  onSelectChanged: (_) => _openEditor(context, unit: unit),
                  cells: [
                    DataCell(Text(unit.nameAr)),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(unit.unitCode),
                      ),
                    ),
                    DataCell(Text(unit.dimension)),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(unit.symbol),
                      ),
                    ),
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
            childAspectRatio: large ? 2.2 : 3.1,
          ),
          itemCount: units.length,
          itemBuilder: (context, index) {
            final unit = units[index];
            return AdminSurfaceCard(
              onTap: () => _openEditor(context, unit: unit),
              padding: const EdgeInsets.all(AdminTokens.spacingSm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          unit.nameAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${unit.unitCode} • ${unit.dimension}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AdminTokens.spacingXs),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(unit.symbol),
                    ),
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
