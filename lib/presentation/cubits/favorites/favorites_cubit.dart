import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../domain/entities/doctor.dart';
import '../../../domain/usecases/set_favorite.dart';

class FavoritesState extends Equatable {
  const FavoritesState({
    this.ids = const {},
    this.pendingIds = const {},
    this.errorMessage,
    this.errorCount = 0,
  });

  final Set<String> ids;

  /// Doctors whose save request is still running.
  final Set<String> pendingIds;

  /// Last error; [errorCount] changes on every error so listeners fire even
  /// when the same message repeats.
  final String? errorMessage;
  final int errorCount;

  bool contains(String doctorId) => ids.contains(doctorId);

  FavoritesState copyWith({
    Set<String>? ids,
    Set<String>? pendingIds,
    String? errorMessage,
  }) => FavoritesState(
    ids: ids ?? this.ids,
    pendingIds: pendingIds ?? this.pendingIds,
    errorMessage: errorMessage ?? this.errorMessage,
    errorCount: errorMessage == null ? errorCount : errorCount + 1,
  );

  @override
  List<Object?> get props => [ids, pendingIds, errorMessage, errorCount];
}

/// Favorites start from the `isFavorite` flag sent by the API; the user's
/// choices are saved through the repository.
///
/// Toggling uses an **optimistic update**: the heart changes immediately,
/// then the change is saved; if saving fails the change is rolled back and
/// an error message is emitted.
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit(this._setFavorite) : super(const FavoritesState());

  final SetFavorite _setFavorite;

  /// Takes the favorite flags from freshly loaded data. Doctors with a
  /// request in flight, and doctors missing from [doctors] (e.g. the doctor
  /// of the Home appointment), keep their local value.
  void syncFrom(List<Doctor> doctors) {
    final loaded = {for (final d in doctors) d.id};
    final ids = <String>{
      ...state.ids.where((id) => !loaded.contains(id)),
      for (final d in doctors)
        if (state.pendingIds.contains(d.id)
            ? state.ids.contains(d.id)
            : d.isFavorite)
          d.id,
    };
    emit(state.copyWith(ids: ids));
  }

  Future<void> toggle(String doctorId) async {
    if (state.pendingIds.contains(doctorId)) return;
    final previous = state.ids;
    final makeFavorite = !previous.contains(doctorId);

    emit(
      state.copyWith(
        ids: makeFavorite
            ? {...previous, doctorId}
            : ({...previous}..remove(doctorId)),
        pendingIds: {...state.pendingIds, doctorId},
      ),
    );

    final result = await _setFavorite(doctorId, value: makeFavorite);
    if (isClosed) return;
    final pending = {...state.pendingIds}..remove(doctorId);

    switch (result) {
      case Ok():
        emit(state.copyWith(pendingIds: pending));
      case Err(:final failure):
        final rolledBack = {...state.ids};
        makeFavorite ? rolledBack.remove(doctorId) : rolledBack.add(doctorId);
        emit(
          state.copyWith(
            ids: rolledBack,
            pendingIds: pending,
            errorMessage: 'Could not update favorites. ${failure.message}',
          ),
        );
    }
  }
}
