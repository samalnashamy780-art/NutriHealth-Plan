import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/food_item_repository.dart';
import '../domain/food_item.dart';
import 'food_items_cubit.dart';

class FoodItemsScreen extends StatelessWidget {
  const FoodItemsScreen({required this.repository, super.key});

  final FoodItemRepository repository;

  Future<void> _openEditor(BuildContext context, {FoodItem? item}) async {
    final saved = await context.push<bool>(
      item == null ? '/food-items/new' : '/food-items/edit',
      extra: item,
    );
    if (saved == true && context.mounted) {
      await context.read<FoodItemsCubit>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FoodItemsCubit(repository: repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Food items'),
            actions: [
              IconButton(
                tooltip: 'Create',
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: BlocBuilder<FoodItemsCubit, FoodItemsState>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.error != null) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.all(AdminTokens.spacingMd),
                      child: AdminSurfaceCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: AdminTokens.spacingSm),
                            Expanded(child: Text(state.error!)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              if (state.items.isEmpty) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.all(AdminTokens.spacingMd),
                      child: AdminSurfaceCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.no_food_outlined,
                              size: 40,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: AdminTokens.spacingSm),
                            Text(
                              'No food items',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AdminTokens.spacingMd),
                            AdminPrimaryButton(
                              label: 'Create food item',
                              icon: Icons.add,
                              onPressed: () => _openEditor(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                itemCount: state.items.length,
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  final releaseTone = switch (item.releaseStatus
                      .toLowerCase()) {
                    'draft' => AdminStatusTone.warning,
                    'published' => AdminStatusTone.success,
                    'archived' => AdminStatusTone.neutral,
                    'rejected' => AdminStatusTone.error,
                    _ => AdminStatusTone.info,
                  };
                  final releaseIcon = switch (item.releaseStatus
                      .toLowerCase()) {
                    'draft' => Icons.edit_note_outlined,
                    'published' => Icons.check_circle_outline,
                    'archived' => Icons.archive_outlined,
                    'rejected' => Icons.block_outlined,
                    _ => Icons.info_outline,
                  };

                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: AdminTokens.spacingSm,
                    ),
                    child: AdminSurfaceCard(
                      padding: const EdgeInsets.all(AdminTokens.spacingMd),
                      onTap: () => _openEditor(context, item: item),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.nameAr,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: AdminTokens.spacingXxs),
                                Text(
                                  '${item.foodCode ?? 'No code'} • '
                                  '${item.foodGroupNameAr ?? 'Unassigned'}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                                const SizedBox(height: AdminTokens.spacingSm),
                                Wrap(
                                  spacing: AdminTokens.spacingXs,
                                  runSpacing: AdminTokens.spacingXs,
                                  children: [
                                    AdminStatusBadge(
                                      label:
                                          '${item.dataReleaseVersion} · '
                                          '${item.releaseStatus}',
                                      icon: releaseIcon,
                                      tone: releaseTone,
                                    ),
                                    AdminStatusBadge(
                                      label: item.isActive
                                          ? 'Active'
                                          : 'Inactive',
                                      icon: item.isActive
                                          ? Icons.check_circle_outline
                                          : Icons.pause_circle_outline,
                                      tone: item.isActive
                                          ? AdminStatusTone.success
                                          : AdminStatusTone.neutral,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AdminTokens.spacingXs),
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _openEditor(context, item: item),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
