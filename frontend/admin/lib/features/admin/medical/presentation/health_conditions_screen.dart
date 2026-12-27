import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/health_condition_repository.dart';
import '../domain/health_condition.dart';

class HealthConditionsScreen extends StatefulWidget {
  const HealthConditionsScreen({
    required this.conditionRepository,
    required this.stageRepository,
    super.key,
  });

  final HealthConditionRepository conditionRepository;
  final DiseaseStageRepository stageRepository;

  @override
  State<HealthConditionsScreen> createState() => _HealthConditionsScreenState();
}

class _HealthConditionsScreenState extends State<HealthConditionsScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabs;
  late Future<List<HealthCondition>> _conditions;
  late Future<List<DiseaseStage>> _stages;
  String _query = '';
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
    _reload();
  }

  void _reload() {
    setState(() {
      _conditions = widget.conditionRepository.listAll();
      _stages = widget.stageRepository.listAll();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabs.dispose();
    super.dispose();
  }

  List<HealthCondition> _filterConditions(List<HealthCondition> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((c) {
      if (q.isEmpty) return true;
      return c.nameAr.toLowerCase().contains(q) ||
          (c.nameEn?.toLowerCase().contains(q) ?? false) ||
          (c.conditionCode?.toLowerCase().contains(q) ?? false) ||
          c.conditionCategory.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => (a.conditionCode ?? '').compareTo(b.conditionCode ?? ''),
        _ => a.nameAr.compareTo(b.nameAr),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  List<DiseaseStage> _filterStages(List<DiseaseStage> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((s) {
      if (q.isEmpty) return true;
      return s.nameAr.toLowerCase().contains(q) ||
          (s.nameEn?.toLowerCase().contains(q) ?? false) ||
          s.stageCode.toLowerCase().contains(q) ||
          s.classificationSystem.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => a.stageCode.compareTo(b.stageCode),
        _ => a.displayOrder.compareTo(b.displayOrder),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'health_conditions')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          LibraryExportButton(
            section: _tabs.index == 0 ? 'health_conditions' : 'disease_stages',
          ),
          IconButton(
            tooltip: locale == AdminLocale.ar ? 'إضافة' : 'Create',
            onPressed: () async {
              final saved = await context.push<bool>(
                _tabs.index == 0
                    ? '/health-conditions/new'
                    : '/disease-stages/new',
              );
              if (saved == true && mounted) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: locale == AdminLocale.ar ? 'الحالات الصحية' : 'Conditions'),
            Tab(
              text: locale == AdminLocale.ar
                  ? 'المراحل المرضية'
                  : 'Disease stages',
            ),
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
                  setState(() => _query = '');
                },
                onFilters: () {},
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
                ],
                onSortChanged: (v) => setState(() => _sort = v),
                descending: _descending,
                onDirectionChanged: () =>
                    setState(() => _descending = !_descending),
                view: _view,
                onViewChanged: (v) => setState(() => _view = v),
                activeFilterCount: 0,
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_conditionsTab(locale), _stagesTab(locale)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _conditionsTab(AdminLocale locale) {
    return FutureBuilder<List<HealthCondition>>(
      future: _conditions,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final conditions = _filterConditions(snapshot.data!);
        if (conditions.isEmpty) {
          return Center(
            child: Text(
              locale == AdminLocale.ar
                  ? 'لا توجد حالات صحية.'
                  : 'No health conditions',
            ),
          );
        }
        if (_view == SmartDataView.table) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 40,
              columns: [
                DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
                DataColumn(
                  label: Text(AdminStrings.dataSourceColumnCode(locale)),
                ),
                DataColumn(
                  label: Text(locale == AdminLocale.ar ? 'التصنيف' : 'Category'),
                ),
              ],
              rows: conditions
                  .map(
                    (c) => DataRow(
                      onSelectChanged: (_) async {
                        final saved = await context.push<bool>(
                          '/health-conditions/edit',
                          extra: c,
                        );
                        if (saved == true && mounted) _reload();
                      },
                      cells: [
                        DataCell(
                          Text(
                            c.nameEn == null
                                ? c.nameAr
                                : '${c.nameAr} • ${c.nameEn}',
                          ),
                        ),
                        DataCell(
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(c.conditionCode ?? ''),
                          ),
                        ),
                        DataCell(Text(c.conditionCategory)),
                      ],
                    ),
                  )
                  .toList(),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: AdminTokens.spacingMd),
          itemCount: conditions.length,
          itemBuilder: (context, index) {
            final condition = conditions[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AdminTokens.spacingXs),
              child: AdminSurfaceCard(
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/health-conditions/edit',
                    extra: condition,
                  );
                  if (saved == true && mounted) _reload();
                },
                padding: const EdgeInsets.symmetric(
                  horizontal: AdminTokens.spacingSm,
                  vertical: AdminTokens.spacingXs,
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    condition.nameEn == null
                        ? condition.nameAr
                        : '${condition.nameAr} • ${condition.nameEn}',
                  ),
                  subtitle: Text(
                    '${condition.conditionCode ?? ''} • ${condition.conditionCategory}',
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _stagesTab(AdminLocale locale) {
    return FutureBuilder<List<DiseaseStage>>(
      future: _stages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(snapshot.error.toString()));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final stages = _filterStages(snapshot.data!);
        if (stages.isEmpty) {
          return Center(
            child: Text(
              locale == AdminLocale.ar
                  ? 'لا توجد مراحل مرضية.'
                  : 'No disease stages',
            ),
          );
        }
        if (_view == SmartDataView.table) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 40,
              columns: [
                DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
                DataColumn(
                  label: Text(AdminStrings.dataSourceColumnCode(locale)),
                ),
                DataColumn(
                  label: Text(locale == AdminLocale.ar ? 'النظام' : 'System'),
                ),
              ],
              rows: stages
                  .map(
                    (s) => DataRow(
                      onSelectChanged: (_) async {
                        final saved = await context.push<bool>(
                          '/disease-stages/edit',
                          extra: s,
                        );
                        if (saved == true && mounted) _reload();
                      },
                      cells: [
                        DataCell(
                          Text(
                            s.nameEn == null
                                ? s.nameAr
                                : '${s.nameAr} • ${s.nameEn}',
                          ),
                        ),
                        DataCell(
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(s.stageCode),
                          ),
                        ),
                        DataCell(Text(s.classificationSystem)),
                      ],
                    ),
                  )
                  .toList(),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: AdminTokens.spacingMd),
          itemCount: stages.length,
          itemBuilder: (context, index) {
            final stage = stages[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AdminTokens.spacingXs),
              child: AdminSurfaceCard(
                onTap: () async {
                  final saved = await context.push<bool>(
                    '/disease-stages/edit',
                    extra: stage,
                  );
                  if (saved == true && mounted) _reload();
                },
                padding: const EdgeInsets.symmetric(
                  horizontal: AdminTokens.spacingSm,
                  vertical: AdminTokens.spacingXs,
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    stage.nameEn == null
                        ? stage.nameAr
                        : '${stage.nameAr} • ${stage.nameEn}',
                  ),
                  subtitle: Text(
                    '${stage.classificationSystem} • ${stage.stageCode} • order ${stage.displayOrder}',
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
