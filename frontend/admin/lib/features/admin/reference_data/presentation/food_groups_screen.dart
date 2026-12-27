import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/food_group_repository.dart';
import '../domain/food_group.dart';
import 'food_groups_cubit.dart';

class FoodGroupsScreen extends StatefulWidget {
  const FoodGroupsScreen({required this.repository, super.key});

  final FoodGroupRepository repository;

  @override
  State<FoodGroupsScreen> createState() => _FoodGroupsScreenState();
}

class _FoodGroupsScreenState extends State<FoodGroupsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool? _activeFilter;
  String _sort = 'order';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor(BuildContext context, {FoodGroup? group}) async {
    final saved = await context.push<bool>(
      group == null ? '/food-groups/new' : '/food-groups/edit',
      extra: group,
    );
    if (saved == true && context.mounted) {
      await context.read<FoodGroupsCubit>().load();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AdminLocale locale,
    FoodGroup group,
  ) async {
    final confirmed = await confirmSensitiveAction(
      context,
      locale: locale,
      title: AdminStrings.commonConfirmDeleteTitle(locale, group.nameAr),
      body: AdminStrings.commonConfirmDeleteBody(locale),
      confirmLabel: AdminStrings.commonDelete(locale),
      destructive: true,
    );
    if (confirmed && context.mounted) {
      await context.read<FoodGroupsCubit>().delete(group);
    }
  }

  List<FoodGroup> _applyFilters(List<FoodGroup> groups) {
    final q = _query.trim().toLowerCase();
    final filtered = groups.where((g) {
      if (_activeFilter != null && g.isActive != _activeFilter) return false;
      if (q.isEmpty) return true;
      return g.nameAr.toLowerCase().contains(q) ||
          (g.nameEn?.toLowerCase().contains(q) ?? false) ||
          g.groupCode.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'name' => a.nameAr.compareTo(b.nameAr),
        'code' => a.groupCode.compareTo(b.groupCode),
        _ => a.displayOrder.compareTo(b.displayOrder),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  Future<void> _openFilters(AdminLocale locale) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AdminStrings.toolbarFilters(locale)),
          content: Wrap(
            spacing: AdminTokens.spacingXs,
            children: [
              ChoiceChip(
                label: Text(AdminStrings.filterAll(locale)),
                selected: _activeFilter == null,
                onSelected: (_) {
                  setState(() => _activeFilter = null);
                  setDialogState(() {});
                },
              ),
              ChoiceChip(
                label: Text(AdminStrings.commonActive(locale)),
                selected: _activeFilter == true,
                onSelected: (_) {
                  setState(() => _activeFilter = true);
                  setDialogState(() {});
                },
              ),
              ChoiceChip(
                label: Text(AdminStrings.commonInactive(locale)),
                selected: _activeFilter == false,
                onSelected: (_) {
                  setState(() => _activeFilter = false);
                  setDialogState(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _activeFilter = null);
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
      create: (_) => FoodGroupsCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(AdminStrings.navLabel(locale, 'food_groups')),
            actions: [
              IconButton(
                tooltip: AdminStrings.refresh(locale),
                onPressed: () => context.read<FoodGroupsCubit>().load(),
                icon: const Icon(Icons.refresh),
              ),
              const LibraryExportButton(section: 'food_groups'),
              IconButton(
                tooltip: locale == AdminLocale.ar ? 'إضافة مجموعة' : 'Create',
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: BlocBuilder<FoodGroupsCubit, FoodGroupsState>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.error != null) {
                return Center(child: Text(state.error!));
              }
              final groups = _applyFilters(state.groups);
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
                            _activeFilter = null;
                          });
                        },
                        onFilters: () => _openFilters(locale),
                        sort: _sort,
                        sortOptions: [
                          SmartDataSortOption(
                            'order',
                            locale == AdminLocale.ar ? 'الترتيب' : 'Order',
                          ),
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
                        activeFilterCount: _activeFilter == null ? 0 : 1,
                        resultCountLabel: AdminStrings.dataSourceResultsCount(
                          locale,
                          groups.length,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: groups.isEmpty
                        ? Center(
                            child: Text(
                              locale == AdminLocale.ar
                                  ? 'لا توجد مجموعات غذائية.'
                                  : 'No food groups',
                            ),
                          )
                        : _buildResults(context, locale, groups),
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
    List<FoodGroup> groups,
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
              label: Text(locale == AdminLocale.ar ? 'الترتيب' : 'Order'),
            ),
            DataColumn(label: Text(AdminStrings.commonStatus(locale))),
            const DataColumn(label: Text('')),
          ],
          rows: groups
              .map(
                (group) => DataRow(
                  onSelectChanged: (_) => _openEditor(context, group: group),
                  cells: [
                    DataCell(Text(group.nameAr)),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(group.groupCode),
                      ),
                    ),
                    DataCell(Text('${group.displayOrder}')),
                    DataCell(
                      AdminStatusBadge(
                        label: group.isActive
                            ? AdminStrings.commonActive(locale)
                            : AdminStrings.commonInactive(locale),
                        icon: group.isActive
                            ? Icons.check_circle_outline
                            : Icons.pause_circle_outline,
                        tone: group.isActive
                            ? AdminStatusTone.success
                            : AdminStatusTone.neutral,
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: AdminStrings.commonEdit(locale),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () => _openEditor(context, group: group),
                          ),
                          IconButton(
                            tooltip: AdminStrings.commonDelete(locale),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () =>
                                _confirmDelete(context, locale, group),
                          ),
                        ],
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
            childAspectRatio: large ? 2.0 : 2.6,
          ),
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final group = groups[index];
            return AdminSurfaceCard(
              onTap: () => _openEditor(context, group: group),
              padding: const EdgeInsets.all(AdminTokens.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.nameAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: AdminStrings.commonEdit(locale),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openEditor(context, group: group),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: AdminStrings.commonDelete(locale),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => _confirmDelete(context, locale, group),
                      ),
                    ],
                  ),
                  Text(
                    '${group.groupCode} • #${group.displayOrder}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  AdminStatusBadge(
                    label: group.isActive
                        ? AdminStrings.commonActive(locale)
                        : AdminStrings.commonInactive(locale),
                    icon: group.isActive
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                    tone: group.isActive
                        ? AdminStatusTone.success
                        : AdminStatusTone.neutral,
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
