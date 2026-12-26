import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/data_release_repository.dart';
import 'data_releases_cubit.dart';

class DataReleasesScreen extends StatefulWidget {
  const DataReleasesScreen({required this.repository, super.key});

  final DataReleaseRepository repository;

  @override
  State<DataReleasesScreen> createState() => _DataReleasesScreenState();
}

class _DataReleasesScreenState extends State<DataReleasesScreen> {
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
      create: (_) => DataReleasesCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) {
          final locale = Localizations.localeOf(context).languageCode == 'ar'
              ? AdminLocale.ar
              : AdminLocale.en;
          return Scaffold(
            appBar: AppBar(
              title: Text(AdminStrings.dataReleases(locale)),
              actions: [
                IconButton(
                  tooltip: AdminStrings.dataReleaseCreate(locale),
                  onPressed: () async {
                    final saved = await context.push<bool>(
                      '/data-releases/new',
                    );
                    if (saved == true && context.mounted) {
                      context.read<DataReleasesCubit>().load();
                    }
                  },
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            body: BlocBuilder<DataReleasesCubit, DataReleasesState>(
              builder: (context, state) {
                final cubit = context.read<DataReleasesCubit>();
                final releases = [...?state.page?.releases];
                releases.sort((a, b) {
                  final comparison = switch (_sort) {
                    'status' => a.releaseStatus.compareTo(b.releaseStatus),
                    'source' => a.sourceName.compareTo(b.sourceName),
                    _ => a.versionLabel.compareTo(b.versionLabel),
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
                            cubit.setStatus(null);
                          },
                          onFilters: () {},
                          sort: _sort,
                          sortOptions: const [
                            SmartDataSortOption('name', 'Version'),
                            SmartDataSortOption('status', 'Status'),
                            SmartDataSortOption('source', 'Source'),
                          ],
                          onSortChanged: (value) =>
                              setState(() => _sort = value),
                          descending: _descending,
                          onDirectionChanged: () =>
                              setState(() => _descending = !_descending),
                          view: _view,
                          onViewChanged: (view) => setState(() => _view = view),
                          activeFilterCount: state.releaseStatus == null
                              ? 0
                              : 1,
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
                          itemCount: releases.length,
                          itemBuilder: (context, index) {
                            final release = releases[index];
                            return ListTile(
                              title: Text(release.versionLabel),
                              subtitle: Text(
                                '${release.sourceName} • '
                                '${release.releaseStatus}',
                              ),
                              onTap: () async {
                                final saved = await context.push<bool>(
                                  '/data-releases/edit',
                                  extra: release,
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
