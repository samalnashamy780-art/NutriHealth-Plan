import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/food_group_repository.dart';
import 'food_groups_cubit.dart';

class FoodGroupsScreen extends StatelessWidget {
  const FoodGroupsScreen({required this.repository, super.key});

  final FoodGroupRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FoodGroupsCubit(repository: repository)..load(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Food groups'),
          actions: [
            IconButton(
              tooltip: 'Create',
              onPressed: () => context.go('/food-groups/new'),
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
                  onTap: () => context.go('/food-groups/edit', extra: group),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            context.go('/food-groups/edit', extra: group),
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
    );
  }
}
