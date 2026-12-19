import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/boot/boot_reschedule.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

void main() {
  // الـ entrypoint بتاع إعادة جدولة الأذان بيتنده بالاسم من الكود الأصلي
  // (AdhanBootReceiver) بعد البوت، والمرجع ده بيمنع الـ AOT إنه يشيله.
  if (bootEntrypoints.isEmpty) return;
  runApp(const ProviderScope(child: AthkarApp()));
}

/// جذر التطبيق: عربي بالكامل، RTL، Material 3، ثيم فاتح وداكن، وتنقل بخمس
/// تبويبات.
class AthkarApp extends ConsumerWidget {
  const AthkarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'رفيق',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // الاختيار محفوظ وبيتبدل من الإعدادات أو زرار الهيدر.
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
