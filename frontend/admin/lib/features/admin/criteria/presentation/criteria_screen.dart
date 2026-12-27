import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../../criteria/data/criteria_repository.dart';
import '../domain/indicator_criterion.dart';
import '../domain/nutrient_criterion.dart';

class CriteriaScreen extends StatefulWidget {
  const CriteriaScreen({required this.repository, super.key});

  final CriteriaRepository repository;

  @override
  State<CriteriaScreen> createState() => _CriteriaScreenState();
}

class _CriteriaScreenState extends State<CriteriaScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabs;
  late Future<List<NutrientCriterion>> _nutrientCriteria;
  late Future<List<IndicatorCriterion>> _indicatorCriteria;
  String _query = '';
  String? _statusFilter;
  String _sort = 'code';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(_onTabChanged);
    _reload();
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  void _reload() {
    _nutrientCriteria = widget.repository.listNutrient();
    _indicatorCriteria = widget.repository.listIndicator();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  List<NutrientCriterion> _filterNutrients(List<NutrientCriterion> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((c) {
      if (_statusFilter != null && c.reviewStatus != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return c.criterionCode.toLowerCase().contains(q) ||
          c.nutrientCode.toLowerCase().contains(q) ||
          c.nutrientNameAr.toLowerCase().contains(q) ||
          c.releaseVersion.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'status' => a.reviewStatus.compareTo(b.reviewStatus),
        _ => a.criterionCode.compareTo(b.criterionCode),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  List<IndicatorCriterion> _filterIndicators(List<IndicatorCriterion> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((c) {
      if (_statusFilter != null && c.reviewStatus != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return c.criterionCode.toLowerCase().contains(q) ||
          c.indicatorCode.toLowerCase().contains(q) ||
          (c.healthConditionNameAr?.toLowerCase().contains(q) ?? false) ||
          c.releaseVersion.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'status' => a.reviewStatus.compareTo(b.reviewStatus),
        _ => a.criterionCode.compareTo(b.criterionCode),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  Future<void> _openFilters(AdminLocale locale) async {
    const statuses = ['draft', 'in_review', 'approved', 'rejected'];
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
                selected: _statusFilter == null,
                onSelected: (_) {
                  setState(() => _statusFilter = null);
                  setDialogState(() {});
                },
              ),
              for (final status in statuses)
                ChoiceChip(
                  label: Text(AdminStrings.releaseStatusName(locale, status)),
                  selected: _statusFilter == status,
                  onSelected: (_) {
                    setState(() => _statusFilter = status);
                    setDialogState(() {});
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _statusFilter = null);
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

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.criteria(locale)),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: () => setState(_reload),
            icon: const Icon(Icons.refresh),
          ),
          LibraryExportButton(
            section:
                _tabs.index == 0 ? 'nutrient_criteria' : 'indicator_criteria',
          ),
          IconButton(
            tooltip: AdminStrings.criteriaCreate(
              locale,
              _tabs.index == 0 ? 'nutrient' : 'indicator',
            ),
            onPressed: () async {
              final saved = await context.push<bool>(
                _tabs.index == 0
                    ? '/criteria/nutrient/new'
                    : '/criteria/indicator/new',
              );
              if (saved == true && mounted) {
                setState(_reload);
              }
            },
            icon: const Icon(Icons.add),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: AdminStrings.criteriaKind(locale, 'nutrient')),
            Tab(text: AdminStrings.criteriaKind(locale, 'indicator')),
          ],
        ),
      ),
      body: Column(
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
                    _statusFilter = null;
                  });
                },
                onFilters: () => _openFilters(locale),
                sort: _sort,
                sortOptions: [
                  SmartDataSortOption(
                    'code',
                    AdminStrings.dataSourceColumnCode(locale),
                  ),
                  SmartDataSortOption(
                    'status',
                    AdminStrings.commonStatus(locale),
                  ),
                ],
                onSortChanged: (v) => setState(() => _sort = v),
                descending: _descending,
                onDirectionChanged: () =>
                    setState(() => _descending = !_descending),
                view: _view,
                onViewChanged: (v) => setState(() => _view = v),
                activeFilterCount: _statusFilter == null ? 0 : 1,
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_nutrientTab(locale), _indicatorTab(locale)],
            ),
          ),
        ],
      ),
    );
  }

  AdminStatusTone _tone(String status) {
    return switch (status) {
      'approved' => AdminStatusTone.success,
      'in_review' => AdminStatusTone.warning,
      'rejected' => AdminStatusTone.error,
      _ => AdminStatusTone.neutral,
    };
  }

  Widget _nutrientTab(AdminLocale locale) {
    return FutureBuilder<List<NutrientCriterion>>(
      future: _nutrientCriteria,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorView(snapshot.error!);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final criteria = _filterNutrients(snapshot.data!);
        if (criteria.isEmpty) {
          return Center(
            child: Text(AdminStrings.criteriaLabel(locale, 'no_criteria')),
          );
        }
        if (_view == SmartDataView.table) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 40,
              columns: [
                DataColumn(
                  label: Text(AdminStrings.dataSourceColumnCode(locale)),
                ),
                DataColumn(
                  label: Text(AdminStrings.criteriaLabel(locale, 'nutrient')),
                ),
                DataColumn(label: Text(AdminStrings.commonStatus(locale))),
              ],
              rows: criteria
                  .map(
                    (c) => DataRow(
                      onSelectChanged: (_) async {
                        final saved = await context.push<bool>(
                          '/criteria/nutrient/${c.nutrientCriterionId}/edit',
                        );
                        if (saved == true && mounted) setState(_reload);
                      },
                      cells: [
                        DataCell(
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(c.criterionCode),
                          ),
                        ),
                        DataCell(Text('${c.nutrientNameAr} (${c.nutrientCode})')),
                        DataCell(
                          AdminStatusBadge(
                            label: AdminStrings.releaseStatusName(
                              locale,
                              c.reviewStatus,
                            ),
                            icon: c.isEditable
                                ? Icons.edit_note_outlined
                                : Icons.lock_outline,
                            tone: _tone(c.reviewStatus),
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: AdminTokens.spacingMd),
          itemCount: criteria.length,
          itemBuilder: (context, index) {
            final criterion = criteria[index];
            final value = criterion.upperLimitValue != null
                ? 'UL ${criterion.upperLimitValue}'
                : criterion.targetValue?.toString() ??
                      criterion.valueMin?.toString() ??
                      criterion.valueMax?.toString() ??
                      '';
            return Padding(
              padding: const EdgeInsets.only(bottom: AdminTokens.spacingXs),
              child: AdminSurfaceCard(
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/criteria/nutrient/${criterion.nutrientCriterionId}/edit',
                  );
                  if (saved == true && mounted) {
                    setState(_reload);
                  }
                },
                padding: const EdgeInsets.all(AdminTokens.spacingSm),
                child: Row(
                  children: [
                    Icon(
                      criterion.isEditable
                          ? Icons.edit_note_outlined
                          : Icons.lock_outline,
                    ),
                    const SizedBox(width: AdminTokens.spacingSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${criterion.criterionCode} • ${criterion.nutrientCode}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            '${criterion.nutrientNameAr} • $value ${criterion.unitSymbol ?? ''} • ${criterion.releaseVersion}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AdminStatusBadge(
                      label: AdminStrings.releaseStatusName(
                        locale,
                        criterion.reviewStatus,
                      ),
                      icon: Icons.rule_outlined,
                      tone: _tone(criterion.reviewStatus),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _indicatorTab(AdminLocale locale) {
    return FutureBuilder<List<IndicatorCriterion>>(
      future: _indicatorCriteria,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorView(snapshot.error!);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final criteria = _filterIndicators(snapshot.data!);
        if (criteria.isEmpty) {
          return Center(
            child: Text(AdminStrings.criteriaLabel(locale, 'no_criteria')),
          );
        }
        if (_view == SmartDataView.table) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 40,
              columns: [
                DataColumn(
                  label: Text(AdminStrings.dataSourceColumnCode(locale)),
                ),
                DataColumn(
                  label: Text(AdminStrings.criteriaLabel(locale, 'indicator')),
                ),
                DataColumn(label: Text(AdminStrings.commonStatus(locale))),
              ],
              rows: criteria
                  .map(
                    (c) => DataRow(
                      onSelectChanged: (_) async {
                        final saved = await context.push<bool>(
                          '/criteria/indicator/${c.indicatorCriterionId}/edit',
                        );
                        if (saved == true && mounted) setState(_reload);
                      },
                      cells: [
                        DataCell(
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(c.criterionCode),
                          ),
                        ),
                        DataCell(Text(c.indicatorCode)),
                        DataCell(
                          AdminStatusBadge(
                            label: AdminStrings.releaseStatusName(
                              locale,
                              c.reviewStatus,
                            ),
                            icon: c.isEditable
                                ? Icons.edit_note_outlined
                                : Icons.lock_outline,
                            tone: _tone(c.reviewStatus),
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: AdminTokens.spacingMd),
          itemCount: criteria.length,
          itemBuilder: (context, index) {
            final criterion = criteria[index];
            final value = criterion.valueKind == 'text'
                ? criterion.expectedText ?? ''
                : '${criterion.valueMin ?? ''} – ${criterion.valueMax ?? ''}';
            final subtitle = [
              if (criterion.healthConditionNameAr != null)
                criterion.healthConditionNameAr!,
              if (criterion.healthConditionNameAr == null &&
                  criterion.diseaseStageCode != null)
                criterion.diseaseStageCode!,
              value,
              criterion.releaseVersion,
            ].join(' • ');
            return Padding(
              padding: const EdgeInsets.only(bottom: AdminTokens.spacingXs),
              child: AdminSurfaceCard(
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/criteria/indicator/${criterion.indicatorCriterionId}/edit',
                  );
                  if (saved == true && mounted) {
                    setState(_reload);
                  }
                },
                padding: const EdgeInsets.all(AdminTokens.spacingSm),
                child: Row(
                  children: [
                    Icon(
                      criterion.isEditable
                          ? Icons.edit_note_outlined
                          : Icons.lock_outline,
                    ),
                    const SizedBox(width: AdminTokens.spacingSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${criterion.criterionCode} • ${criterion.indicatorCode}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AdminStatusBadge(
                      label: AdminStrings.releaseStatusName(
                        locale,
                        criterion.reviewStatus,
                      ),
                      icon: Icons.rule_outlined,
                      tone: _tone(criterion.reviewStatus),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _errorView(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error.toString(), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => setState(_reload),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
