// Material from Flutter itself, not package:material_ui, so that the tests also
// run on the oldest Flutter that the package supports.
// ignore_for_file: deprecated_member_use

import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  late int warned, closed;
  bool? handles;
  Duration? given;
  setUp(() {
    warned = closed = 0;
    handles = null;
    given = null;
  });
  void watchSystem(WidgetTester t) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        if (c.method == 'SystemNavigator.pop') closed++;
        if (c.method == 'SystemNavigator.setFrameworkHandlesBack') {
          handles = c.arguments as bool;
        }
        return null;
      },
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  Widget doubleBack(BuildContext _, Widget? child) => DoubleBackToCloseApp(
        onFirstBack: (c, d) {
          warned++;
          given = d;
          MaterialLocalizations.of(c);
          ScaffoldMessenger.of(c)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: const Text('again'), duration: d));
        },
        child: child!,
      );
  // As Android does it: when the framework doesn't handle Back, the system closes the app and never tells Flutter.
  Future<void> back(WidgetTester t) async {
    if (handles == false) {
      closed++;
    } else {
      await t.binding.handlePopRoute();
    }
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester t) =>
      t.pumpAndSettle(const Duration(seconds: 6));
  Future<void> closesInTwo(WidgetTester t) async {
    final (w, c) = (warned, closed);
    await back(t);
    expect((warned, closed), (w + 1, c));
    expect(handles, false);
    await back(t);
    expect((warned, closed), (w + 1, c + 1));
    await settle(t);
  }

  testWidgets('warns with a SnackBar, then closes', (t) async {
    watchSystem(t);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    expect(handles, true);
    await back(t);
    expect(find.text('again'), findsOneWidget);
    await back(t);
    expect(closed, 1);
    await settle(t);
  });
  testWidgets('warns again after the timeout', (t) async {
    watchSystem(t);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    await back(t);
    await t.pump(const Duration(seconds: 3));
    expect(handles, true);
    await closesInTwo(t);
    expect(warned, 2);
  });
  testWidgets('drawer, dialog and page close first', (t) async {
    watchSystem(t);
    final n = GlobalKey<NavigatorState>(), s = GlobalKey<ScaffoldState>();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: n,
        builder: doubleBack,
        home: Scaffold(key: s, drawer: const Drawer()),
      ),
    );
    await t.pump();
    s.currentState!.openDrawer();
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(s.currentState!.isDrawerOpen, false);
    showDialog<void>(
      context: s.currentContext!,
      builder: (_) => const Text('dialog'),
    );
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    n.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('second')),
    );
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect((warned, closed), (0, 0));
    await closesInTwo(t);
  });
  testWidgets('something opened after the first Back takes the second', (
    t,
  ) async {
    watchSystem(t);
    final s = GlobalKey<ScaffoldState>();
    await t.pumpWidget(
      MaterialApp(
        builder: doubleBack,
        home: Scaffold(key: s, appBar: AppBar(), drawer: const Drawer()),
      ),
    );
    await t.pump();
    await back(t);
    await t.tap(find.byIcon(Icons.menu));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(s.currentState!.isDrawerOpen, true);
    await back(t);
    expect((warned, closed), (1, 0));
    await t.pumpAndSettle();
    expect(s.currentState!.isDrawerOpen, false);
    await closesInTwo(t);
  });
  testWidgets('tabs with a PopScope of the app: home first, nothing to wire', (
    t,
  ) async {
    watchSystem(t);
    var tab = 1;
    await t.pumpWidget(
      MaterialApp(
        builder: doubleBack,
        home: StatefulBuilder(
          builder: (c, set) => PopScope<Object?>(
            canPop: tab == 0,
            onPopInvokedWithResult: (d, _) {
              if (!d) set(() => tab = 0);
            },
            child: Scaffold(body: Text('tab $tab')),
          ),
        ),
      ),
    );
    await t.pump();
    await back(t);
    expect(find.text('tab 0'), findsOneWidget);
    expect((warned, closed), (0, 0));
    await closesInTwo(t);
  });
  testWidgets('leaving the app disarms it', (t) async {
    watchSystem(t);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    await back(t);
    expect(handles, false);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump();
    expect(handles, true);
    await settle(t);
  });
  testWidgets('more time with a screen reader', (t) async {
    watchSystem(t);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    await back(t);
    expect(given, const Duration(seconds: 5));
    await settle(t);
  });
  testWidgets('go_router: pages, tabs and a drawer around them', (t) async {
    watchSystem(t);
    final s = GlobalKey<ScaffoldState>();
    late StatefulNavigationShell shell;
    final r = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, sh) {
            shell = sh;
            return Scaffold(key: s, drawer: const Drawer(), body: sh);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, __) => const Text('home'),
                  routes: [
                    GoRoute(
                      path: 'a',
                      builder: (_, __) => const Text('home a'),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/search',
                  builder: (_, __) => const Text('search'),
                  routes: [
                    GoRoute(
                      path: 'b',
                      builder: (_, __) => const Text('search b'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    await t
        .pumpWidget(MaterialApp.router(routerConfig: r, builder: doubleBack));
    await t.pumpAndSettle();
    r.go('/home/a');
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect((warned, closed), (0, 0));
    r.go('/search/b');
    await t.pumpAndSettle();
    shell.goBranch(0);
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    await closesInTwo(t);
    shell.goBranch(1);
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('search'), findsOneWidget);
    s.currentState!.openDrawer();
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(s.currentState!.isDrawerOpen, false);
    expect((warned, closed), (1, 1));
    await closesInTwo(t);
  });
  testWidgets(
    'a touch starts over; a cancelled one, as in a Back swipe, does not',
    (t) async {
      watchSystem(t);
      await t
          .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
      await t.pump();
      await back(t);
      final g = await t.startGesture(const Offset(5, 300));
      await g.cancel();
      expect(handles, false);
      await t.tapAt(const Offset(300, 300));
      expect(handles, true);
      await closesInTwo(t);
      expect(warned, 2);
    },
  );
  testWidgets('not Android: never in the way', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    watchSystem(t);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    await t.binding.handlePopRoute();
    expect((warned, closed), (0, 1));
    debugDefaultTargetPlatformOverride = null;
  });
  testWidgets('disabled, one Back closes the app; enabling it again warns', (
    t,
  ) async {
    watchSystem(t);
    Widget app(bool enabled) => MaterialApp(
          builder: (_, child) => DoubleBackToCloseApp(
            enabled: enabled,
            onFirstBack: (_, __) => warned++,
            child: child!,
          ),
          home: const Scaffold(),
        );
    await t.pumpWidget(app(false));
    await t.pump();
    expect(handles, false);
    await back(t);
    expect((warned, closed), (0, 1));
    await t.pumpWidget(app(true));
    await t.pump();
    expect(handles, true);
    await closesInTwo(t);
    expect(warned, 1);
    await back(t);
    await t.pumpWidget(app(false));
    await t.pumpWidget(app(true));
    await t.pump();
    expect(handles, true);
    await closesInTwo(t);
  });
  testWidgets('inside a page, it says where it goes', (t) async {
    await t.pumpWidget(
      MaterialApp(home: doubleBack(t.binding.rootElement!, const SizedBox())),
    );
    expect(
      t.takeException(),
      isFlutterError.having(
        (e) => '$e',
        'message',
        contains('Move it to the builder'),
      ),
    );
  });
  testWidgets('an app inside a page of another app is fine', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: MaterialApp(builder: doubleBack, home: const Text('inner')),
      ),
    );
    expect(find.text('inner'), findsOneWidget);
  });
}
