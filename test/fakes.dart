import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
import 'package:ydan_biad_driver/core/offline/cached_data.dart';
import 'package:ydan_biad_driver/core/utils/result.dart';
import 'package:ydan_biad_driver/features/auth/auth.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/notifications/notifications.dart';
import 'package:ydan_biad_driver/features/theme/theme_injection.dart';

/// The signed-in driver used across the widget tests.
const AppUser kDriverUser = AppUser(
  id: 7,
  fullName: 'محمد أحمد السائق',
  phone: '777123456',
  gender: Gender.male,
  status: UserStatus.active,
  role: UserRole.driver,
);

/// Branch reference data, as GET /customer/reference/branches
/// returns it (branch named after its city).
const List<BranchRef> kBranches = [
  BranchRef(id: 1, name: 'صنعاء', cityName: 'صنعاء'),
  BranchRef(id: 2, name: 'تعز', cityName: 'تعز'),
  BranchRef(id: 3, name: 'عمران', cityName: 'عمران'),
  // A second branch inside Sanaa — same-city transfer trips run
  // between branch 1 and branch 4.
  BranchRef(id: 4, name: 'حدة', cityName: 'صنعاء'),
];

/// A branch-to-branch transfer trip exactly as the backend's
/// `BranchTransferTripResource` serializes it for the assigned
/// driver (one shipment, same city, no vehicle by default).
Map<String, dynamic> transferTripJson({
  required int id,
  required String number,
  required String status,
  int sourceBranchId = 1,
  int destinationBranchId = 4,
  int shipmentsCount = 1,
  String? transferCode,
}) {
  return {
    'id': id,
    'trip_id': id,
    'trip_number': number,
    'kind': 'branch_transfer_trip',
    'task_kind': 'branch_transfer_trip',
    'status': status,
    'assignee_type': 'driver',
    'courier_user_id': null,
    'driver_user_id': 7,
    'vehicle_id': null,
    'source_branch_id': sourceBranchId,
    'destination_branch_id': destinationBranchId,
    'source_branch': {'id': sourceBranchId, 'name': 'صنعاء'},
    'destination_branch': {'id': destinationBranchId, 'name': 'حدة'},
    'shipments_count': shipmentsCount,
    'shipments': [
      for (var i = 1; i <= shipmentsCount; i++)
        {
          'id': id * 100 + i,
          'tracking_number': 'YB-${12600 + i}',
          'status': switch (status) {
            'scheduled' => 'at_source_branch',
            'completed' => 'at_destination_branch',
            _ => 'in_transit',
          },
          'total_weight': 2.5,
          'is_same_city': true,
        },
    ],
    'transfer_code': ?transferCode,
    'started_at': status == 'scheduled'
        ? null
        : DateTime.now().toIso8601String(),
    'completed_at': status == 'completed'
        ? DateTime.now().toIso8601String()
        : null,
    'notes': null,
    'created_at': DateTime.now().toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}

/// A trip exactly as the backend's `TripResource` serializes it.
Map<String, dynamic> tripJson({
  required int id,
  required String number,
  required String status,
  int sourceBranchId = 1,
  int destinationBranchId = 2,
  int shipmentsCount = 3,
  double totalWeight = 6.8,
  bool withShipments = false,
  DateTime? createdAt,
  String? tripCode,
  bool driverChecked = false,
}) {
  return {
    'id': id,
    'trip_number': number,
    'source_branch_id': sourceBranchId,
    'destination_branch_id': destinationBranchId,
    'driver_user_id': 7,
    'created_by_employee_id': 3,
    'vehicle_id': 11,
    'status': status,
    'trip_code': ?tripCode,
    'driver_checked': ?(driverChecked ? true : null),
    'departed_at': status == 'in_progress' || status == 'completed'
        ? DateTime.now().toIso8601String()
        : null,
    'arrived_at': status == 'completed'
        ? DateTime.now().toIso8601String()
        : null,
    'notes': null,
    'shipments_count': shipmentsCount,
    'total_weight': totalWeight,
    if (withShipments)
      'shipments': [
        for (var i = 1; i <= shipmentsCount; i++)
          {
            'id': id * 100 + i,
            'tracking_number': 'YB-${12500 + i}',
            'status': switch (status) {
              'scheduled' => 'at_source_branch',
              'completed' => 'at_destination_branch',
              _ => 'in_transit',
            },
            'total_weight': 2.0,
          },
      ],
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}

DriverTrip tripFromJson(Map<String, dynamic> json) => DriverTrip.fromJson(json);

/// Auth fake: [sessionUser] is what a restored session yields;
/// [loginUser] / [loginFailure] steer the login call.
class FakeAuthRepository implements AuthRepository {
  AppUser? sessionUser;
  AppUser? loginUser;
  Failure? loginFailure;
  int logoutCalls = 0;

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async {
    if (loginFailure != null) return ResultFailure(loginFailure!);
    final user = loginUser ?? sessionUser;
    if (user == null) {
      return const ResultFailure(ServerFailure('بيانات الدخول غير صحيحة'));
    }
    sessionUser = user;
    return Success(user);
  }

  final List<String> passwordCalls = [];

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    passwordCalls.add('forgot:$phone');
    return const Success(null);
  }

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    passwordCalls.add('reset:$phone:$code');
    return const Success(null);
  }

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    passwordCalls.add('change');
    return const Success(null);
  }

  @override
  Future<Result<void>> logout() async {
    logoutCalls++;
    sessionUser = null;
    return const Success(null);
  }

  @override
  Future<Result<CachedData<AppUser>?>> restoreSession() async =>
      Success(sessionUser == null ? null : CachedData.fresh(sessionUser!));
}

/// The trip OTP the fake depart returns — the one code per trip
/// the backend issues (6 digits, as `TripOtp::generate()` does).
const String kTripOtp = '482916';

/// In-memory stand-in for the platform secure store, so widget
/// tests can exercise [TripOtpStore] without a platform plugin.
/// Mirrors the `flutter_secure_storage` method channel
/// (`plugins.it_nomads.com/flutter_secure_storage`).
final Map<String, String> _mockSecureStorage = {};

void _installMockSecureStorage() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (MethodCall call) async {
          final args = (call.arguments as Map?)?.cast<String, Object?>();
          final key = args?['key'] as String?;
          switch (call.method) {
            case 'write':
              if (key != null) {
                _mockSecureStorage[key] = args?['value'] as String? ?? '';
              }
              return null;
            case 'read':
              return key == null ? null : _mockSecureStorage[key];
            case 'delete':
              if (key != null) _mockSecureStorage.remove(key);
              return null;
            case 'deleteAll':
              _mockSecureStorage.clear();
              return null;
            case 'readAll':
              return Map<String, String>.of(_mockSecureStorage);
            case 'containsKey':
              return key != null && _mockSecureStorage.containsKey(key);
            default:
              return null;
          }
        },
      );
}

/// Clears the mocked secure store between tests (stored trip OTPs).
void clearMockSecureStorage() => _mockSecureStorage.clear();

/// Driver-data fake backed by mutable fixture state. Depart and
/// arrive flip the stored trips' statuses like the server does.
class FakeDriverRepository implements DriverRepository {
  List<DriverTrip> tripsData = [];
  Failure? tripsFailure;

  /// When set, reads serve their data as an offline cached copy
  /// fetched at this time (stale notice tests).
  DateTime? staleAt;
  List<Vehicle> vehiclesData = [];
  Failure? vehiclesFailure;
  List<BranchRef> branchesData = kBranches;
  Failure? departFailure;
  Failure? addVehicleFailure;
  Failure? updateVehicleFailure;
  List<VehicleTypeOption> vehicleTypesData = VehicleTypeOption.fallback;
  final List<Map<String, Object?>> addedVehicles = [];
  final List<({int id, double? maxLoadKg, VehicleStatus? status})>
  updatedVehicles = [];
  Failure? arriveFailure;
  Failure? holdFailure;
  Failure? resumeFailure;
  final List<int> heldIds = [];
  final List<TripKind> heldKinds = [];
  final List<String?> heldReasons = [];
  final List<int> resumedIds = [];
  final List<int> departedIds = [];
  final List<int> arrivedIds = [];
  final List<String> arrivedCodes = [];
  final Map<int, String> departOtpCodes = {};
  final List<({int id, DriverCheckStage stage, List<int> shipmentIds})>
  driverChecks = [];
  Failure? driverCheckFailure;

  @override
  Future<Result<CachedData<List<DriverTrip>>>> trips({
    TripStatus? status,
  }) async {
    if (tripsFailure != null) return ResultFailure(tripsFailure!);
    final data = status == null
        ? List.of(tripsData)
        : tripsData.where((t) => t.status == status).toList();
    return Success(
      staleAt == null
          ? CachedData.fresh(data)
          : CachedData.stale(data, fetchedAt: staleAt),
    );
  }

  @override
  Future<Result<CachedData<DriverTrip>>> trip(
    int id, {
    TripKind kind = TripKind.intercity,
  }) async {
    final found = tripsData
        .where((t) => t.id == id && t.kind == kind)
        .firstOrNull;
    if (found == null) {
      return const ResultFailure(ServerFailure('العنصر المطلوب غير موجود.'));
    }
    return Success(
      staleAt == null
          ? CachedData.fresh(found)
          : CachedData.stale(found, fetchedAt: staleAt),
    );
  }

  @override
  Future<Result<DepartResult>> depart(
    int id, {
    TripKind kind = TripKind.intercity,
  }) async {
    if (departFailure != null) return ResultFailure(departFailure!);
    departedIds.add(id);
    departOtpCodes[id] = kTripOtp;
    final started = _transition(id, TripStatus.inProgress, kind: kind);
    return Success(
      DepartResult(
        trip: kind == TripKind.branchTransfer
            ? started.copyWith(transferCode: kTripOtp)
            : started,
        otpCode: kTripOtp,
      ),
    );
  }

  @override
  Future<Result<DriverTrip>> arrive(int id, {required String code}) async {
    if (arriveFailure != null) return ResultFailure(arriveFailure!);
    arrivedIds.add(id);
    arrivedCodes.add(code);
    return Success(_transition(id, TripStatus.completed));
  }

  @override
  Future<Result<DriverTrip>> hold(
    int id, {
    TripKind kind = TripKind.intercity,
    String? reason,
  }) async {
    if (holdFailure != null) return ResultFailure(holdFailure!);
    heldIds.add(id);
    heldKinds.add(kind);
    heldReasons.add(reason);
    final index = tripsData.indexWhere((t) => t.id == id && t.kind == kind);
    final current = tripsData[index];
    final updated = current.copyWith(
      status: TripStatus.onHold,
      previousStatus: current.status,
      heldAt: DateTime.now(),
      holdReason: (reason == null || reason.trim().isEmpty)
          ? null
          : reason.trim(),
    );
    tripsData[index] = updated;
    return Success(updated);
  }

  @override
  Future<Result<DriverTrip>> resume(
    int id, {
    TripKind kind = TripKind.intercity,
  }) async {
    if (resumeFailure != null) return ResultFailure(resumeFailure!);
    resumedIds.add(id);
    final index = tripsData.indexWhere((t) => t.id == id && t.kind == kind);
    final current = tripsData[index];
    final updated = current.copyWith(
      status: current.previousStatus ?? TripStatus.scheduled,
      clearHold: true,
    );
    tripsData[index] = updated;
    return Success(updated);
  }

  DriverTrip _transition(
    int id,
    TripStatus status, {
    TripKind kind = TripKind.intercity,
  }) {
    final index = tripsData.indexWhere((t) => t.id == id && t.kind == kind);
    final updated = tripsData[index].copyWith(
      status: status,
      departedAt: status == TripStatus.inProgress ? DateTime.now() : null,
      arrivedAt: status == TripStatus.completed ? DateTime.now() : null,
    );
    tripsData[index] = updated;
    return updated;
  }

  @override
  Future<Result<DriverTrip>> confirmDriverCheck(
    int id, {
    TripKind kind = TripKind.intercity,
    required DriverCheckStage stage,
    required List<int> shipmentIds,
  }) async {
    if (driverCheckFailure != null) {
      return ResultFailure(driverCheckFailure!);
    }
    driverChecks.add((id: id, stage: stage, shipmentIds: shipmentIds));
    final index = tripsData.indexWhere((t) => t.id == id && t.kind == kind);
    final updated = tripsData[index].copyWith(
      driverCheckedSource: stage == DriverCheckStage.source
          ? true
          : tripsData[index].driverCheckedSource,
      driverCheckedDestination: stage == DriverCheckStage.destination
          ? true
          : tripsData[index].driverCheckedDestination,
    );
    tripsData[index] = updated;
    return Success(updated);
  }

  @override
  Future<Result<CachedData<List<Vehicle>>>> vehicles() async {
    if (vehiclesFailure != null) return ResultFailure(vehiclesFailure!);
    return Success(
      staleAt == null
          ? CachedData.fresh(List.of(vehiclesData))
          : CachedData.stale(List.of(vehiclesData), fetchedAt: staleAt),
    );
  }

  @override
  Future<Result<Vehicle>> addVehicle({
    required String typeCode,
    required String model,
    int? year,
    required String plateNumber,
    required VehicleStatus status,
    required double maxLoadKg,
  }) async {
    if (addVehicleFailure != null) return ResultFailure(addVehicleFailure!);
    addedVehicles.add({
      'type': typeCode,
      'model': model,
      'year': year,
      'plate_number': plateNumber,
      'status': status.value,
      'max_load_kg': maxLoadKg,
    });
    final vehicle = Vehicle(
      id: 100 + vehiclesData.length,
      model: model,
      plateNumber: plateNumber,
      maxLoadKg: maxLoadKg,
      type: VehicleType.fromValue(typeCode),
      typeCode: typeCode,
      year: year,
      status: status,
    );
    vehiclesData = [...vehiclesData, vehicle];
    return Success(vehicle);
  }

  @override
  Future<Result<Vehicle>> updateVehicle(
    int id, {
    double? maxLoadKg,
    VehicleStatus? status,
  }) async {
    if (updateVehicleFailure != null) {
      return ResultFailure(updateVehicleFailure!);
    }
    updatedVehicles.add((id: id, maxLoadKg: maxLoadKg, status: status));
    final index = vehiclesData.indexWhere((v) => v.id == id);
    final updated = vehiclesData[index].copyWith(
      maxLoadKg: maxLoadKg,
      status: status,
    );
    vehiclesData[index] = updated;
    return Success(updated);
  }

  @override
  Future<Result<List<VehicleTypeOption>>> vehicleTypes() async =>
      Success(List.of(vehicleTypesData));

  @override
  Future<Result<CachedData<List<BranchRef>>>> branches() async =>
      Success(CachedData.fresh(List.of(branchesData)));
}

/// Notifications fake with mutable items.
class FakeNotificationsRepository implements NotificationsRepository {
  List<AppNotification> items = [];
  Failure? failure;
  final List<int> markedRead = [];
  int markAllReadCalls = 0;

  int get unreadCount => items.where((n) => !n.isRead).length;

  @override
  Future<Result<NotificationPage>> notifications({int page = 1}) async {
    if (failure != null) return ResultFailure(failure!);
    return Success(
      NotificationPage(items: List.of(items), unreadCount: unreadCount),
    );
  }

  @override
  Future<Result<void>> markRead(int id) async {
    markedRead.add(id);
    items = [for (final n in items) n.id == id ? n.copyWith(isRead: true) : n];
    return const Success(null);
  }

  @override
  Future<Result<void>> markAllRead() async {
    markAllReadCalls++;
    items = [for (final n in items) n.copyWith(isRead: true)];
    return const Success(null);
  }
}

/// Registers the fakes in GetIt, then the features' own
/// registrations (which skip the repositories the fakes occupy).
Future<
  ({
    FakeAuthRepository auth,
    FakeDriverRepository driver,
    FakeNotificationsRepository notifications,
  })
>
registerTestDependencies() async {
  SharedPreferences.setMockInitialValues({});
  // flutter_secure_storage has no platform side in tests; the
  // fakes never touch it, but Injection.init builds TokenStorage
  // around it — reads/writes only happen through real repos.
  TestWidgetsFlutterBinding.ensureInitialized();
  _installMockSecureStorage();
  await Injection.init();
  registerThemeDependencies(sl);
  final auth = FakeAuthRepository();
  final driver = FakeDriverRepository();
  final notifications = FakeNotificationsRepository();
  sl.registerSingleton<AuthRepository>(auth);
  sl.registerSingleton<DriverRepository>(driver);
  sl.registerSingleton<NotificationsRepository>(notifications);
  registerAuthDependencies(sl);
  registerHomeDependencies(sl);
  registerNotificationsDependencies(sl);
  return (auth: auth, driver: driver, notifications: notifications);
}
