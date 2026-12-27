import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/data_release_repository.dart';
import '../domain/data_release.dart';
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
                const LibraryExportButton(section: 'data_releases'),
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
                          onFilters: () => _openFilters(context, cubit, state),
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
                        child: _buildResults(
                          context,
                          locale,
                          releases,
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

  Future<void> _openFilters(
    BuildContext context,
    DataReleasesCubit cubit,
    DataReleasesState state,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Filters'),
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Status'),
              const SizedBox(height: AdminTokens.spacingXs),
              Wrap(
                spacing: AdminTokens.spacingXs,
                runSpacing: AdminTokens.spacingXs,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: cubit.state.releaseStatus == null,
                    onSelected: (_) => cubit.setStatus(null),
                  ),
                  ...DataRelease.statuses.map(
                    (status) => ChoiceChip(
                      label: Text(status),
                      selected: cubit.state.releaseStatus == status,
                      onSelected: (_) => cubit.setStatus(status),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await cubit.setStatus(null);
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
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    List<DataRelease> releases,
    DataReleasesCubit cubit,
    DataReleasesState state,
  ) {
    Future<void> open(DataRelease release) async {
      final saved = await context.push<bool>(
        '/data-releases/edit',
        extra: release,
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
            columns: const [
              DataColumn(label: Text('Version')),
              DataColumn(label: Text('Source')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Date')),
            ],
            rows: releases
                .map(
                  (release) => DataRow(
                    onSelectChanged: (_) => open(release),
                    cells: [
                      DataCell(Text(release.versionLabel)),
                      DataCell(Text(release.sourceName)),
                      DataCell(
                        Text(
                          AdminStrings.releaseStatusName(
                            locale,
                            release.releaseStatus,
                          ),
                        ),
                      ),
                      DataCell(Text(release.releaseDate ?? '')),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      );
    }

    final large = _view == SmartDataView.largeCards;
    return GridView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminTokens.spacingMd,
        vertical: AdminTokens.spacingXs,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: large ? 2 : 3,
        crossAxisSpacing: AdminTokens.spacingSm,
        mainAxisSpacing: AdminTokens.spacingSm,
        childAspectRatio: large ? 1.9 : 2.7,
      ),
      itemCount: releases.length,
      itemBuilder: (context, index) {
        final release = releases[index];
        return AdminSurfaceCard(
          onTap: () => open(release),
          padding: EdgeInsets.all(
            large ? AdminTokens.spacingMd : AdminTokens.spacingSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                release.versionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AdminTokens.spacingXxs),
              Text(
                '${release.sourceName} • ${release.releaseStatus}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (large) ...[
                const Spacer(),
                if (release.releaseDate != null) Text(release.releaseDate!),
              ],
            ],
          ),
        );
      },
    );
  }
}
