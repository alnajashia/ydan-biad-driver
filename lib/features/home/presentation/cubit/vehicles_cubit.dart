import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/driver_repository.dart';

part 'vehicles_state.dart';

/// The driver's vehicles («سيارات») from GET /driver/vehicle.
class VehiclesCubit extends Cubit<VehiclesState> {
  VehiclesCubit(this._repository) : super(const VehiclesLoading());

  final DriverRepository _repository;

  Future<void> load() async {
    emit(const VehiclesLoading());
    final result = await _repository.vehicles();
    result.fold(
      (failure) => emit(VehiclesError(failure.message)),
      (vehicles) => emit(VehiclesLoaded(vehicles)),
    );
  }

  Future<void> refresh() async {
    final result = await _repository.vehicles();
    result.fold(
      (failure) {
        if (state is! VehiclesLoaded) emit(VehiclesError(failure.message));
      },
      (vehicles) => emit(VehiclesLoaded(vehicles)),
    );
  }
}
