// «الموقع الحالي» in driver settings (Ahmed, 2026-12-29):
// city - district, current branch, متاح/في رحلة, from the server
// payload — parsed defensively because the backend field landed
// in parallel, and refreshed when the profile opens.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/config/app_config.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/auth/auth.dart';
import 'package:ydan_biad_driver/core/errors/error_model.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad_driver/features/auth/data/models/user_model.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/theme/presentation/cubit/theme_cubit.dart';

import 'fakes.dart';

Map<String, dynamic> _userJson(Map<String, dynamic> extra) => {
  'id': 7,
  'full_name': 'محمد أحمد السائق',
  'phone': '777123456',
  'status': 'active',
  'role': 'driver',
  ...extra,
};

void main() {
  group('current location parsing', () {
    test('canonical current_location + availability', () {
      final user = UserModel.fromJson(
        _userJson({
          'current_location': {
            'city_name': 'تعز',
            'district_name': 'المظفر',
            'branch_name': 'فرع تعز',
          },
          'availability_status': 'available',
          'availability_label': 'متاح',
        }),
      );
      expect(user.currentLocation?.cityDistrictLabel, 'تعز - المظفر');
      expect(user.currentLocation?.branchName, 'فرع تعز');
      expect(user.availability, DriverAvailability.available);
      expect(user.availability?.label, 'متاح');
    });

    test('nested city/district/branch objects', () {
      final user = UserModel.fromJson(
        _userJson({
          'current_location': {
            'city': {'id': 2, 'name': 'صنعاء'},
            'district': {'id': 5, 'name': 'معين'},
            'nearest_branch': {
              'id': 1,
              'name': 'فرع صنعاء',
              'city_name': 'صنعاء',
              'district_name': 'معين',
            },
          },
          'availability': 'on_trip',
        }),
      );
      expect(user.currentLocation?.cityDistrictLabel, 'صنعاء - معين');
      expect(user.currentLocation?.branchName, 'فرع صنعاء');
      expect(user.availability?.label, 'في رحلة');
    });

    test('branch object fills city/district gaps', () {
      final user = UserModel.fromJson(
        _userJson({
          'current_location': {
            'current_branch': {
              'name': 'فرع حدة',
              'city': {'name': 'صنعاء'},
              'district': {'name': 'السبعين'},
            },
          },
          'is_available': false,
        }),
      );
      expect(user.currentLocation?.cityDistrictLabel, 'صنعاء - السبعين');
      expect(user.currentLocation?.branchName, 'فرع حدة');
      expect(user.availability, DriverAvailability.onTrip);
    });

    test('flat keys and driver-nested payload', () {
      final flat = UserModel.fromJson(
        _userJson({
          'current_city_name': 'عمران',
          'current_district_name': 'عمران',
          'nearest_branch_name': 'فرع عمران',
          'available': true,
        }),
      );
      expect(flat.currentLocation?.cityDistrictLabel, 'عمران - عمران');
      expect(flat.currentLocation?.branchName, 'فرع عمران');
      expect(flat.availability, DriverAvailability.available);

      final nested = UserModel.fromJson(
        _userJson({
          'driver': {
            'current_location': {
              'city_name': 'إب',
              'district_name': 'الظهار',
              'branch_name': 'فرع إب',
            },
            'availability_status': 'busy',
          },
        }),
      );
      expect(nested.currentLocation?.cityDistrictLabel, 'إب - الظهار');
      expect(nested.availability, DriverAvailability.onTrip);
    });

    test('absent or ID-only values stay null, never invented', () {
      final user = UserModel.fromJson(
        _userJson({
          'current_location': {'city_id': 2, 'district_id': 5, 'branch_id': 1},
        }),
      );
      expect(user.currentLocation, isNull);
      expect(user.availability, isNull);
    });

    test('toJson round-trips location and availability', () {
      final user = UserModel.fromJson(
        _userJson({
          'current_location': {
            'city_name': 'تعز',
            'district_name': 'المظفر',
            'branch_name': 'فرع تعز',
          },
          'availability': 'on_trip',
        }),
      );
      final again = UserModel.fromJson(UserModel.toJson(user));
      expect(again.currentLocation, user.currentLocation);
      expect(again.availability, DriverAvailability.onTrip);
    });
  });

  group('GET /me contract', () {
    test('user.current_location + availability_status/label', () async {
      final client = _FakeApiClient(
        responses: {
          '/me': {
            'user': _userJson({
              'current_location': {
                'city_name': 'تعز',
                'district_name': 'المظفر',
                'branch_name': 'فرع تعز',
              },
              'availability_status': 'on_trip',
              'availability_label': 'في رحلة',
            }),
          },
        },
      );
      final user = await AuthRemoteDataSource(client).currentUser();
      expect(client.getPaths, ['/me']);
      expect(user.currentLocation?.cityDistrictLabel, 'تعز - المظفر');
      expect(user.currentLocation?.branchName, 'فرع تعز');
      expect(user.availability, DriverAvailability.onTrip);
    });

    test('availability beside user, and /user fallback on 404', () async {
      final client = _FakeApiClient(
        responses: {
          '/user': {
            'data': _userJson({
              'current_location': {
                'city_name': 'صنعاء',
                'district_name': 'معين',
                'branch_name': 'فرع صنعاء',
              },
            }),
            'availability_status': 'available',
            'availability_label': 'متاح',
          },
        },
        missingPaths: {'/me'},
      );
      final user = await AuthRemoteDataSource(client).currentUser();
      expect(client.getPaths, ['/me', '/user']);
      expect(user.currentLocation?.cityDistrictLabel, 'صنعاء - معين');
      expect(user.availability, DriverAvailability.available);
    });
  });

  group('profile «الموقع الحالي»', () {
    late FakeAuthRepository auth;
    late FakeDriverRepository driver;

    setUpAll(() async {
      final fakes = await registerTestDependencies();
      auth = fakes.auth;
      driver = fakes.driver;
    });

    Future<void> pumpProfile(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<ThemeCubit>()..load()),
            BlocProvider(create: (_) => sl<AuthCubit>()..appStarted()),
          ],
          child: MaterialApp(
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const HomeShell(initialIndex: 4),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('shows city - district, branch and متاح', (tester) async {
      auth.sessionUser = const AppUser(
        id: 7,
        fullName: 'محمد أحمد السائق',
        phone: '777123456',
        status: UserStatus.active,
        role: UserRole.driver,
        currentLocation: DriverCurrentLocation(
          cityName: 'تعز',
          districtName: 'المظفر',
          branchName: 'فرع تعز',
        ),
        availability: DriverAvailability.available,
      );
      driver.tripsData = [];
      driver.vehiclesData = [];
      await pumpProfile(tester);
      expect(find.text('الموقع الحالي'), findsWidgets);
      expect(find.text('تعز - المظفر'), findsOneWidget);
      expect(find.text('الفرع الحالي'), findsOneWidget);
      expect(find.text('فرع تعز'), findsOneWidget);
      expect(find.text('الحالة'), findsOneWidget);
      expect(find.text('متاح'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('في رحلة from an in-progress trip when server is silent', (
      tester,
    ) async {
      auth.sessionUser = kDriverUser;
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000106', status: 'in_progress'),
        ),
      ];
      driver.vehiclesData = [];
      await pumpProfile(tester);
      expect(find.text('في رحلة'), findsOneWidget);
      expect(find.text('لم يحدد بعد'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeApiClient implements ApiClient {
  _FakeApiClient({required this.responses, this.missingPaths = const {}});

  final Map<String, Object?> responses;
  final Set<String> missingPaths;
  final List<String> getPaths = [];

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    getPaths.add(path);
    if (missingPaths.contains(path)) {
      throw NotFoundException(
        const ErrorModel(statusCode: 404, message: 'Not found'),
      );
    }
    return responses[path];
  }

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);
}
