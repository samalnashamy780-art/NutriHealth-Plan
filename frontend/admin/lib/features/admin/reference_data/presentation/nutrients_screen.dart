import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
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
  String _sort = 'name';
  bool _descending = false;
  bool _cards = false;
  bool _compact = true;
  String _activeFilter = 'group';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
                nutrients.sort((a, b) {
                  final comparison = switch (_sort) {
                    'code' => a.nutrientCode.compareTo(b.nutrientCode),
                    'group' => a.nutrientGroup.compareTo(b.nutrientGroup),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: TextField(
                                      controller: _searchController,
                                      textInputAction: TextInputAction.search,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        hintText: 'Search nutrients',
                                        prefixIcon: Icon(Icons.search, size: 20),
                                        border: OutlineInputBorder(),
                                      ),
                                      onSubmitted: cubit.setSearch,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AdminTokens.spacingSm),
                                OutlinedButton.icon(
                                  onPressed: () => _openFilters(
                                    context,
                                    locale,
                                    cubit,
                                    state,
                                  ),
                                  icon: const Icon(Icons.tune, size: 18),
                                  label: Text(
                                    _activeFilterCount(state) == 0
                                        ? 'Filters'
                                        : 'Filters (${_activeFilterCount(state)})',
                                  ),
                                ),
                                const SizedBox(width: AdminTokens.spacingSm),
                                PopupMenuButton<String>(
                                  tooltip: 'Sort',
                                  icon: const Icon(Icons.sort),
                                  onSelected: (value) =>
                                      setState(() => _sort = value),
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'name',
                                      child: Text('Name'),
                                    ),
                                    PopupMenuItem(
                                      value: 'code',
                                      child: Text('Code'),
                                    ),
                                    PopupMenuItem(
                                      value: 'group',
                                      child: Text('Group'),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  tooltip: _descending
                                      ? 'Descending'
                                      : 'Ascending',
                                  onPressed: () => setState(
                                    () => _descending = !_descending,
                                  ),
                                  icon: Icon(
                                    _descending
                                        ? Icons.arrow_downward
                                        : Icons.arrow_upward,
                                  ),
                                ),
                                IconButton(
                                  tooltip: _cards ? 'List view' : 'Card view',
                                  onPressed: () =>
                                      setState(() => _cards = !_cards),
                                  icon: Icon(
                                    _cards ? Icons.view_list : Icons.grid_view,
                                  ),
                                ),
                                IconButton(
                                  tooltip:
                                      _compact ? 'Comfortable density' : 'Compact density',
                                  onPressed: () =>
                                      setState(() => _compact = !_compact),
                                  icon: Icon(
                                    _compact
                                        ? Icons.view_agenda
                                        : Icons.density_small,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
                    else if (state.page!.nutrients.isEmpty)
                      Expanded(
                        child: Center(child: Text(AdminStrings.noNutrients(locale))),
                      )
                    else
                      Expanded(child: _buildResults(context, locale, nutrients)),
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

  int _activeFilterCount(NutrientsState state) =>
      (state.nutrientGroup == null ? 0 : 1) +
      (state.isActive == null ? 0 : 1);

  Future<void> _openFilters(
    BuildContext context,
    AdminLocale locale,
    NutrientsCubit cubit,
    NutrientsState state,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Filters'),
          content: SizedBox(
            width: 620,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 180,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton(
                        onPressed: () => setDialogState(
                          () => _activeFilter = 'group',
                        ),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Nutrient group'),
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
                const VerticalDivider(),
                Expanded(
                  child: _activeFilter == 'group'
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Nutrient group'),
                            const SizedBox(height: AdminTokens.spacingSm),
                            Wrap(
                              spacing: AdminTokens.spacingXs,
                              runSpacing: AdminTokens.spacingXs,
                              children: [
                                ChoiceChip(
                                  label: const Text('All'),
                                  selected: cubit.state.nutrientGroup == null,
                                  onSelected: (_) async {
                                    await cubit.setGroup(null);
                                    if (context.mounted) setDialogState(() {});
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
                                    selected: cubit.state.nutrientGroup == group,
                                    onSelected: (_) async {
                                      await cubit.setGroup(group);
                                      if (context.mounted) setDialogState(() {});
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
                              selected: cubit.state.isActive == null,
                              onSelected: (_) async {
                                await cubit.setActive(null);
                                if (context.mounted) setDialogState(() {});
                              },
                            ),
                            const SizedBox(height: AdminTokens.spacingXs),
                            ChoiceChip(
                              label: const Text('Active'),
                              selected: cubit.state.isActive == true,
                              onSelected: (_) async {
                                await cubit.setActive(true);
                                if (context.mounted) setDialogState(() {});
                              },
                            ),
                            const SizedBox(height: AdminTokens.spacingXs),
                            ChoiceChip(
                              label: const Text('Inactive'),
                              selected: cubit.state.isActive == false,
                              onSelected: (_) async {
                                await cubit.setActive(false);
                                if (context.mounted) setDialogState(() {});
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
      final saved =
          await context.push<bool>('/nutrients/edit', extra: nutrient);
      if (saved == true && context.mounted) {
        context.read<NutrientsCubit>().load();
      }
    }

    if (_cards) {
      final columns = _compact ? 3 : 2;
      return GridView.builder(
        padding: const EdgeInsets.symmetric(
          horizontal: AdminTokens.spacingMd,
          vertical: AdminTokens.spacingXs,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: AdminTokens.spacingSm,
          mainAxisSpacing: AdminTokens.spacingSm,
          childAspectRatio: _compact ? 2.6 : 1.9,
        ),
        itemCount: nutrients.length,
        itemBuilder: (context, index) {
          final nutrient = nutrients[index];
          return AdminSurfaceCard(
            onTap: () => open(nutrient),
            padding: EdgeInsets.all(
              _compact ? AdminTokens.spacingSm : AdminTokens.spacingMd,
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
                if (!_compact) ...[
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

    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminTokens.spacingMd,
      ),
      itemCount: nutrients.length,
      itemBuilder: (context, index) {
        final nutrient = nutrients[index];
        return ListTile(
          dense: _compact,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AdminTokens.spacingSm,
            vertical: _compact ? 0 : AdminTokens.spacingXs,
          ),
          title: Text(nutrient.nameAr),
          subtitle: Text(
            _compact
                ? '${nutrient.nutrientCode} • ${nutrient.measurementUnit.symbol}'
                : '${nutrient.nutrientCode} • '
                    '${AdminStrings.nutrientGroupName(locale, nutrient.nutrientGroup)} • '
                    '${nutrient.measurementUnit.symbol}',
          ),
          trailing: _compact
              ? null
              : Text(
                  nutrient.isActive
                      ? AdminStrings.active(locale)
                      : AdminStrings.inactive(locale),
                ),
          onTap: () => open(nutrient),
        );
      },
    );
  }
}
