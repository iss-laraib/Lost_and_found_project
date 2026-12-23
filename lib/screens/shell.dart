import 'dart:async';

import 'package:flutter/material.dart';

import '../extras.dart';
import '../services/app_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'admin_screen.dart';
import 'campus_map_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'lost_reports_admin_screen.dart';
import 'report_lost_screen.dart';
import 'student_portal_screen.dart';

const _navOrder = [
  AppPage.home,
  AppPage.student,
  AppPage.report,
  AppPage.admin,
  AppPage.lostReports,
  AppPage.map,
  AppPage.history,
];

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 980;
      final body = Column(
        children: [
          _TopBar(showMenu: !wide),
          const OfflineBanner(),
          if (app.dataError != null)
            MaterialBanner(
              content: Text(app.dataError!),
              leading: const Icon(Icons.error_outline_rounded, color: AppColors.red),
              actions: const [SizedBox.shrink()],
            ),
          Expanded(child: _PageBody(page: app.page)),
        ],
      );
      if (wide) {
        return Scaffold(body: Row(children: [const SizedBox(width: 250, child: _Sidebar()), Expanded(child: body)]));
      }
      return Scaffold(
        drawer: const Drawer(width: 270, child: _Sidebar(inDrawer: true)),
        body: body,
      );
    });
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({required this.page});
  final AppPage page;

  Widget _screen() {
    switch (page) {
      case AppPage.home:
        return const HomeScreen();
      case AppPage.student:
        return const StudentPortalScreen();
      case AppPage.report:
        return const ReportLostScreen();
      case AppPage.admin:
        return const AdminScreen();
      case AppPage.lostReports:
        return const LostReportsAdminScreen();
      case AppPage.map:
        return const CampusMapScreen();
      case AppPage.history:
        return const HistoryScreen();
      case AppPage.login:
        return const LoginScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: KeyedSubtree(
        key: ValueKey(page),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width < 600 ? 14 : 34,
            vertical: 24,
          ),
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1300), child: _screen()),
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({this.inDrawer = false});
  final bool inDrawer;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final active = app.page == AppPage.login ? app.pendingPage : app.page;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navy, AppColors.navy2],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 26, 14, 18),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: const LinearGradient(colors: [Color(0xFF4776FF), AppColors.teal]),
                ),
                child: const Icon(Icons.travel_explore_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('CampusFind', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                  Text('University Lost & Found', style: TextStyle(color: Color(0xFFAEBBD0), fontSize: 12)),
                ]),
              ),
            ]),
            const Divider(color: Color(0x22FFFFFF), height: 40),
            const Padding(
              padding: EdgeInsets.only(left: 10, bottom: 8),
              child: Text('WORKSPACE',
                  style: TextStyle(
                      color: Color(0xFF8FA0B9), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final p in _navOrder)
                    _NavButton(
                      page: p,
                      active: p == active,
                      locked: p.gated && !app.isAdmin,
                      badge: p == AppPage.admin
                          ? app.pendingClaimCount
                          : p == AppPage.lostReports
                              ? app.openReportCount
                              : 0,
                      onTap: () {
                        if (inDrawer) Navigator.of(context).pop();
                        app.go(p);
                      },
                    ),
                ],
              ),
            ),
            const Divider(color: Color(0x22FFFFFF)),
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text('Campus Find\nFlutter + Firebase',
                  style: TextStyle(color: Color(0xFFAEBBD0), fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.page,
    required this.active,
    required this.locked,
    required this.badge,
    required this.onTap,
  });

  final AppPage page;
  final bool active;
  final bool locked;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: active ? const Color(0x17FFFFFF) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(children: [
              Icon(page.icon, size: 19, color: active ? Colors.white : const Color(0xFFC5D0DF)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(page.title,
                    style: TextStyle(color: active ? Colors.white : const Color(0xFFC5D0DF), fontSize: 14)),
              ),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(10)),
                  child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11)),
                ),
              if (locked) const Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xFF8FA0B9)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatefulWidget {
  const _TopBar({required this.showMenu});
  final bool showMenu;

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = Theme.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 640;
    return Material(
      color: t.cardTheme.color,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 64,
          padding: EdgeInsets.symmetric(horizontal: narrow ? 8 : 28),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.dividerColor.withValues(alpha: 0.3)))),
          child: Row(children: [
            if (widget.showMenu)
              Builder(
                builder: (c) => IconButton(
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () => Scaffold.of(c).openDrawer(),
                ),
              ),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  if (!narrow) const TextSpan(text: 'University Services  /  '),
                  TextSpan(text: app.page.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 13.5),
              ),
            ),
            if (!narrow)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child:
                    Text(prettyDateTime(_now), style: TextStyle(color: t.colorScheme.onSurfaceVariant, fontSize: 12.5)),
              ),
            IconButton(
              tooltip: 'Toggle dark mode',
              icon: Icon(app.themeMode == ThemeMode.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: app.toggleTheme,
            ),
            const SizedBox(width: 4),
            app.signedIn
                ? OutlinedButton.icon(
                    onPressed: () async {
                      await app.logout();
                      if (context.mounted) toast(context, 'Signed out.');
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text(narrow ? 'Logout' : 'Logout (${app.adminEmail ?? 'user'})'),
                  )
                : OutlinedButton.icon(
                    onPressed: () => app.go(AppPage.login),
                    icon: const Icon(Icons.lock_open_rounded, size: 18),
                    label: const Text('Sign in'),
                  ),
          ]),
        ),
      ),
    );
  }
}
