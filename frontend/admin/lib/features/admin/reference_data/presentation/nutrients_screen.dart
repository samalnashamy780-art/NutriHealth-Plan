import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/nutrient_repository.dart';
import '../domain/nutrient.dart';
import 'nutrients_cubit.dart';

class NutrientsScreen extends StatefulWidget {
  const NutrientsScreen({required this.repository, super.key});

  final NutrientRepository repository;

  @override
  State<NutrientsScreen> createState() => _NutrientsScreenState();
}

class _NutrientsScreenState extends State<NutrientsScreen> {
  static const _viewPreferenceKey = 'nutrients_view_mode';

  final _searchController = TextEditingController();
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;
  String _activeFilter = 'group';
  final Set<String> _selectedGroups = {};
  final Set<bool> _selectedStatuses = {};

  @override
  void initState() {
    super.initState();
    _loadViewPreference();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadViewPreference() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_viewPreferenceKey);
    if (!mounted) return;
    setState(() {
      _view = switch (value) {
        'large' => SmartDataView.largeCards,
        'table' => SmartDataView.table,
        _ => SmartDataView.compactCards,
      };
    });
  }

  Future<void> _saveViewPreference(SmartDataView view) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_viewPreferenceKey, switch (view) {
      SmartDataView.largeCards => 'large',
      SmartDataView.compactCards => 'compact',
      SmartDataView.table => 'table',
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NutrientsCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) {
          final locale = Localizations.localeOf(context).languageCode == 'ar'
              ? AdminLocale.ar
              : AdminLocale.en;

          return Scaffold(
            appBar: AppBar(
              title: Text(AdminStrings.nutrients(locale)),
              actions: [
                const LibraryExportButton(section: 'nutrients'),
                IconButton(
                  tooltip: AdminStrings.nutrientCreate(locale),
                  onPressed: () async {
                    final saved = await context.push<bool>('/nutrients/new');
                    if (saved == true && context.mounted) {
                      context.read<NutrientsCubit>().load();
                    }
                  },
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            body: BlocBuilder<NutrientsCubit, NutrientsState>(
              builder: (context, state) {
                final cubit = context.read<NutrientsCubit>();
                final nutrients = [...?state.page?.nutrients];
                final filteredNutrients = nutrients.where((nutrient) {
                  final groupMatches =
                      _selectedGroups.isEmpty ||
                      _selectedGroups.contains(nutrient.nutrientGroup);
                  final statusMatches =
                      _selectedStatuses.isEmpty ||
                      _selectedStatuses.contains(nutrient.isActive);
                  return groupMatches && statusMatches;
                }).toList();
                filteredNutrients.sort((a, b) {
                  final comparison = switch (_sort) {
                    'code' => a.nutrientCode.compareTo(b.nutrientCode),
                    'group' => a.nutrientGroup.compareTo(b.nutrientGroup),
                    'status' =>
                      a.isActive == b.isActive ? 0 : (a.isActive ? -1 : 1),
                    _ => a.nameAr.compareTo(b.nameAr),
                  };
                  return _descending ? -comparison : comparison;
                });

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
                          vertical: AdminTokens.spacingXs,
                        ),
                        child: SmartDataToolbar(
                          searchController: _searchController,
                          onSearch: cubit.setSearch,
                          onClear: () => _clear(cubit),
                          onFilters: () =>
                              _openFilters(context, locale, cubit, state),
                          sort: _sort,
                          sortOptions: const [
                            SmartDataSortOption('name', 'Name'),
                            SmartDataSortOption('code', 'Code'),
                            SmartDataSortOption('group', 'Category'),
                            SmartDataSortOption('status', 'Status'),
                          ],
                          onSortChanged: (value) =>
                              setState(() => _sort = value),
                          descending: _descending,
                          onDirectionChanged: () =>
                              setState(() => _descending = !_descending),
                          view: _view,
                          onViewChanged: (view) {
                            setState(() => _view = view);
                            _saveViewPreference(view);
                          },
                          activeFilterCount: _activeFilterCount(state),
                        ),
                      ),
                    ),
                    _ActiveChips(
                      search: state.search,
                      groups: _selectedGroups,
                      statuses: _selectedStatuses,
                      locale: locale,
                      onClearSearch: () {
                        _searchController.clear();
                        cubit.setSearch('');
                      },
                      onClearGroup: (group) =>
                          setState(() => _selectedGroups.remove(group)),
                      onClearStatus: (status) =>
                          setState(() => _selectedStatuses.remove(status)),
                    ),
                    if (state.error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AdminTokens.spacingMd,
                        ),
                        child: Text(
                          state.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (state.loading)
                      const Expanded(
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (state.page == null)
                      Expanded(
                        child: Center(
                          child: Text(
                            state.error ?? AdminStrings.noNutrients(locale),
                          ),
                        ),
                      )
                    else if (filteredNutrients.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(AdminStrings.noNutrients(locale)),
                        ),
                      )
                    else
                      Expanded(
                        child: _buildResults(
                          context,
                          locale,
                          filteredNutrients,
                        ),
                      ),
                    if (!state.loading &&
                        state.page != null &&
                        state.page!.lastPage > 1)
                      Padding(
                        padding: const EdgeInsets.all(AdminTokens.spacingSm),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: 'Previous page',
                              onPressed: state.page!.currentPage > 1
                                  ? () => cubit.load(
                                      page: state.page!.currentPage - 1,
                                    )
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Text(
                              '${state.page!.currentPage} / ${state.page!.lastPage}',
                            ),
                            IconButton(
                              tooltip: 'Next page',
                              onPressed:
                                  state.page!.currentPage < state.page!.lastPage
                                  ? () => cubit.load(
                                      page: state.page!.currentPage + 1,
                                    )
                                  : null,
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _clear(NutrientsCubit cubit) async {
    _searchController.clear();
    setState(() {
      _sort = 'name';
      _descending = false;
    });
    await cubit.setSearch('');
    await cubit.setGroup(null);
    await cubit.setActive(null);
  }

  int _activeFilterCount(NutrientsState state) =>
      _selectedGroups.length + _selectedStatuses.length;

  Future<void> _openFilters(
    BuildContext context,
    AdminLocale locale,
    NutrientsCubit cubit,
    NutrientsState state,
  ) async {
    _activeFilter = 'group';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Filters'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 180,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton(
                        onPressed: () =>
                            setDialogState(() => _activeFilter = 'group'),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Category'),
                        ),
                      ),
                      const SizedBox(height: AdminTokens.spacingXs),
                      OutlinedButton(
                        onPressed: () =>
                            setDialogState(() => _activeFilter = 'status'),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Status'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AdminTokens.spacingSm),
                const VerticalDivider(),
                const SizedBox(width: AdminTokens.spacingSm),
                Expanded(
                  child: _activeFilter == 'group'
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Category'),
                            const SizedBox(height: AdminTokens.spacingSm),
                            Wrap(
                              spacing: AdminTokens.spacingXs,
                              runSpacing: AdminTokens.spacingXs,
                              children: [
                                ChoiceChip(
                                  label: const Text('All'),
                                  selected: _selectedGroups.isEmpty,
                                  onSelected: (_) async {
                                    await cubit.setGroup(null);
                                    setState(_selectedGroups.clear);
                                    setDialogState(() {});
                                  },
                                ),
                                ...Nutrient.groups.map(
                                  (group) => ChoiceChip(
                                    label: Text(
                                      AdminStrings.nutrientGroupName(
                                        locale,
                                        group,
                                      ),
                                    ),
                                    selected: _selectedGroups.contains(group),
                                    onSelected: (_) async {
                                      setState(() {
                                        if (_selectedGroups.contains(group)) {
                                          _selectedGroups.remove(group);
                                        } else {
                                          _selectedGroups.add(group);
                                        }
                                      });
                                      setDialogState(() {});
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Status'),
                            const SizedBox(height: AdminTokens.spacingSm),
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _selectedStatuses.isEmpty,
                              onSelected: (_) async {
                                await cubit.setActive(null);
                                setState(_selectedStatuses.clear);
                                setDialogState(() {});
                              },
                            ),
                            const SizedBox(height: AdminTokens.spacingXs),
                            ChoiceChip(
                              label: const Text('Active'),
                              selected: _selectedStatuses.contains(true),
                              onSelected: (_) async {
                                setState(() {
                                  if (_selectedStatuses.contains(true)) {
                                    _selectedStatuses.remove(true);
                                  } else {
                                    _selectedStatuses.add(true);
                                  }
                                });
                                setDialogState(() {});
                              },
                            ),
                            const SizedBox(height: AdminTokens.spacingXs),
                            ChoiceChip(
                              label: const Text('Inactive'),
                              selected: _selectedStatuses.contains(false),
                              onSelected: (_) async {
                                setState(() {
                                  if (_selectedStatuses.contains(false)) {
                                    _selectedStatuses.remove(false);
                                  } else {
                                    _selectedStatuses.add(false);
                                  }
                                });
                                setDialogState(() {});
                              },
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await cubit.setGroup(null);
                await cubit.setActive(null);
                setState(() {
                  _selectedGroups.clear();
                  _selectedStatuses.clear();
                });
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
              child: const Text('Clear'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    List<Nutrient> nutrients,
  ) {
    Future<void> open(Nutrient nutrient) async {
      final saved = await context.push<bool>(
        '/nutrients/edit',
        extra: nutrient,
      );
      if (saved == true && context.mounted) {
        context.read<NutrientsCubit>().load();
      }
    }

    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 760),
          child: SingleChildScrollView(
            child: DataTable(
              headingRowHeight: 40,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 52,
              columns: const [
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('Code')),
                DataColumn(label: Text('Category')),
                DataColumn(label: Text('Unit')),
                DataColumn(label: Text('Status')),
              ],
              rows: nutrients
                  .map(
                    (nutrient) => DataRow(
                      onSelectChanged: (_) => open(nutrient),
                      cells: [
                        DataCell(Text(nutrient.nameAr)),
                        DataCell(Text(nutrient.nutrientCode)),
                        DataCell(
                          Text(
                            AdminStrings.nutrientGroupName(
                              locale,
                              nutrient.nutrientGroup,
                            ),
                          ),
                        ),
                        DataCell(Text(nutrient.measurementUnit.symbol)),
                        DataCell(
                          Text(
                            nutrient.isActive
                                ? AdminStrings.active(locale)
                                : AdminStrings.inactive(locale),
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      );
    }

    final large = _view == SmartDataView.largeCards;
    if (large || _view == SmartDataView.compactCards) {
      final columns = large ? 2 : 3;
      return GridView.builder(
        padding: const EdgeInsets.symmetric(
          horizontal: AdminTokens.spacingMd,
          vertical: AdminTokens.spacingXs,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: AdminTokens.spacingSm,
          mainAxisSpacing: AdminTokens.spacingSm,
          childAspectRatio: large ? 1.9 : 2.7,
        ),
        itemCount: nutrients.length,
        itemBuilder: (context, index) {
          final nutrient = nutrients[index];
          return AdminSurfaceCard(
            onTap: () => open(nutrient),
            padding: EdgeInsets.all(
              large ? AdminTokens.spacingMd : AdminTokens.spacingSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nutrient.nameAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AdminTokens.spacingXxs),
                Text(
                  '${nutrient.nutrientCode} • ${nutrient.measurementUnit.symbol}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (large) ...[
                  const Spacer(),
                  Text(
                    AdminStrings.nutrientGroupName(
                      locale,
                      nutrient.nutrientGroup,
                    ),
                  ),
                  Text(
                    nutrient.isActive
                        ? AdminStrings.active(locale)
                        : AdminStrings.inactive(locale),
                  ),
                ],
              ],
            ),
          );
        },
      );
    }

    return const SizedBox.shrink();
  }
}

class _ActiveChips extends StatelessWidget {
  const _ActiveChips({
    required this.search,
    required this.groups,
    required this.statuses,
    required this.locale,
    required this.onClearSearch,
    required this.onClearGroup,
    required this.onClearStatus,
  });

  final String search;
  final Set<String> groups;
  final Set<bool> statuses;
  final AdminLocale locale;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onClearGroup;
  final ValueChanged<bool> onClearStatus;

  @override
  Widget build(BuildContext context) {
    if (search.isEmpty && groups.isEmpty && statuses.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AdminTokens.spacingMd,
        0,
        AdminTokens.spacingMd,
        AdminTokens.spacingXs,
      ),
      child: Wrap(
        spacing: AdminTokens.spacingXs,
        children: [
          if (search.isNotEmpty)
            InputChip(label: Text('Search: $search'), onDeleted: onClearSearch),
          ...groups.map(
            (group) => InputChip(
              label: Text(
                'Category: ${AdminStrings.nutrientGroupName(locale, group)}',
              ),
              onDeleted: () => onClearGroup(group),
            ),
          ),
          ...statuses.map(
            (status) => InputChip(
              label: Text(
                'Status: ${status ? AdminStrings.active(locale) : AdminStrings.inactive(locale)}',
              ),
              onDeleted: () => onClearStatus(status),
            ),
          ),
        ],
      ),
    );
  }
}
