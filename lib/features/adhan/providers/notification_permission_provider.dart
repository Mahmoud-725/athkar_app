import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/local_notifications.dart';

/// هل إشعارات التطبيق مفتوحة من إعدادات النظام؟ بيتقرا كل مرة الشاشة
/// بترجع للمقدمة، عشان لو المستخدم قفلها من برّه يبان على طول.
final notificationsEnabledProvider = FutureProvider<bool>(
  (ref) => notificationsAreEnabled(),
);
