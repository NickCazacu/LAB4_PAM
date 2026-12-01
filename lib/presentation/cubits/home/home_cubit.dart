import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/usecases/get_home_overview.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(
    this._getHomeOverview, {
    this.searchDebounce = const Duration(milliseconds: 300),
  }) : super(const HomeState());

  final GetHomeOverview _getHomeOverview;
  final Duration searchDebounce;
  Timer? _debounce;

  /// Loads (or reloads) the Home data from the API.
  ///
  /// The first load shows a full-screen spinner. A refresh keeps the current
  /// content visible; if it fails, the old data stays and only a message is
  /// shown (`errorMessage` with status success).
  Future<void> loadData() async {
    final hasData = state.data != null;
    emit(
      hasData
          ? state.copyWith(isRefreshing: true, errorMessage: () => null)
          : state.copyWith(
              status: HomeStatus.loading,
              errorMessage: () => null,
            ),
    );

    final result = await _getHomeOverview();
    if (isClosed) return;

    switch (result) {
      case Ok(:final value):
        _applyFilters(
          state.copyWith(
            data: value,
            isRefreshing: false,
            errorMessage: () => null,
          ),
        );
      case Err(:final failure) when hasData:
        emit(
          state.copyWith(
            isRefreshing: false,
            errorMessage: () => failure.message,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: HomeStatus.error,
            isRefreshing: false,
            errorMessage: () => failure.message,
          ),
        );
    }
  }

  void searchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () {
      _applyFilters(state.copyWith(query: query));
    });
  }

  /// Tapping the selected service again removes the filter.
  void selectService(String? serviceId) {
    final next = serviceId == state.serviceId ? null : serviceId;
    _applyFilters(state.copyWith(serviceId: () => next));
  }

  void changeSort(DoctorSort sort) {
    _applyFilters(state.copyWith(sort: sort));
  }

  void clearFilters() {
    _debounce?.cancel();
    _applyFilters(state.copyWith(query: '', serviceId: () => null));
  }

  void _applyFilters(HomeState next) {
    if (isClosed) return;
    if (next.data == null) return emit(next);

    final query = next.query.trim().toLowerCase();
    final doctors = next.allDoctors.where((doctor) {
      final matchesService =
          next.serviceId == null || doctor.serviceId == next.serviceId;
      final matchesQuery =
          query.isEmpty ||
          doctor.name.toLowerCase().contains(query) ||
          doctor.specialty.toLowerCase().contains(query) ||
          doctor.address.toLowerCase().contains(query);
      return matchesService && matchesQuery;
    }).toList();

    switch (next.sort) {
      case DoctorSort.nameAsc:
        doctors.sort((a, b) => _sortableName(a).compareTo(_sortableName(b)));
      case DoctorSort.nameDesc:
        doctors.sort((a, b) => _sortableName(b).compareTo(_sortableName(a)));
      case DoctorSort.distance:
        doctors.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    }

    emit(
      next.copyWith(
        status: doctors.isEmpty ? HomeStatus.empty : HomeStatus.success,
        visibleDoctors: doctors,
      ),
    );
  }

  /// "Dr. Sonja Litel" -> "sonja litel", so the title does not affect order.
  static String _sortableName(Doctor d) => d.name
      .replaceFirst(RegExp(r'^dr\.?\s*', caseSensitive: false), '')
      .toLowerCase();

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
