import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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
                return Center(child: Text(state.error!));
              }
              if (state.items.isEmpty) {
                return const Center(child: Text('No food items'));
              }
              return ListView.builder(
                itemCount: state.items.length,
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  return ListTile(
                    title: Text(item.nameAr),
                    subtitle: Text(
                      '${item.foodCode ?? '-'} • ${item.foodGroupNameAr ?? 'Unassigned'}'
                      ' • release ${item.dataReleaseVersion}'
                      '${item.isActive ? '' : ' • inactive'}',
                    ),
                    onTap: () => _openEditor(context, item: item),
                    trailing: IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openEditor(context, item: item),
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
