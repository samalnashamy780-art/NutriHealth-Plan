import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../data/measurement_unit_repository.dart';
import '../domain/measurement_unit.dart';
import 'measurement_units_cubit.dart';

class MeasurementUnitsScreen extends StatelessWidget {
  const MeasurementUnitsScreen({required this.repository, super.key});

  final MeasurementUnitRepository repository;

  Future<void> _openEditor(
    BuildContext context, {
    MeasurementUnit? unit,
  }) async {
    final saved = await context.push<bool>(
      unit == null ? '/measurement-units/new' : '/measurement-units/edit',
      extra: unit,
    );
    if (saved == true && context.mounted) {
      await context.read<MeasurementUnitsCubit>().load();
    }
  }

  Future<void> _openImport(BuildContext context) async {
    await context.push<void>('/measurement-units/import');
    if (context.mounted) {
      await context.read<MeasurementUnitsCubit>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MeasurementUnitsCubit(repository: repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Measurement units'),
            actions: [
              IconButton(
                tooltip: 'Import CSV',
                onPressed: () => _openImport(context),
                icon: const Icon(Icons.upload_file),
              ),
              IconButton(
                tooltip: 'Create',
                onPressed: () => _openEditor(context),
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
                    onTap: () => _openEditor(context, unit: unit),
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
