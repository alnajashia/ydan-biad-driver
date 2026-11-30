import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection.dart';
import 'features/theme/theme_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Injection.init();
  registerThemeDependencies(sl);
  runApp(const YdanBiadApp());
}
