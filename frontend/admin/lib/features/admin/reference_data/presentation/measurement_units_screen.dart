import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/measurement_unit_repository.dart';
import 'measurement_units_cubit.dart';

class MeasurementUnitsScreen extends StatelessWidget {
  const MeasurementUnitsScreen({required this.repository, super.key});

  final MeasurementUnitRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MeasurementUnitsCubit(repository: repository)..load(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Measurement units'),
          actions: [
            IconButton(
              tooltip: 'Import CSV',
              onPressed: () => context.go('/measurement-units/import'),
              icon: const Icon(Icons.upload_file),
            ),
            IconButton(
              tooltip: 'Create',
              onPressed: () => context.go('/measurement-units/new'),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        body: BlocBuilder<MeasurementUnitsCubit, MeasurementUnitsState>(
          builder: (context, state) {
            if (state.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.error != null) {
              return Center(child: Text(state.error!));
            }
            if (state.units.isEmpty) {
              return const Center(child: Text('No measurement units'));
            }

            return ListView.builder(
              itemCount: state.units.length,
              itemBuilder: (context, index) {
                final unit = state.units[index];
                return ListTile(
                  title: Text(unit.nameAr),
                  subtitle: Text('${unit.unitCode} • ${unit.dimension}'),
                  trailing: Text(unit.symbol),
                  onTap: () =>
                      context.go('/measurement-units/edit', extra: unit),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
