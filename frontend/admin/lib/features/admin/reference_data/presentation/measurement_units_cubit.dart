import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/measurement_unit_repository.dart';
import '../domain/measurement_unit.dart';

class MeasurementUnitsState {
  const MeasurementUnitsState({
    this.units = const [],
    this.isLoading = false,
    this.error,
  });

  final List<MeasurementUnit> units;
  final bool isLoading;
  final String? error;
}

class MeasurementUnitsCubit extends Cubit<MeasurementUnitsState> {
  MeasurementUnitsCubit({required this.repository})
    : super(const MeasurementUnitsState());

  final MeasurementUnitRepository repository;

  Future<void> load() async {
    emit(const MeasurementUnitsState(isLoading: true));
    try {
      emit(MeasurementUnitsState(units: await repository.list()));
    } catch (error) {
      emit(MeasurementUnitsState(error: error.toString()));
    }
  }
}
