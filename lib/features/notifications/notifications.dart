/// Notifications feature — the driver's notifications from the
/// shared GET /notifications endpoints (list, mark read, mark all
/// read).
library;

export 'domain/entities/app_notification.dart';
export 'domain/repositories/notifications_repository.dart';
export 'notifications_injection.dart';
export 'presentation/cubit/notifications_cubit.dart';
export 'presentation/screens/notifications_screen.dart';
