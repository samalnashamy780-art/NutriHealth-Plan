import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/data_source_repository.dart';
import '../domain/data_source.dart';
import 'data_sources_cubit.dart';

class DataSourcesScreen extends StatefulWidget {
  const DataSourcesScreen({required this.repository, super.key});

  final DataSourceRepository repository;

  @override
  State<DataSourcesScreen> createState() => _DataSourcesScreenState();
}

class _DataSourcesScreenState extends State<DataSourcesScreen> {
  final _searchController = TextEditingController();
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DataSourcesCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) {
          final locale = Localizations.localeOf(context).languageCode == 'ar'
              ? AdminLocale.ar
              : AdminLocale.en;
          return Scaffold(
            appBar: AppBar(
              title: Text(AdminStrings.dataSources(locale)),
              actions: [
                const LibraryExportButton(section: 'data_sources'),
                IconButton(
                  tooltip: AdminStrings.dataSourceCreate(locale),
                  onPressed: () async {
                    final saved = await context.push<bool>('/data-sources/new');
                    if (saved == true && context.mounted) {
                      context.read<DataSourcesCubit>().load();
                    }
                  },
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            body: BlocBuilder<DataSourcesCubit, DataSourcesState>(
              builder: (context, state) {
                final cubit = context.read<DataSourcesCubit>();
                final sources = [...?state.page?.sources];
                sources.sort((a, b) {
                  final comparison = switch (_sort) {
                    'type' => a.sourceType.compareTo(b.sourceType),
                    'publisher' => a.publisherType.compareTo(b.publisherType),
                    _ => a.sourceName.compareTo(b.sourceName),
                  };
                  return _descending ? -comparison : comparison;
                });
                final total = state.page?.total;
                final activeFilterCount =
                    (state.sourceType == null ? 0 : 1) +
                    (state.publisherType == null ? 0 : 1);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SmartDataToolbar(
                              searchController: _searchController,
                              onSearch: cubit.setSearch,
                              onClear: () {
                                _searchController.clear();
                                cubit.setSearch('');
                                cubit.setSourceType(null);
                                cubit.setPublisherType(null);
                              },
                              onFilters: () =>
                                  _openFilters(context, locale, cubit),
                              sort: _sort,
                              sortOptions: [
                                SmartDataSortOption(
                                  'name',
                                  AdminStrings.dataSourceSortName(locale),
                                ),
                                SmartDataSortOption(
                                  'type',
                                  AdminStrings.dataSourceType(locale),
                                ),
                                SmartDataSortOption(
                                  'publisher',
                                  AdminStrings.dataSourcePublisherType(locale),
                                ),
                              ],
                              onSortChanged: (value) =>
                                  setState(() => _sort = value),
                              descending: _descending,
                              onDirectionChanged: () =>
                                  setState(() => _descending = !_descending),
                              view: _view,
                              onViewChanged: (view) =>
                                  setState(() => _view = view),
                              activeFilterCount: activeFilterCount,
                              resultCountLabel: total == null
                                  ? null
                                  : AdminStrings.dataSourceResultsCount(
                                      locale,
                                      total,
                                    ),
                            ),
                            if (activeFilterCount > 0) ...[
                              const SizedBox(height: AdminTokens.spacingSm),
                              Wrap(
                                spacing: AdminTokens.spacingXs,
                                runSpacing: AdminTokens.spacingXs,
                                children: [
                                  if (state.sourceType != null)
                                    InputChip(
                                      label: Text(
                                        '${AdminStrings.dataSourceType(locale)}: ${state.sourceType}',
                                      ),
                                      onDeleted: () => cubit.setSourceType(null),
                                    ),
                                  if (state.publisherType != null)
                                    InputChip(
                                      label: Text(
                                        '${AdminStrings.dataSourcePublisherType(locale)}: ${state.publisherType}',
                                      ),
                                      onDeleted: () =>
                                          cubit.setPublisherType(null),
                                    ),
                                ],
                              ),
                            ],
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
                    else
                      Expanded(
                        child: _buildResults(
                          context,
                          locale,
                          sources,
                          cubit,
                          state,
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

  Future<void> _openFilters(
    BuildContext context,
    AdminLocale locale,
    DataSourcesCubit cubit,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final currentSourceType = cubit.state.sourceType;
          final currentPublisherType = cubit.state.publisherType;

          return AlertDialog(
            title: Text(AdminStrings.toolbarFilters(locale)),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AdminStrings.dataSourceType(locale),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AdminTokens.spacingXs),
                    Wrap(
                      spacing: AdminTokens.spacingXs,
                      runSpacing: AdminTokens.spacingXs,
                      children: [
                        ChoiceChip(
                          label: Text(AdminStrings.filterAll(locale)),
                          selected: currentSourceType == null,
                          onSelected: (_) async {
                            await cubit.setSourceType(null);
                            if (dialogContext.mounted) setDialogState(() {});
                          },
                        ),
                        ...DataSource.sourceTypes.map(
                          (type) => ChoiceChip(
                            label: Text(type),
                            selected: currentSourceType == type,
                            onSelected: (_) async {
                              await cubit.setSourceType(type);
                              if (dialogContext.mounted) setDialogState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AdminTokens.spacingMd),
                    Text(
                      AdminStrings.dataSourcePublisherType(locale),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AdminTokens.spacingXs),
                    Wrap(
                      spacing: AdminTokens.spacingXs,
                      runSpacing: AdminTokens.spacingXs,
                      children: [
                        ChoiceChip(
                          label: Text(AdminStrings.filterAll(locale)),
                          selected: currentPublisherType == null,
                          onSelected: (_) async {
                            await cubit.setPublisherType(null);
                            if (dialogContext.mounted) setDialogState(() {});
                          },
                        ),
                        ...DataSource.publisherTypes.map(
                          (type) => ChoiceChip(
                            label: Text(type),
                            selected: currentPublisherType == type,
                            onSelected: (_) async {
                              await cubit.setPublisherType(type);
                              if (dialogContext.mounted) setDialogState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await cubit.setSourceType(null);
                  await cubit.setPublisherType(null);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                },
                child: Text(AdminStrings.filterClear(locale)),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(AdminStrings.filterDone(locale)),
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
    List<DataSource> sources,
    DataSourcesCubit cubit,
    DataSourcesState state,
  ) {
    if (sources.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AdminTokens.spacingLg),
          child: Text(
            AdminStrings.dataSourceEmpty(locale),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    Future<void> open(DataSource source) async {
      final saved = await context.push<bool>(
        '/data-sources/edit',
        extra: source,
      );
      if (saved == true && context.mounted) {
        cubit.load(page: state.page?.currentPage ?? 1);
      }
    }

    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 760),
          child: DataTable(
            headingRowHeight: 40,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 52,
            columns: [
              DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
              DataColumn(label: Text(AdminStrings.dataSourceColumnCode(locale))),
              DataColumn(label: Text(AdminStrings.dataSourceType(locale))),
              DataColumn(
                label: Text(AdminStrings.dataSourcePublisherType(locale)),
              ),
              DataColumn(label: Text(AdminStrings.dataSourceColumnYear(locale))),
            ],
            rows: sources
                .map(
                  (source) => DataRow(
                    onSelectChanged: (_) => open(source),
                    cells: [
                      DataCell(Text(source.sourceName)),
                      DataCell(
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(source.sourceCode ?? ''),
                        ),
                      ),
                      DataCell(Text(source.sourceType)),
                      DataCell(Text(source.publisherType)),
                      DataCell(Text(source.publicationYear?.toString() ?? '')),
                    ],
                  ),
                )
                .toList(),
          ),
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
            childAspectRatio: large ? 1.9 : 2.7,
          ),
          itemCount: sources.length,
          itemBuilder: (context, index) {
            final source = sources[index];
            return AdminSurfaceCard(
              onTap: () => open(source),
              padding: EdgeInsets.all(
                large ? AdminTokens.spacingMd : AdminTokens.spacingSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.sourceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AdminTokens.spacingXxs),
                  Text(
                    '${source.sourceCode ?? ''} • ${source.sourceType}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (large) ...[
                    const Spacer(),
                    Text(source.publisherType),
                    if (source.publicationYear != null)
                      Text('${source.publicationYear}'),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}
