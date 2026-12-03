import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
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
  runApp(const YdanBiadApp());
}
