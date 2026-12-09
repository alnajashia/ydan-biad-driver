import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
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
];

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
            'status': status == 'scheduled' ? 'at_branch' : 'in_transit',
            'total_weight': 2.0,
          },
      ],
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}

DriverTrip tripFromJson(Map<String, dynamic> json) =>
    DriverTrip.fromJson(json);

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

  @override
  Future<Result<void>> logout() async {
    logoutCalls++;
    sessionUser = null;
    return const Success(null);
  }

  @override
  Future<Result<AppUser?>> restoreSession() async => Success(sessionUser);
}

/// Driver-data fake backed by mutable fixture state. Depart and
/// arrive flip the stored trips' statuses like the server does.
class FakeDriverRepository implements DriverRepository {
  List<DriverTrip> tripsData = [];
  Failure? tripsFailure;
  List<Vehicle> vehiclesData = [];
  Failure? vehiclesFailure;
  List<BranchRef> branchesData = kBranches;
  Failure? departFailure;
  Failure? arriveFailure;
  final List<int> departedIds = [];
  final List<int> arrivedIds = [];

  @override
  Future<Result<List<DriverTrip>>> trips({TripStatus? status}) async {
    if (tripsFailure != null) return ResultFailure(tripsFailure!);
    return Success(
      status == null
          ? List.of(tripsData)
          : tripsData.where((t) => t.status == status).toList(),
    );
  }

  @override
  Future<Result<DriverTrip>> trip(int id) async {
    final found = tripsData.where((t) => t.id == id).firstOrNull;
    if (found == null) {
      return const ResultFailure(ServerFailure('العنصر المطلوب غير موجود.'));
    }
    return Success(found);
  }

  @override
  Future<Result<DriverTrip>> depart(int id) async {
    if (departFailure != null) return ResultFailure(departFailure!);
    departedIds.add(id);
    return Success(_transition(id, TripStatus.inProgress));
  }

  @override
  Future<Result<DriverTrip>> arrive(int id) async {
    if (arriveFailure != null) return ResultFailure(arriveFailure!);
    arrivedIds.add(id);
    return Success(_transition(id, TripStatus.completed));
  }

  DriverTrip _transition(int id, TripStatus status) {
    final index = tripsData.indexWhere((t) => t.id == id);
    final updated = tripsData[index].copyWith(
      status: status,
      departedAt: status == TripStatus.inProgress ? DateTime.now() : null,
      arrivedAt: status == TripStatus.completed ? DateTime.now() : null,
    );
    tripsData[index] = updated;
    return updated;
  }

  @override
  Future<Result<List<Vehicle>>> vehicles() async {
    if (vehiclesFailure != null) return ResultFailure(vehiclesFailure!);
    return Success(List.of(vehiclesData));
  }

  @override
  Future<Result<List<BranchRef>>> branches() async =>
      Success(List.of(branchesData));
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
    items = [
      for (final n in items) n.id == id ? n.copyWith(isRead: true) : n,
    ];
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
Future<({FakeAuthRepository auth, FakeDriverRepository driver, FakeNotificationsRepository notifications})>
registerTestDependencies() async {
  SharedPreferences.setMockInitialValues({});
  // flutter_secure_storage has no platform side in tests; the
  // fakes never touch it, but Injection.init builds TokenStorage
  // around it — reads/writes only happen through real repos.
  TestWidgetsFlutterBinding.ensureInitialized();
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
