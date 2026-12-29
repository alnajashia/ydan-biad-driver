part of 'vehicles_cubit.dart';

sealed class VehiclesState extends Equatable {
  const VehiclesState();

  @override
  List<Object?> get props => [];
}

class VehiclesLoading extends VehiclesState {
  const VehiclesLoading();
}

class VehiclesError extends VehiclesState {
  const VehiclesError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class VehiclesLoaded extends VehiclesState {
  const VehiclesLoaded(this.vehicles, {this.busyIds = const {}, this.staleAt});

  /// My vehicles from GET /driver/vehicles — possibly empty.
  /// Any number may be تعمل at the same time.
  final List<Vehicle> vehicles;

  /// Vehicles with a status toggle in flight (switch disabled).
  final Set<int> busyIds;

  /// Set when this list came from the offline cache.
  final DateTime? staleAt;

  VehiclesLoaded copyWith({
    List<Vehicle>? vehicles,
    Set<int>? busyIds,
    DateTime? staleAt,
    bool clearStale = false,
  }) => VehiclesLoaded(
    vehicles ?? this.vehicles,
    busyIds: busyIds ?? this.busyIds,
    staleAt: clearStale ? null : (staleAt ?? this.staleAt),
  );

  @override
  List<Object?> get props => [vehicles, busyIds, staleAt];
}
