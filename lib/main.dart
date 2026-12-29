import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'core/reference/reference_data.dart';
import 'features/auth/auth_injection.dart';
import 'features/home/home_injection.dart';
import 'features/notifications/notifications_injection.dart';
import 'features/theme/theme_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Injection.init();
  registerThemeDependencies(sl);
  registerAuthDependencies(sl);
  registerHomeDependencies(sl);
  registerNotificationsDependencies(sl);
  // Revalidate the reference payload (ETag/304); offline the
  // cached copy loaded in Injection.init stays in force.
  sl<ReferenceService>().refresh();
  runApp(const YdanBiadApp());
}
