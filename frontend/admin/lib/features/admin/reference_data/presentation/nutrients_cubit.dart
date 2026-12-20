import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/nutrient_repository.dart';
import '../domain/nutrient.dart';

class NutrientsState {
  const NutrientsState({
    this.page,
    this.loading = false,
    this.error,
    this.search = '',
    this.nutrientGroup,
    this.isActive,
  });

  final NutrientPage? page;
  final bool loading;
  final String? error;
  final String search;
  final String? nutrientGroup;
  final bool? isActive;
}

class NutrientsCubit extends Cubit<NutrientsState> {
  NutrientsCubit({required this.repository}) : super(const NutrientsState());

  final NutrientRepository repository;

  Future<void> load({int page = 1}) async {
    emit(
      NutrientsState(
        page: state.page,
        loading: true,
        search: state.search,
        nutrientGroup: state.nutrientGroup,
        isActive: state.isActive,
      ),
    );
    try {
      final result = await repository.list(
        page: page,
        search: state.search,
        nutrientGroup: state.nutrientGroup,
        isActive: state.isActive,
      );
      emit(
        NutrientsState(
          page: result,
          search: state.search,
          nutrientGroup: state.nutrientGroup,
          isActive: state.isActive,
        ),
      );
    } catch (error) {
      emit(
        NutrientsState(
          page: state.page,
          error: error.toString(),
          search: state.search,
          nutrientGroup: state.nutrientGroup,
          isActive: state.isActive,
        ),
      );
    }
  }

  Future<void> setSearch(String search) async {
    emit(
      NutrientsState(
        page: state.page,
        search: search,
        nutrientGroup: state.nutrientGroup,
        isActive: state.isActive,
      ),
    );
    await load();
  }

  Future<void> setGroup(String? nutrientGroup) async {
    emit(
      NutrientsState(
        page: state.page,
        search: state.search,
        nutrientGroup: nutrientGroup,
        isActive: state.isActive,
      ),
    );
    await load();
  }

  Future<void> setActive(bool? isActive) async {
    emit(
      NutrientsState(
        page: state.page,
        search: state.search,
        nutrientGroup: state.nutrientGroup,
        isActive: isActive,
      ),
    );
    await load();
  }
}
