import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/food_item_repository.dart';
import '../domain/food_item.dart';

class FoodItemsState {
  const FoodItemsState({
    this.items = const [],
    this.loading = false,
    this.error,
  });

  final List<FoodItem> items;
  final bool loading;
  final String? error;
}

class FoodItemsCubit extends Cubit<FoodItemsState> {
  FoodItemsCubit({required this.repository}) : super(const FoodItemsState());

  final FoodItemRepository repository;

  Future<void> load() async {
    emit(const FoodItemsState(loading: true));
    try {
      emit(FoodItemsState(items: await repository.list()));
    } catch (error) {
      emit(FoodItemsState(error: error.toString()));
    }
  }
}
