import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/data_release_repository.dart';
import '../domain/data_release.dart';

class DataReleasesState {
  const DataReleasesState({
    this.page,
    this.loading = false,
    this.error,
    this.search = '',
    this.releaseStatus,
  });

  final DataReleasePage? page;
  final bool loading;
  final String? error;
  final String search;
  final String? releaseStatus;
}

class DataReleasesCubit extends Cubit<DataReleasesState> {
  DataReleasesCubit({required this.repository})
    : super(const DataReleasesState());

  final DataReleaseRepository repository;

  Future<void> load({int page = 1}) async {
    emit(
      DataReleasesState(
        page: state.page,
        loading: true,
        search: state.search,
        releaseStatus: state.releaseStatus,
      ),
    );
    try {
      final result = await repository.list(
        page: page,
        search: state.search,
        releaseStatus: state.releaseStatus,
      );
      emit(
        DataReleasesState(
          page: result,
          search: state.search,
          releaseStatus: state.releaseStatus,
        ),
      );
    } catch (error) {
      emit(
        DataReleasesState(
          page: state.page,
          error: error.toString(),
          search: state.search,
          releaseStatus: state.releaseStatus,
        ),
      );
    }
  }

  Future<void> setSearch(String search) async {
    emit(
      DataReleasesState(
        page: state.page,
        search: search,
        releaseStatus: state.releaseStatus,
      ),
    );
    await load();
  }

  Future<void> setStatus(String? releaseStatus) async {
    emit(
      DataReleasesState(
        page: state.page,
        search: state.search,
        releaseStatus: releaseStatus,
      ),
    );
    await load();
  }
}
