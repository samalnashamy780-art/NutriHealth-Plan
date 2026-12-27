import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/dish_repository.dart';
import '../domain/dish.dart';
import 'dishes_cubit.dart';

class DishesScreen extends StatefulWidget {
  const DishesScreen({required this.repository, super.key});

  final DishRepository repository;

  @override
  State<DishesScreen> createState() => _DishesScreenState();
}

class _DishesScreenState extends State<DishesScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool? _activeFilter;
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor(BuildContext context, {Dish? dish}) async {
    final saved = await context.push<bool>(
      dish == null ? '/dishes/new' : '/dishes/edit',
      extra: dish,
    );
    if (saved == true && context.mounted) {
      await context.read<DishesCubit>().load();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AdminLocale locale,
    Dish dish,
  ) async {
    final confirmed = await confirmSensitiveAction(
      context,
      locale: locale,
      title: AdminStrings.commonConfirmDeleteTitle(locale, dish.nameAr),
      body: AdminStrings.commonConfirmDeleteBody(locale),
      confirmLabel: AdminStrings.commonDelete(locale),
      destructive: true,
    );
    if (confirmed && context.mounted) {
      await context.read<DishesCubit>().delete(dish);
    }
  }

  List<Dish> _applyFilters(List<Dish> dishes) {
    final q = _query.trim().toLowerCase();
    final filtered = dishes.where((d) {
      if (_activeFilter != null && d.isActive != _activeFilter) return false;
      if (q.isEmpty) return true;
      return d.nameAr.toLowerCase().contains(q) ||
          (d.nameEn?.toLowerCase().contains(q) ?? false) ||
          (d.dishCode?.toLowerCase().contains(q) ?? false);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => (a.dishCode ?? '').compareTo(b.dishCode ?? ''),
        'rating' => (a.ratingAverage ?? -1).compareTo(b.ratingAverage ?? -1),
        _ => a.nameAr.compareTo(b.nameAr),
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
      create: (_) => DishesCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(AdminStrings.navLabel(locale, 'dishes')),
            actions: [
              IconButton(
                tooltip: AdminStrings.refresh(locale),
                onPressed: () => context.read<DishesCubit>().load(),
                icon: const Icon(Icons.refresh),
              ),
              const LibraryExportButton(section: 'dishes'),
              IconButton(
                tooltip: locale == AdminLocale.ar ? 'إضافة طبق' : 'Create',
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: BlocBuilder<DishesCubit, DishesState>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.error != null) {
                return Center(child: Text(state.error!));
              }
              final dishes = _applyFilters(state.dishes);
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
                            'name',
                            AdminStrings.dataSourceSortName(locale),
                          ),
                          SmartDataSortOption(
                            'code',
                            AdminStrings.dataSourceColumnCode(locale),
                          ),
                          SmartDataSortOption(
                            'rating',
                            locale == AdminLocale.ar ? 'التقييم' : 'Rating',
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
                          dishes.length,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: dishes.isEmpty
                        ? Center(
                            child: Text(
                              locale == AdminLocale.ar
                                  ? 'لا توجد أطباق.'
                                  : 'No dishes',
                            ),
                          )
                        : _buildResults(context, locale, dishes),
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
    List<Dish> dishes,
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
              label: Text(locale == AdminLocale.ar ? 'التقييم' : 'Rating'),
            ),
            DataColumn(label: Text(AdminStrings.commonStatus(locale))),
            const DataColumn(label: Text('')),
          ],
          rows: dishes
              .map(
                (dish) => DataRow(
                  onSelectChanged: (_) => _openEditor(context, dish: dish),
                  cells: [
                    DataCell(Text(dish.nameAr)),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(dish.dishCode ?? '-'),
                      ),
                    ),
                    DataCell(
                      Text(
                        '${dish.ratingAverage?.toStringAsFixed(2) ?? '—'} (${dish.ratingCount})',
                      ),
                    ),
                    DataCell(
                      AdminStatusBadge(
                        label: dish.isActive
                            ? AdminStrings.commonActive(locale)
                            : AdminStrings.commonInactive(locale),
                        icon: dish.isActive
                            ? Icons.check_circle_outline
                            : Icons.pause_circle_outline,
                        tone: dish.isActive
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
                            onPressed: () => _openEditor(context, dish: dish),
                          ),
                          IconButton(
                            tooltip: AdminStrings.commonDelete(locale),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () =>
                                _confirmDelete(context, locale, dish),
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
          itemCount: dishes.length,
          itemBuilder: (context, index) {
            final dish = dishes[index];
            return AdminSurfaceCard(
              onTap: () => _openEditor(context, dish: dish),
              padding: const EdgeInsets.all(AdminTokens.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          dish.nameAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: AdminStrings.commonEdit(locale),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openEditor(context, dish: dish),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: AdminStrings.commonDelete(locale),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => _confirmDelete(context, locale, dish),
                      ),
                    ],
                  ),
                  Text(
                    '${dish.dishCode ?? '-'} • ${dish.ratingAverage?.toStringAsFixed(2) ?? '—'} (${dish.ratingCount})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  AdminStatusBadge(
                    label: dish.isActive
                        ? AdminStrings.commonActive(locale)
                        : AdminStrings.commonInactive(locale),
                    icon: dish.isActive
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                    tone: dish.isActive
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
