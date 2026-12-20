import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/nutrient_repository.dart';
import '../domain/nutrient.dart';
import 'nutrients_cubit.dart';

class NutrientsScreen extends StatelessWidget {
  const NutrientsScreen({required this.repository, super.key});

  final NutrientRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NutrientsCubit(repository: repository)..load(),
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
                                  labelText:
                                      AdminStrings.searchNutrients(locale),
                                  prefixIcon: const Icon(Icons.search),
                                ),
                                onSubmitted: cubit.setSearch,
                              ),
                            ),
                            SizedBox(
                              width: 220,
                              child: DropdownButtonFormField<String>(
                                initialValue: state.nutrientGroup ?? '',
                                decoration: InputDecoration(
                                  labelText:
                                      AdminStrings.nutrientGroup(locale),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(AdminStrings.allGroups(locale)),
                                  ),
                                  ...Nutrient.groups.map(
                                    (group) => DropdownMenuItem(
                                      value: group,
                                      child: Text(
                                        AdminStrings.nutrientGroupName(
                                          locale,
                                          group,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (value) => cubit.setGroup(
                                  value == null || value.isEmpty ? null : value,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 180,
                              child: DropdownButtonFormField<String>(
                                initialValue: state.isActive == null
                                    ? ''
                                    : '${state.isActive}',
                                decoration: InputDecoration(
                                  labelText: AdminStrings.active(locale),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(
                                      AdminStrings.allStatuses(locale),
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'true',
                                    child: Text(AdminStrings.active(locale)),
                                  ),
                                  DropdownMenuItem(
                                    value: 'false',
                                    child: Text(AdminStrings.inactive(locale)),
                                  ),
                                ],
                                onChanged: (value) => cubit.setActive(
                                  value == null || value.isEmpty
                                      ? null
                                      : value == 'true',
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
                            state.error ?? AdminStrings.noNutrients(locale),
                          ),
                        ),
                      )
                    else if (state.page!.nutrients.isEmpty)
                      Expanded(
                        child: Center(child: Text(AdminStrings.noNutrients(locale))),
                      )
                    else
                      Expanded(
                        child: ListView.builder(
                          itemCount: state.page!.nutrients.length,
                          itemBuilder: (context, index) {
                            final nutrient = state.page!.nutrients[index];
                            return ListTile(
                              title: Text(nutrient.nameAr),
                              subtitle: Text(
                                '${nutrient.nutrientCode} • '
                                '${AdminStrings.nutrientGroupName(locale, nutrient.nutrientGroup)} • '
                                '${nutrient.measurementUnit.symbol}',
                              ),
                              trailing: Text(
                                nutrient.isActive
                                    ? AdminStrings.active(locale)
                                    : AdminStrings.inactive(locale),
                              ),
                              onTap: () async {
                                final saved = await context.push<bool>(
                                  '/nutrients/edit',
                                  extra: nutrient,
                                );
                                if (saved == true && context.mounted) {
                                  context.read<NutrientsCubit>().load(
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
