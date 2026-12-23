import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../extras.dart';
import '../models/models.dart';
import 'repository.dart';

enum AppPage {
  home('Overview', Icons.home_rounded),
  student('Student Portal', Icons.school_rounded, needsUser: true),
  report('Report Lost / Found', Icons.report_problem_rounded, needsUser: true),
  admin('Administration', Icons.admin_panel_settings_rounded, gated: true),
  lostReports('Reports', Icons.assignment_late_rounded, gated: true),
  map('Campus Map', Icons.map_rounded),
  history('Handover History', Icons.swap_horiz_rounded, gated: true),
  login('Sign in', Icons.lock_rounded);

  const AppPage(this.title, this.icon, {this.gated = false, this.needsUser = false});
  final String title;
  final IconData icon;
  final bool gated; // admin only
  final bool needsUser; // any signed-in account
}

/// App-wide state: current page, admin session, theme and live Firestore data.
class AppController extends ChangeNotifier {
  AppController() {
    _listenPublic();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuth);
  }

  final Repository repo = Repository.instance;

  AppPage page = AppPage.home;
  AppPage? pendingPage;
  ThemeMode themeMode = prefs.getBool('dark') == true ? ThemeMode.dark : ThemeMode.light;
  bool get signedIn => FirebaseAuth.instance.currentUser != null;

  bool isAdmin = false;
  String? adminEmail;

  List<FoundItem> items = [];
  Board board = const Board();
  List<Claim> claims = [];
  List<Handover> history = [];
  List<LostReport> lostReports = [];

  bool loaded = false;
  String? dataError;

  /// Set by "Claim this item" buttons outside the Student Portal.
  int? claimPrefill;

  StreamSubscription<User?>? _authSub;
  final List<StreamSubscription<dynamic>> _publicSubs = [];
  final List<StreamSubscription<dynamic>> _adminSubs = [];

  int get pendingClaimCount => items.where((x) => x.pending).length;
  int get openReportCount => lostReports.where((r) => r.status == ReportStatus.open).length;

  void _listenPublic() {
    _publicSubs.add(repo.watchItems().listen((v) {
      items = v;
      loaded = true;
      dataError = null;
      notifyListeners();
    }, onError: _onError));
    _publicSubs.add(repo.watchBoard().listen((v) {
      board = v;
      notifyListeners();
    }, onError: _onError));
  }

  void _listenAdmin() {
    _cancelAdmin();
    _adminSubs.add(repo.watchClaims().listen((v) {
      claims = v;
      notifyListeners();
    }, onError: _onError));
    _adminSubs.add(repo.watchHistory().listen((v) {
      history = v;
      notifyListeners();
    }, onError: _onError));
    _adminSubs.add(repo.watchLostReports().listen((v) {
      lostReports = v;
      notifyListeners();
    }, onError: _onError));
  }

  void _cancelAdmin() {
    for (final s in _adminSubs) {
      s.cancel();
    }
    _adminSubs.clear();
    claims = [];
    history = [];
    lostReports = [];
  }

  void _onError(Object e) {
    loaded = true;
    if (e is FirebaseException && e.code == 'permission-denied') {
      dataError = 'Firestore denied access. Make sure firestore.rules has been published '
          '(see README, step 4).';
    } else {
      dataError = 'Could not load data: $e';
    }
    notifyListeners();
  }

  Future<void> _onAuth(User? user) async {
    var admin = false;
    if (user != null) {
      try {
        final doc = await repo.db.collection('admins').doc(user.uid).get();
        admin = doc.exists;
      } catch (_) {
        admin = false;
      }
    }
    isAdmin = admin;
    adminEmail = user?.email?.split('@').first;
    if (admin) {
      _listenAdmin();
      repo.ensureSeeded().catchError((_) {});
    } else {
      _cancelAdmin();
      if (page.gated || (page.needsUser && user == null)) page = AppPage.home;
    }
    // After signing in, continue to the page the user originally wanted.
    if (user != null && page == AppPage.login) {
      final next = pendingPage ?? (admin ? AppPage.admin : AppPage.student);
      page = next.gated && !admin ? AppPage.home : next;
      pendingPage = null;
    }
    notifyListeners();
  }

  void go(AppPage target) {
    // AUTHORIZATION (the Firestore rules enforce it on the server too).
    if ((target.gated && !isAdmin) || (target.needsUser && !signedIn)) {
      pendingPage = target;
      page = AppPage.login;
    } else {
      page = target;
    }
    notifyListeners();
  }

  void claimItem(int id) {
    claimPrefill = id;
    go(AppPage.student);
  }

  void toggleTheme() {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    prefs.setBool('dark', themeMode == ThemeMode.dark);
    notifyListeners();
  }

  /// Signs in, or registers a new student, with Firebase Authentication.
  Future<void> login(String user, String password, {bool register = false}) async {
    final email = toEmail(user);
    if (register && email.startsWith('laraib@')) throw AppException('That username is reserved.');
    try {
      final auth = FirebaseAuth.instance;
      register
          ? await auth.createUserWithEmailAndPassword(email: email, password: password)
          : await auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw AppException(switch (e.code) {
        'email-already-in-use' => 'That username is already taken.',
        'too-many-requests' => 'Too many attempts. Please wait.',
        'network-request-failed' => 'No internet connection.',
        _ => register ? 'Could not create the account.' : 'Wrong username or password.',
      });
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    pendingPage = null;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    for (final s in _publicSubs) {
      s.cancel();
    }
    _cancelAdmin();
    super.dispose();
  }
}

/// Makes the controller reachable from any widget: AppScope.of(context).
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({super.key, required AppController controller, required super.child}) : super(notifier: controller);

  static AppController of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppController read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
