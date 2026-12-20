import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/data_release_repository.dart';
import '../domain/data_release.dart';
import 'data_releases_cubit.dart';

class DataReleasesScreen extends StatelessWidget {
  const DataReleasesScreen({required this.repository, super.key});

  final DataReleaseRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DataReleasesCubit(repository: repository)..load(),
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
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AdminTokens.spacingMd),
                      child: AdminSurfaceCard(
                        child: Wrap(
                          spacing: AdminTokens.spacingMd,
                          runSpacing: AdminTokens.spacingMd,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 320,
                              child: TextField(
                                decoration: InputDecoration(
                                  labelText: AdminStrings.searchDataReleases(
                                    locale,
                                  ),
                                  prefixIcon: const Icon(Icons.search),
                                ),
                                onSubmitted: cubit.setSearch,
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                initialValue: state.releaseStatus ?? '',
                                decoration: InputDecoration(
                                  labelText: AdminStrings.allReleaseStatuses(
                                    locale,
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      AdminStrings.allReleaseStatuses(locale),
                                    ),
                                  ),
                                  ...DataRelease.statuses.map(
                                    (status) => DropdownMenuItem(
                                      value: status,
                                      child: Text(
                                        AdminStrings.releaseStatusName(
                                          locale,
                                          status,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (value) => cubit.setStatus(
                                  value == null || value.isEmpty ? null : value,
                                ),
                              ),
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
                            state.error ?? AdminStrings.noDataReleases(locale),
                          ),
                        ),
                      )
                    else if (state.page!.releases.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(AdminStrings.noDataReleases(locale)),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.builder(
                          itemCount: state.page!.releases.length,
                          itemBuilder: (context, index) {
                            final release = state.page!.releases[index];
                            return ListTile(
                              title: Text(
                                '${release.sourceName} • ${release.versionLabel}',
                              ),
                              subtitle: Text(
                                '${release.sourceCode ?? ''} • '
                                '${AdminStrings.releaseStatusName(locale, release.releaseStatus)}'
                                '${release.releaseDate == null ? '' : ' • ${release.releaseDate}'}',
                              ),
                              onTap: () async {
                                final saved = await context.push<bool>(
                                  '/data-releases/edit',
                                  extra: release,
                                );
                                if (saved == true && context.mounted) {
                                  context.read<DataReleasesCubit>().load(
                                    page: state.page!.currentPage,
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
