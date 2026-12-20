import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/data_source_repository.dart';
import '../domain/data_source.dart';
import 'data_sources_cubit.dart';

class DataSourcesScreen extends StatelessWidget {
  const DataSourcesScreen({required this.repository, super.key});

  final DataSourceRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DataSourcesCubit(repository: repository)..load(),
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
                                  labelText: AdminStrings.searchDataSources(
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
                                initialValue: state.sourceType ?? '',
                                decoration: InputDecoration(
                                  labelText: AdminStrings.dataSourceType(
                                    locale,
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      AdminStrings.allSourceTypes(locale),
                                    ),
                                  ),
                                  ...DataSource.sourceTypes.map(
                                    (type) => DropdownMenuItem(
                                      value: type,
                                      child: Text(
                                        AdminStrings.sourceTypeName(
                                          locale,
                                          type,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (value) => cubit.setSourceType(
                                  value == null || value.isEmpty ? null : value,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                initialValue: state.publisherType ?? '',
                                decoration: InputDecoration(
                                  labelText:
                                      AdminStrings.dataSourcePublisherType(
                                        locale,
                                      ),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      AdminStrings.allPublisherTypes(locale),
                                    ),
                                  ),
                                  ...DataSource.publisherTypes.map(
                                    (type) => DropdownMenuItem(
                                      value: type,
                                      child: Text(
                                        AdminStrings.publisherTypeName(
                                          locale,
                                          type,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (value) => cubit.setPublisherType(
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
                            state.error ?? AdminStrings.noDataSources(locale),
                          ),
                        ),
                      )
                    else if (state.page!.sources.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(AdminStrings.noDataSources(locale)),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.builder(
                          itemCount: state.page!.sources.length,
                          itemBuilder: (context, index) {
                            final source = state.page!.sources[index];
                            final details =
                                [
                                  source.sourceCode,
                                  source.publisher,
                                  AdminStrings.sourceTypeName(
                                    locale,
                                    source.sourceType,
                                  ),
                                ].whereType<String>().where(
                                  (value) => value.isNotEmpty,
                                );

                            return ListTile(
                              title: Text(source.sourceName),
                              subtitle: Text(details.join(' • ')),
                              trailing: source.publicationYear == null
                                  ? null
                                  : Text('${source.publicationYear}'),
                              onTap: () async {
                                final saved = await context.push<bool>(
                                  '/data-sources/edit',
                                  extra: source,
                                );
                                if (saved == true && context.mounted) {
                                  context.read<DataSourcesCubit>().load(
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
