import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/food_group_repository.dart';
import '../domain/food_group.dart';

class FoodGroupsState {
  const FoodGroupsState({
    this.groups = const [],
    this.loading = false,
    this.error,
  });

  final List<FoodGroup> groups;
  final bool loading;
  final String? error;
}

class FoodGroupsCubit extends Cubit<FoodGroupsState> {
  FoodGroupsCubit({required this.repository}) : super(const FoodGroupsState());

  final FoodGroupRepository repository;

  Future<void> load() async {
    emit(const FoodGroupsState(loading: true));
    try {
      emit(FoodGroupsState(groups: await repository.list()));
    } catch (error) {
      emit(FoodGroupsState(error: error.toString()));
    }
  }

  Future<void> delete(FoodGroup group) async {
    try {
      await repository.delete(group.foodGroupId);
      await load();
    } catch (error) {
      emit(FoodGroupsState(groups: state.groups, error: error.toString()));
    }
  }
}
