import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/data_source_repository.dart';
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
                    'publisher' => (a.publisherType).compareTo(b.publisherType),
                    _ => a.sourceName.compareTo(b.sourceName),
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
                          onClear: () {
                            _searchController.clear();
                            cubit.setSearch('');
                            cubit.setSourceType(null);
                            cubit.setPublisherType(null);
                          },
                          onFilters: () {},
                          sort: _sort,
                          sortOptions: const [
                            SmartDataSortOption('name', 'Name'),
                            SmartDataSortOption('type', 'Source type'),
                            SmartDataSortOption('publisher', 'Publisher type'),
                          ],
                          onSortChanged: (value) =>
                              setState(() => _sort = value),
                          descending: _descending,
                          onDirectionChanged: () =>
                              setState(() => _descending = !_descending),
                          view: _view,
                          onViewChanged: (view) => setState(() => _view = view),
                          activeFilterCount:
                              (state.sourceType == null ? 0 : 1) +
                              (state.publisherType == null ? 0 : 1),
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
                        child: ListView.builder(
                          itemCount: sources.length,
                          itemBuilder: (context, index) {
                            final source = sources[index];
                            return ListTile(
                              title: Text(source.sourceName),
                              subtitle: Text(
                                '${source.sourceCode ?? ''} • '
                                '${source.sourceType}',
                              ),
                              trailing: source.publicationYear == null
                                  ? null
                                  : Text('${source.publicationYear}'),
                              onTap: () async {
                                final saved = await context.push<bool>(
                                  '/data-sources/edit',
                                  extra: source,
                                );
                                if (saved == true && context.mounted) {
                                  cubit.load(
                                    page: state.page?.currentPage ?? 1,
                                  );
                                }
                              },
                            );
                          },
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
}
