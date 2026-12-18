import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/adhkar/adhkar_page.dart';
import '../../features/home/home_page.dart';
import '../../features/memorization/memorization_page.dart';
import '../../features/memorization/plan_history_page.dart';
import '../../features/memorization/plan_setup_page.dart';
import '../../features/prayer/prayer_times_page.dart';
import '../../features/about/about_page.dart';
import '../../features/adhan/adhan_settings_page.dart';
import '../../features/qibla/qibla_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/quran/quran_page.dart';
import '../widgets/app_shell.dart';

/// التنقل: خمس تبويبات في StatefulShellRoute، كل واحدة بعندها Navigator
/// مستقل فحالتها بتتحفظ، والشاشات الفرعية بتتعمل push جوّه التبويب.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                builder: (context, state) => HomePage(
                  onOpenMemorization: () => context.go('/memorization'),
                  onOpenSetup: () => context.go('/memorization/setup'),
                ),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsPage(),
                  ),
                  GoRoute(
                    path: 'about',
                    builder: (context, state) => const AboutPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/prayer',
                builder: (context, state) => const PrayerTimesPage(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'qibla',
                    builder: (context, state) => const QiblaPage(),
                  ),
                  GoRoute(
                    path: 'adhan',
                    builder: (context, state) => const AdhanSettingsPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/adhkar',
                builder: (context, state) => const AdhkarPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/quran',
                builder: (context, state) => const QuranPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/memorization',
                builder: (context, state) => const MemorizationPage(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'setup',
                    builder: (context, state) => const PlanSetupPage(),
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (context, state) => const PlanHistoryPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// مساعد بسيط للتنقل بين التبويبات من غير ما الشاشة تعرف الراوتر.
void openTab(BuildContext context, String location) {
  GoRouter.of(context).go(location);
}
