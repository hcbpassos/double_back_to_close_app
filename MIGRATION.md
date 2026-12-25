# Migrating from 2.x to 3.0

Move `DoubleBackToCloseApp` from your home page to the `builder` of your `MaterialApp`, and show the `SnackBar` yourself.

Before:

```dart
MaterialApp(
  home: Scaffold(
    body: DoubleBackToCloseApp(
      snackBar: const SnackBar(content: Text('Tap back again to leave')),
      child: const Home(),
    ),
  ),
)
```

After:

```dart
MaterialApp(
  builder: (context, child) => DoubleBackToCloseApp(
    onFirstBack: (context, timeout) => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Tap back again to leave'),
        duration: timeout,
      )),
    child: child!,
  ),
  home: const Scaffold(body: Home()),
)
```

## What changes

- **It covers the whole app,** not just one page. Where a single Back should close the app, set `enabled` to false.
- **Whatever else uses a Back comes first,** such as a drawer or a `PopScope`. Remove any code you had to make them work together.
- **The second Back has a fixed time,** `timeout`, 2 seconds by default. In 2.x it had as long as the `SnackBar` was visible, usually 4 seconds.
- **It needs Flutter 3.24 or later.**
