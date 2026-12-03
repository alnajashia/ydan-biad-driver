import 'package:equatable/equatable.dart';

/// A branch from the public reference data
/// (GET /customer/reference/branches) — used to resolve the branch
/// ids on a [DriverTrip] into display names.
class BranchRef extends Equatable {
  const BranchRef({required this.id, required this.name, this.cityName});

  final int id;
  final String name;
  final String? cityName;

  /// «صنعاء» when the branch is named after its city; otherwise
  /// «فرع {name} — {city}» so the route stays unambiguous.
  String get displayName {
    final city = cityName;
    if (city != null && city.isNotEmpty && city != name) {
      return '$name — $city';
    }
    return name;
  }

  factory BranchRef.fromJson(Map<String, dynamic> json) {
    final city = json['city'];
    return BranchRef(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      cityName: city is Map ? city['name']?.toString() : null,
    );
  }

  @override
  List<Object?> get props => [id, name, cityName];
}
