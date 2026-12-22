import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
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
  late final TabController _tabs;
  late Future<List<NutrientCriterion>> _nutrientCriteria;
  late Future<List<IndicatorCriterion>> _indicatorCriteria;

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
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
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
      body: TabBarView(
        controller: _tabs,
        children: [_nutrientTab(locale), _indicatorTab(locale)],
      ),
    );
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
        final criteria = snapshot.data!;
        if (criteria.isEmpty) {
          return Center(
            child: Text(AdminStrings.criteriaLabel(locale, 'no_criteria')),
          );
        }
        return ListView.separated(
          itemCount: criteria.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final criterion = criteria[index];
            final value = criterion.upperLimitValue != null
                ? 'UL ${criterion.upperLimitValue}'
                : criterion.targetValue?.toString() ??
                      criterion.valueMin?.toString() ??
                      criterion.valueMax?.toString() ??
                      '';
            return ListTile(
              leading: Icon(
                criterion.isEditable
                    ? Icons.edit_note_outlined
                    : Icons.lock_outline,
              ),
              title: Text(
                '${criterion.criterionCode} • ${criterion.nutrientCode}',
              ),
              subtitle: Text(
                '${criterion.nutrientNameAr} • $value ${criterion.unitSymbol ?? ''} • '
                '${criterion.releaseVersion} • '
                '${AdminStrings.releaseStatusName(locale, criterion.reviewStatus)}',
              ),
              onTap: () async {
                final saved = await context.push<bool>(
                  '/criteria/nutrient/${criterion.nutrientCriterionId}/edit',
                );
                if (saved == true && mounted) {
                  setState(_reload);
                }
              },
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
        final criteria = snapshot.data!;
        if (criteria.isEmpty) {
          return Center(
            child: Text(AdminStrings.criteriaLabel(locale, 'no_criteria')),
          );
        }
        return ListView.separated(
          itemCount: criteria.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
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
              AdminStrings.releaseStatusName(locale, criterion.reviewStatus),
            ].join(' • ');
            return ListTile(
              leading: Icon(
                criterion.isEditable
                    ? Icons.edit_note_outlined
                    : Icons.lock_outline,
              ),
              title: Text(
                '${criterion.criterionCode} • ${criterion.indicatorCode}',
              ),
              subtitle: Text(subtitle),
              onTap: () async {
                final saved = await context.push<bool>(
                  '/criteria/indicator/${criterion.indicatorCriterionId}/edit',
                );
                if (saved == true && mounted) {
                  setState(_reload);
                }
              },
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
