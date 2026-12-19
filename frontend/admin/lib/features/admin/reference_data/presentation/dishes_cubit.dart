import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/dish_repository.dart';
import '../domain/dish.dart';

class DishesState {
  const DishesState({this.dishes = const [], this.loading = false, this.error});

  final List<Dish> dishes;
  final bool loading;
  final String? error;
}

class DishesCubit extends Cubit<DishesState> {
  DishesCubit({required this.repository}) : super(const DishesState());

  final DishRepository repository;

  Future<void> load() async {
    emit(const DishesState(loading: true));
    try {
      emit(DishesState(dishes: await repository.list()));
    } catch (error) {
      emit(DishesState(error: error.toString()));
    }
  }

  Future<void> delete(Dish dish) async {
    try {
      await repository.delete(dish.dishId);
      await load();
    } catch (error) {
      emit(DishesState(dishes: state.dishes, error: error.toString()));
    }
  }
}
