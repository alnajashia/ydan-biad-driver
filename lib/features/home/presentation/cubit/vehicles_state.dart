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
  const VehiclesLoaded(this.vehicles);

  /// My vehicles from GET /driver/vehicle — possibly empty.
  final List<Vehicle> vehicles;

  @override
  List<Object?> get props => [vehicles];
}
