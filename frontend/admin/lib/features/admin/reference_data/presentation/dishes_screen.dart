import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/dish_repository.dart';
import 'dishes_cubit.dart';

class DishesScreen extends StatelessWidget {
  const DishesScreen({required this.repository, super.key});

  final DishRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DishesCubit(repository: repository)..load(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dishes'),
          actions: [
            IconButton(
              tooltip: 'Create',
              onPressed: () => context.go('/dishes/new'),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        body: BlocBuilder<DishesCubit, DishesState>(
          builder: (context, state) {
            if (state.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.error != null) {
              return Center(child: Text(state.error!));
            }
            if (state.dishes.isEmpty) {
              return const Center(child: Text('No dishes'));
            }
            return ListView.builder(
              itemCount: state.dishes.length,
              itemBuilder: (context, index) {
                final dish = state.dishes[index];
                final average = dish.ratingAverage == null
                    ? 'No ratings'
                    : dish.ratingAverage!.toStringAsFixed(2);
                return ListTile(
                  title: Text(dish.nameAr),
                  subtitle: Text(
                    '${dish.dishCode ?? '-'} • rating $average (${dish.ratingCount})',
                  ),
                  onTap: () => context.go('/dishes/edit', extra: dish),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            context.go('/dishes/edit', extra: dish),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () =>
                            context.read<DishesCubit>().delete(dish),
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
