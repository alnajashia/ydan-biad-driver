import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/branch_directory.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/repositories/driver_repository.dart';

part 'trips_state.dart';

/// The driver's trips (home summary + «رحلاتي») plus the branch
/// directory used to name their routes. One wide page is loaded
/// and status filtering happens locally.
class TripsCubit extends Cubit<TripsState> {
  TripsCubit(this._repository) : super(const TripsLoading());

  final DriverRepository _repository;

  Future<void> load() async {
    emit(const TripsLoading());
    await _fetch();
  }

  /// Pull-to-refresh: keeps the current content on failure.
  Future<void> refresh() async {
    if (state is! TripsLoaded) {
      await load();
      return;
    }
    await _fetch(keepOnError: true);
  }

  Future<void> _fetch({bool keepOnError = false}) async {
    final previous = state;
    final tripsResult = await _repository.trips();
    // Branch names are decoration for the route rows: a failed
    // reference fetch falls back to plain Arabic, never to an error or a raw id.
    final branchesResult = await _repository.branches();
    tripsResult.fold(
      (failure) {
        if (!keepOnError || previous is! TripsLoaded) {
          emit(TripsError(failure.message));
        }
      },
      (cached) => emit(
        TripsLoaded(
          trips: cached.data,
          staleAt: cached.isStale ? cached.fetchedAt : null,
          branches: branchesResult.fold(
            (_) => previous is TripsLoaded
                ? previous.branches
                : BranchDirectory.empty,
            (branches) => BranchDirectory.fromList(branches.data),
          ),
          filter: previous is TripsLoaded ? previous.filter : null,
          query: previous is TripsLoaded ? previous.query : '',
        ),
      ),
    );
  }

  void setQuery(String query) {
    final current = state;
    if (current is! TripsLoaded) return;
    emit(current.copyWith(query: query));
  }

  void setFilter(TripStatus? status) {
    final current = state;
    if (current is! TripsLoaded) return;
    emit(
      status == null
          ? current.copyWith(clearFilter: true)
          : current.copyWith(filter: status),
    );
  }
}
