import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/network/dio_api_client.dart';
import 'package:ydan_biad_driver/core/widgets/app_button.dart';

class _Adapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int failuresLeft = 0;
  Duration delay = const Duration(milliseconds: 30);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await Future<void>.delayed(delay);
    if (failuresLeft > 0) {
      failuresLeft--;
      return ResponseBody.fromString(
        '{"message":"boom"}',
        500,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      '{"ok":true}',
      201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DioApiClient _client(_Adapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'));
  dio.httpClientAdapter = adapter;
  return DioApiClient(dio);
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  group('AppButton double-submit guard', () {
    testWidgets('double tap runs the action once, spinner shows, '
        're-enables after', (tester) async {
      var runs = 0;
      final gate = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'إرسال',
              onPressed: () async {
                runs++;
                await gate.future;
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('إرسال'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // Second tap while busy: button is disabled.
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pump();
      expect(runs, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('إرسال'), findsOneWidget);
      // Re-enabled: a new tap runs again.
      await tester.tap(find.text('إرسال'));
      await tester.pumpAndSettle();
      expect(runs, 2);
    });

    testWidgets('re-enables after the action throws', (tester) async {
      var runs = 0;
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppButton(
                label: 'حفظ',
                onPressed: () async {
                  runs++;
                  throw StateError('boom');
                },
              ),
            ),
          ),
        );
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        await tester.pump();
        expect(find.text('حفظ'), findsOneWidget);
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        await tester.pump();
      }, (error, _) => errors.add(error));
      expect(runs, 2);
      expect(errors, hasLength(2));
      expect(errors.first, isStateError);
    });
  });

  group('DioApiClient in-flight dedupe + Idempotency-Key', () {
    test('concurrent identical creation POST = one request with UUID key',
        () async {
      final adapter = _Adapter();
      final client = _client(adapter);
      await Future.wait([
        client.post('/trips', data: {'a': 1}),
        client.post('/trips', data: {'a': 1}),
      ]);
      expect(adapter.requests, hasLength(1));
      final key = adapter.requests.single.headers['Idempotency-Key'];
      expect(key, isA<String>());
      expect(_uuid.hasMatch(key as String), isTrue);
    });

    test('after success an identical creation mints a fresh key', () async {
      final adapter = _Adapter()..delay = Duration.zero;
      final client = _client(adapter);
      await client.post('/trips', data: {'a': 1});
      await client.post('/trips', data: {'a': 1});
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests[0].headers['Idempotency-Key'],
        isNot(adapter.requests[1].headers['Idempotency-Key']),
      );
    });

    test('retry after error reuses the key; edited payload mints fresh',
        () async {
      final adapter = _Adapter()
        ..delay = Duration.zero
        ..failuresLeft = 1;
      final client = _client(adapter);
      await expectLater(
        client.post('/employee/shipments', data: {'b': 2}),
        throwsA(anything),
      );
      await client.post('/employee/shipments', data: {'b': 2});
      expect(
        adapter.requests[0].headers['Idempotency-Key'],
        adapter.requests[1].headers['Idempotency-Key'],
      );

      adapter.failuresLeft = 1;
      await expectLater(
        client.post('/jobs', data: {'name': 'x'}),
        throwsA(anything),
      );
      await client.post('/jobs', data: {'name': 'y'});
      expect(
        adapter.requests[2].headers['Idempotency-Key'],
        isNot(adapter.requests[3].headers['Idempotency-Key']),
      );
    });

    test('non-creation POST and GET send no key; assign-to-trip does',
        () async {
      final adapter = _Adapter()..delay = Duration.zero;
      final client = _client(adapter);
      await client.post('/login', data: {'phone': '1'});
      await client.get('/trips');
      await client.post('/trips/5/shipments', data: {'shipment_id': 9});
      expect(adapter.requests[0].headers['Idempotency-Key'], isNull);
      expect(adapter.requests[1].headers['Idempotency-Key'], isNull);
      expect(
        _uuid.hasMatch(
          adapter.requests[2].headers['Idempotency-Key'] as String,
        ),
        isTrue,
      );
    });

    test('explicit idempotencyKey override is respected', () async {
      final adapter = _Adapter()..delay = Duration.zero;
      final client = _client(adapter);
      await client.post(
        '/trips',
        data: {'a': 9},
        idempotencyKey: 'explicit-key-123',
      );
      expect(
        adapter.requests.single.headers['Idempotency-Key'],
        'explicit-key-123',
      );
    });

    test('concurrent identical action POST is deduped without a key',
        () async {
      final adapter = _Adapter();
      final client = _client(adapter);
      await Future.wait([
        client.post('/notifications/read-all'),
        client.post('/notifications/read-all'),
      ]);
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.headers['Idempotency-Key'], isNull);
    });
  });
}
