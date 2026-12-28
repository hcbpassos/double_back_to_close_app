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
  void watchSystem(WidgetTester t, {bool resumed = true}) {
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
    if (resumed) {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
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
    // The app is still asked first, in case something opened since.
    expect(handles, true);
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
    await settle(t);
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
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump();
    await closesInTwo(t);
    expect(warned, 2);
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
    await t.pump(const Duration(seconds: 4));
    await back(t);
    expect((warned, closed), (1, 1));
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
  testWidgets('a drawer opened without a touch takes the second Back', (
    t,
  ) async {
    watchSystem(t);
    final s = GlobalKey<ScaffoldState>();
    await t.pumpWidget(
      MaterialApp(
        builder: doubleBack,
        home: Scaffold(key: s, drawer: const Drawer()),
      ),
    );
    await t.pump();
    await back(t);
    s.currentState!.openDrawer();
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await back(t);
    expect((warned, closed), (1, 0));
    await t.pumpAndSettle();
    expect(s.currentState!.isDrawerOpen, false);
    await settle(t);
  });
  testWidgets('a custom timeout', (t) async {
    watchSystem(t);
    await t.pumpWidget(
      MaterialApp(
        builder: (_, child) => DoubleBackToCloseApp(
          timeout: const Duration(seconds: 8),
          onFirstBack: (_, d) {
            warned++;
            given = d;
          },
          child: child!,
        ),
        home: const Scaffold(),
      ),
    );
    await t.pump();
    await back(t);
    expect(given, const Duration(seconds: 8));
    await t.pump(const Duration(seconds: 7));
    await back(t);
    expect((warned, closed), (1, 1));
    await t.pump(const Duration(seconds: 1));
    await back(t);
    expect((warned, closed), (2, 1));
  });
  testWidgets('started before the app is in front', (t) async {
    watchSystem(t, resumed: false);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(handles, true);
    await closesInTwo(t);
  });
  testWidgets('a Back swipe', (t) async {
    watchSystem(t);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pump();
    Future<void> send(String method, [Object? arguments]) =>
        t.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/backgesture',
          const StandardMethodCodec()
              .encodeMethodCall(MethodCall(method, arguments)),
          (_) {},
        );
    Future<void> swipe() async {
      await send('startBackGesture', <String, Object?>{
        'touchOffset': <double>[5, 300],
        'progress': 0.0,
        'swipeEdge': 0,
      });
      await send('commitBackGesture');
      await t.pump();
    }

    await swipe();
    expect((warned, closed), (1, 0));
    await swipe();
    expect((warned, closed), (1, 1));
    await settle(t);
  });
  testWidgets('a replaced router still goes first', (t) async {
    watchSystem(t);
    GoRouter router() => GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => const Scaffold(body: Text('home')),
              routes: [
                GoRoute(
                    path: 'a',
                    builder: (_, __) => const Scaffold(body: Text('a'))),
              ],
            ),
          ],
        );
    await t.pumpWidget(
      MaterialApp.router(routerConfig: router(), builder: doubleBack),
    );
    await t.pumpAndSettle();
    final second = router();
    await t.pumpWidget(
      MaterialApp.router(routerConfig: second, builder: doubleBack),
    );
    await t.pumpAndSettle();
    second.go('/a');
    await t.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect((warned, closed), (0, 0));
    await closesInTwo(t);
  });
  testWidgets('a router that appears later still goes first', (t) async {
    watchSystem(t);
    final ready = ValueNotifier(false);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home')),
          routes: [
            GoRoute(
              path: 'a',
              builder: (_, __) => const Scaffold(body: Text('a')),
            ),
          ],
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => doubleBack(
          context,
          ValueListenableBuilder(
            valueListenable: ready,
            builder: (_, isReady, __) => isReady ? child! : const SizedBox(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    ready.value = true;
    await t.pumpAndSettle();
    router.go('/a');
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect((warned, closed), (0, 0));
    await closesInTwo(t);
  });
  testWidgets('a widget added later that listens for Back goes first', (
    t,
  ) async {
    watchSystem(t);
    final shown = ValueNotifier(false);
    var used = 0;
    await t.pumpWidget(
      MaterialApp(
        builder: doubleBack,
        home: ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, isShown, __) =>
              isShown ? _BackListener(onBack: () => used++) : const Scaffold(),
        ),
      ),
    );
    await t.pump();
    await t.pump();
    shown.value = true;
    await t.pump();
    await back(t);
    await back(t);
    expect((used, warned, closed), (2, 0, 0));
    shown.value = false;
    await t.pump();
    await closesInTwo(t);
    // Also between the two presses.
    await back(t);
    shown.value = true;
    await t.pump();
    await back(t);
    expect((used, warned, closed), (3, 2, 1));
    await settle(t);
  });
  testWidgets('it asks for no frames, and stops when removed', (t) async {
    watchSystem(t);
    await t
        .pumpWidget(MaterialApp(builder: doubleBack, home: const Scaffold()));
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, false);
    final state = t.state(find.byType(DoubleBackToCloseApp));
    await t.pumpWidget(const SizedBox());
    await t.pump();
    // It returns whether it was still there.
    expect(t.binding.removeObserver(state as WidgetsBindingObserver), false);
  });
  testWidgets('going back a page after the first Back starts over', (t) async {
    watchSystem(t);
    late StatefulNavigationShell shell;
    final router = GoRouter(
      initialLocation: '/search/b',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, navigationShell) =>
              Scaffold(body: shell = navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/home', builder: (_, __) => const Text('home')),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/search',
                  builder: (_, __) => const Text('search'),
                  routes: [
                    GoRoute(
                        path: 'b', builder: (_, __) => const Text('search b')),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp.router(routerConfig: router, builder: doubleBack),
    );
    await t.pumpAndSettle();
    shell.goBranch(0);
    await t.pumpAndSettle();
    await back(t);
    expect((warned, closed), (1, 0));
    shell.goBranch(1);
    await t.pump();
    await back(t);
    expect(find.text('search'), findsOneWidget);
    expect((warned, closed), (1, 0));
    await back(t);
    expect((warned, closed), (2, 0));
    await settle(t);
  });
  group('after the first Back, a Navigator with pages', () {
    late StateSetter rebuild;
    late List<String> pages;
    late bool canPop;
    // Its list of pages is new at every build, so it always announces it.
    Future<void> pumpApp(WidgetTester t, {VoidCallback? onFirstBack}) async {
      watchSystem(t);
      pages = ['home'];
      canPop = true;
      await t.pumpWidget(
        MaterialApp(
          builder: (_, child) => DoubleBackToCloseApp(
            onFirstBack: (_, __) {
              warned++;
              onFirstBack?.call();
            },
            child: child!,
          ),
          home: StatefulBuilder(
            builder: (_, setState) {
              rebuild = setState;
              return Navigator(
                pages: [
                  for (final page in pages)
                    MaterialPage<void>(
                      key: ValueKey(page),
                      child: PopScope<Object?>(
                        canPop: canPop,
                        child: Text(page),
                      ),
                    ),
                ],
                onDidRemovePage: (_) {},
              );
            },
          ),
        ),
      );
      await t.pump();
    }

    testWidgets('rebuilt with the same pages, still closes', (t) async {
      await pumpApp(t, onFirstBack: () => rebuild(() {}));
      await closesInTwo(t);
      await closesInTwo(t);
    });
    testWidgets('with another page in place, starts over', (t) async {
      await pumpApp(t);
      await back(t);
      rebuild(() => pages = ['other']);
      await t.pump();
      await closesInTwo(t);
      expect(warned, 2);
    });
    testWidgets('with a page opened and closed, starts over', (t) async {
      await pumpApp(t);
      await back(t);
      rebuild(() => pages = ['home', 'second']);
      await t.pump();
      rebuild(() => pages = ['home']);
      await t.pump();
      await closesInTwo(t);
      expect(warned, 2);
    });
    testWidgets('with a PopScope that changed, starts over', (t) async {
      await pumpApp(t);
      await back(t);
      rebuild(() => canPop = false);
      await t.pump();
      rebuild(() => canPop = true);
      await t.pump();
      await closesInTwo(t);
      expect(warned, 2);
    });
  });
  testWidgets('disabled with a page open, Back still closes the page', (
    t,
  ) async {
    watchSystem(t);
    final n = GlobalKey<NavigatorState>();
    Widget app(Key key, bool enabled) => MaterialApp(
          navigatorKey: n,
          builder: (_, child) => DoubleBackToCloseApp(
            key: key,
            enabled: enabled,
            onFirstBack: (_, __) => warned++,
            child: child!,
          ),
          home: const Text('home'),
        );
    const key = ValueKey(1);
    await t.pumpWidget(app(key, true));
    n.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('second')),
    );
    await t.pumpAndSettle();
    await t.pumpWidget(app(key, false));
    await t.pumpAndSettle();
    await back(t);
    await t.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect((warned, closed), (0, 0));
    await back(t);
    expect((warned, closed), (0, 1));
  });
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

/// Uses every Back, without a [PopScope].
class _BackListener extends StatefulWidget {
  const _BackListener({required this.onBack});

  final VoidCallback onBack;

  @override
  State<_BackListener> createState() => _BackListenerState();
}

class _BackListenerState extends State<_BackListener>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    widget.onBack();
    return true;
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}
