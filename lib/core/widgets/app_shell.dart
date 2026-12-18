import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_nav_bar.dart';

/// هيكل التطبيق: المحتوى + الشريط السفلي. كل تبويب عنده Navigator مستقل
/// (StatefulShellRoute) فحالة كل تبويب بتتحفظ زي ما هي.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    // الشريط عائم فوق المحتوى، والخلفية بتمتد تحته وفوق شريط النظام.
    // كل شاشة بتضيف AppLayout.contentBottomPadding على السكرول بتاعها.
    return Scaffold(
      body: Stack(
        children: <Widget>[
          navigationShell,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AppNavBar(
              currentIndex: navigationShell.currentIndex,
              onTap: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
