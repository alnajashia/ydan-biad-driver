import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/driver_repository.dart';

part 'vehicles_state.dart';

/// The driver's own vehicles («سيارات»): list, add, and the only
/// two edits he may make after adding — الحمولة القصوى and
/// تعمل/لا تعمل. Plate, type, model and year never change here.
class VehiclesCubit extends Cubit<VehiclesState> {
  VehiclesCubit(this._repository) : super(const VehiclesLoading());

  final DriverRepository _repository;

  Future<void> load() async {
    emit(const VehiclesLoading());
    final result = await _repository.vehicles();
    result.fold(
      (failure) => emit(VehiclesError(failure.message)),
      (cached) => emit(
        VehiclesLoaded(
          cached.data,
          staleAt: cached.isStale ? cached.fetchedAt : null,
        ),
      ),
    );
  }

  Future<void> refresh() async {
    final result = await _repository.vehicles();
    result.fold(
      (failure) {
        if (state is! VehiclesLoaded) emit(VehiclesError(failure.message));
      },
      (cached) => emit(
        VehiclesLoaded(
          cached.data,
          staleAt: cached.isStale ? cached.fetchedAt : null,
        ),
      ),
    );
  }

  /// Vehicle-type catalog for the add form (bundled fallback).
  Future<List<VehicleTypeOption>> vehicleTypes() async {
    final result = await _repository.vehicleTypes();
    return result.fold((_) => VehicleTypeOption.fallback, (types) => types);
  }

  /// Adds a vehicle; returns the failure (with field errors) or
  /// null on success, when the new vehicle joins the list.
  Future<Failure?> addVehicle({
    required String typeCode,
    required String model,
    int? year,
    required String plateNumber,
    required VehicleStatus status,
    required double maxLoadKg,
  }) async {
    final result = await _repository.addVehicle(
      typeCode: typeCode,
      model: model,
      year: year,
      plateNumber: plateNumber,
      status: status,
      maxLoadKg: maxLoadKg,
    );
    return result.fold((failure) => failure, (vehicle) {
      final current = state;
      if (current is VehiclesLoaded) {
        emit(
          current.copyWith(
            vehicles: [...current.vehicles, vehicle],
            clearStale: true,
          ),
        );
      } else {
        emit(VehiclesLoaded([vehicle]));
      }
      return null;
    });
  }

  /// Edits الحمولة القصوى and/or تعمل/لا تعمل of one vehicle.
  Future<Failure?> updateVehicle(
    int id, {
    double? maxLoadKg,
    VehicleStatus? status,
  }) async {
    final result = await _repository.updateVehicle(
      id,
      maxLoadKg: maxLoadKg,
      status: status,
    );
    return result.fold((failure) => failure, (vehicle) {
      _replace(vehicle);
      return null;
    });
  }

  /// تعمل ⇄ لا تعمل from the card switch. Other working
  /// vehicles are untouched — many may work at once.
  Future<Failure?> toggleStatus(Vehicle vehicle) async {
    final current = state;
    if (current is VehiclesLoaded && current.busyIds.contains(vehicle.id)) {
      return null;
    }
    if (current is VehiclesLoaded) {
      emit(current.copyWith(busyIds: {...current.busyIds, vehicle.id}));
    }
    final failure = await updateVehicle(
      vehicle.id,
      status: vehicle.isWorking ? VehicleStatus.inactive : VehicleStatus.active,
    );
    final after = state;
    if (after is VehiclesLoaded) {
      emit(after.copyWith(busyIds: {...after.busyIds}..remove(vehicle.id)));
    }
    return failure;
  }

  void _replace(Vehicle vehicle) {
    final current = state;
    if (current is! VehiclesLoaded) return;
    emit(
      current.copyWith(
        vehicles: [
          for (final v in current.vehicles)
            if (v.id == vehicle.id) vehicle else v,
        ],
      ),
    );
  }
}
