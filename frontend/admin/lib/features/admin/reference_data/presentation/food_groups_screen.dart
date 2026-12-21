import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/food_group_repository.dart';
import '../domain/food_group.dart';
import 'food_groups_cubit.dart';

class FoodGroupsScreen extends StatelessWidget {
  const FoodGroupsScreen({required this.repository, super.key});

  final FoodGroupRepository repository;

  Future<void> _openEditor(BuildContext context, {FoodGroup? group}) async {
    final saved = await context.push<bool>(
      group == null ? '/food-groups/new' : '/food-groups/edit',
      extra: group,
    );
    if (saved == true && context.mounted) {
      await context.read<FoodGroupsCubit>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FoodGroupsCubit(repository: repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Food groups'),
            actions: [
              IconButton(
                tooltip: 'Create',
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: BlocBuilder<FoodGroupsCubit, FoodGroupsState>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.error != null) {
                return Center(child: Text(state.error!));
              }
              if (state.groups.isEmpty) {
                return const Center(child: Text('No food groups'));
              }
              return ListView.builder(
                itemCount: state.groups.length,
                itemBuilder: (context, index) {
                  final group = state.groups[index];
                  return ListTile(
                    title: Text(group.nameAr),
                    subtitle: Text(
                      '${group.groupCode} • order ${group.displayOrder}',
                    ),
                    onTap: () => _openEditor(context, group: group),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openEditor(context, group: group),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () =>
                              context.read<FoodGroupsCubit>().delete(group),
                        ),
                      ],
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
