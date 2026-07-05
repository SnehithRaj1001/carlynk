import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/app_notification_service.dart';
import '../models/notification_model.dart';
import 'auth_providers.dart';

final appNotificationServiceProvider = Provider<AppNotificationService>((ref) {
  return AppNotificationService();
});

final userNotificationsProvider = StreamProvider<List<AppNotificationModel>>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  
  if (user == null) {
    return Stream.value([]);
  }
  return ref.watch(appNotificationServiceProvider).watchNotifications(user.uid);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notificationsAsync = ref.watch(userNotificationsProvider);
  return notificationsAsync.maybeWhen(
    data: (notifications) => notifications.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});
