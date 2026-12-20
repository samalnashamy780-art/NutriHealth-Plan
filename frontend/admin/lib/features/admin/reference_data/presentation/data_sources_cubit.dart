import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/data_source_repository.dart';
import '../domain/data_source.dart';

class DataSourcesState {
  const DataSourcesState({
    this.page,
    this.loading = false,
    this.error,
    this.search = '',
    this.publisherType,
    this.sourceType,
  });

  final DataSourcePage? page;
  final bool loading;
  final String? error;
  final String search;
  final String? publisherType;
  final String? sourceType;
}

class DataSourcesCubit extends Cubit<DataSourcesState> {
  DataSourcesCubit({required this.repository})
    : super(const DataSourcesState());

  final DataSourceRepository repository;

  Future<void> load({int page = 1}) async {
    emit(
      DataSourcesState(
        page: state.page,
        loading: true,
        search: state.search,
        publisherType: state.publisherType,
        sourceType: state.sourceType,
      ),
    );
    try {
      final result = await repository.list(
        page: page,
        search: state.search,
        publisherType: state.publisherType,
        sourceType: state.sourceType,
      );
      emit(
        DataSourcesState(
          page: result,
          search: state.search,
          publisherType: state.publisherType,
          sourceType: state.sourceType,
        ),
      );
    } catch (error) {
      emit(
        DataSourcesState(
          page: state.page,
          error: error.toString(),
          search: state.search,
          publisherType: state.publisherType,
          sourceType: state.sourceType,
        ),
      );
    }
  }

  Future<void> setSearch(String search) async {
    emit(
      DataSourcesState(
        page: state.page,
        search: search,
        publisherType: state.publisherType,
        sourceType: state.sourceType,
      ),
    );
    await load();
  }

  Future<void> setPublisherType(String? publisherType) async {
    emit(
      DataSourcesState(
        page: state.page,
        search: state.search,
        publisherType: publisherType,
        sourceType: state.sourceType,
      ),
    );
    await load();
  }

  Future<void> setSourceType(String? sourceType) async {
    emit(
      DataSourcesState(
        page: state.page,
        search: state.search,
        publisherType: state.publisherType,
        sourceType: sourceType,
      ),
    );
    await load();
  }
}
