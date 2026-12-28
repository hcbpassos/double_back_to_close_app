import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Makes Android's Back button close the app only when it's pressed twice.
///
/// Put it once, around the whole app, in the `builder` of `MaterialApp`,
/// `CupertinoApp` or `WidgetsApp`:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => DoubleBackToCloseApp(
///     onFirstBack: (context, timeout) => ScaffoldMessenger.of(context)
///       ..hideCurrentSnackBar()
///       ..showSnackBar(SnackBar(
///         content: const Text('Press back again to close'),
///         duration: timeout,
///       )),
///     child: child!,
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// `CupertinoApp` and `WidgetsApp` have no `ScaffoldMessenger`: show another
/// kind of message there.
///
/// It only acts on a Back that nothing else in the app uses, one that would
/// close the app. Going back a page, closing a drawer or a dialog, and the
/// app's own [PopScope]s all come first.
///
/// The first Back calls [onFirstBack], and a second one within [timeout]
/// closes the app. Opening or closing a page, or leaving the app, in between
/// starts over.
///
/// It does nothing on other platforms, nor in a browser.
class DoubleBackToCloseApp extends StatefulWidget {
  /// Creates a widget that closes the app only when Back is pressed twice.
  const DoubleBackToCloseApp({
    super.key,
    required this.onFirstBack,
    this.timeout = const Duration(seconds: 2),
    this.enabled = true,
    required this.child,
  });

  /// Called on the first Back, to tell the user to press it again.
  ///
  /// Show anything that isn't a new page or a dialog, such as a `SnackBar`: the
  /// second Back would close those instead of the app.
  ///
  /// The message should last for `timeout`, which is how long the second Back
  /// has: [DoubleBackToCloseApp.timeout], or longer with a screen reader.
  ///
  /// The `context` is above the app's navigator, so `Navigator.of(context)`
  /// doesn't work with it.
  final void Function(BuildContext context, Duration timeout) onFirstBack;

  /// How long after the first Back a second one closes the app.
  ///
  /// It's at least 5 seconds when [MediaQueryData.accessibleNavigation] is on,
  /// since a screen reader has to read the message first.
  final Duration timeout;

  /// Whether closing the app takes two presses.
  ///
  /// When false, a single Back closes it, as if this widget weren't there.
  final bool enabled;

  /// The app: the `child` that its `builder` receives.
  final Widget child;

  @override
  State<DoubleBackToCloseApp> createState() => _DoubleBackToCloseAppState();
}

/// A page, and what it does with a Back, which its [PopScope]s can change.
typedef _OpenPage = (Route<Object?> route, RoutePopDisposition onBack);

class _DoubleBackToCloseAppState extends State<DoubleBackToCloseApp>
    with WidgetsBindingObserver {
  static const _minAccessibleTimeout = Duration(seconds: 5);

  /// Runs from the first Back until a second one no longer closes the app.
  Timer? _timer;

  /// What was open at the first Back.
  List<_OpenPage>? _pagesAtFirstBack;

  bool get _isActive =>
      widget.enabled &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    assert(_debugCheckIsAboveNavigator());
    _goLastAfterEveryFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isActive) _tellSystem();
    });
  }

  @override
  void didUpdateWidget(DoubleBackToCloseApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) {
      _cancelTimer();
      WidgetsBinding.instance.addPostFrameCallback((_) => _tellSystem());
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Keeps this the last one asked about a Back, until it's disposed.
  ///
  /// Observers are asked in the order they were added, and any frame can build
  /// a widget, such as a router, that adds its own. This only waits for frames:
  /// it doesn't ask for them.
  void _goLastAfterEveryFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_isActive) {
        WidgetsBinding.instance
          ..removeObserver(this)
          ..addObserver(this);
      }
      _goLastAfterEveryFrame();
    });
  }

  /// Called when nothing in the app used a Back. Returning false closes the
  /// app.
  @override
  Future<bool> didPopRoute() async {
    if (!mounted || !_isActive || _timer != null) return false;

    final isAccessible =
        MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
    final timeout = isAccessible && widget.timeout < _minAccessibleTimeout
        ? _minAccessibleTimeout
        : widget.timeout;

    _timer = Timer(timeout, _cancelTimer);
    _pagesAtFirstBack = _findOpenPages();
    widget.onFirstBack(context, timeout);
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The second Back may only send the app to the background, still running.
    if (state == AppLifecycleState.hidden) _cancelTimer();
    // Flutter drops what it's told before the app is in front.
    if (state == AppLifecycleState.resumed && _isActive) _tellSystem();
  }

  bool _onNavigationNotification(NavigationNotification notification) {
    if (!_isActive) return false;
    // A navigator also announces a new list of the same pages, as when it's
    // rebuilt to show the message.
    if (_timer != null && !listEquals(_findOpenPages(), _pagesAtFirstBack)) {
      _cancelTimer();
    }
    _tellSystem();
    return true;
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
    _pagesAtFirstBack = null;
  }

  /// The page in front in each navigator of the app, tabs' ones included.
  List<_OpenPage> _findOpenPages() {
    final pages = <_OpenPage>[];
    void visit(Element element) {
      if (element is StatefulElement && element.state is NavigatorState) {
        // The only way to see a navigator's routes: true means nothing pops.
        (element.state as NavigatorState).popUntil((route) {
          pages.add((route, route.popDisposition));
          return true;
        });
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return pages;
  }

  /// Tells Android to ask the app about the next Back, whoever uses it.
  ///
  /// Even the second one, which Android could take by itself: something that
  /// uses a Back may have opened since the first, and not everything announces
  /// it. A drawer doesn't.
  void _tellSystem() {
    if (!mounted) return;
    const NavigationNotification(canHandlePop: true).dispatch(context);
  }

  bool _debugCheckIsAboveNavigator() {
    context.visitAncestorElements((element) {
      if (element.widget is Navigator) {
        throw FlutterError.fromParts([
          ErrorSummary('DoubleBackToCloseApp is inside a page.'),
          ErrorDescription(
            'It has to be around the whole app, above its Navigator, to know '
            'whether anything else uses a Back.',
          ),
          ErrorHint(
            'Move it to the builder of your MaterialApp, CupertinoApp or '
            'WidgetsApp:\n'
            '  builder: (context, child) => DoubleBackToCloseApp(\n'
            '    onFirstBack: ...,\n'
            '    child: child!,\n'
            '  ),',
          ),
        ]);
      }
      // Past the app's own widget is another app, whose pages don't matter.
      return element.widget is! WidgetsApp;
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<NavigationNotification>(
      onNotification: _onNavigationNotification,
      child: widget.child,
    );
  }
}
