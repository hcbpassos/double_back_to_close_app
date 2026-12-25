# double_back_to_close_app

[![pub package](https://img.shields.io/pub/v/double_back_to_close_app.svg)](https://pub.dartlang.org/packages/double_back_to_close_app)
[![ci workflow](https://github.com/hcbpassos/double_back_to_close_app/workflows/CI/badge.svg)](https://github.com/hcbpassos/double_back_to_close_app/actions?workflow=CI)
[![style: effective dart](https://img.shields.io/badge/style-effective_dart-40c4ff.svg)](https://github.com/tenhobi/effective_dart)

Makes Android's Back button close a Flutter app only when it's pressed twice.

![Demo](media/demo.gif)

## Usage

This is the README of the 3.0 preview. To install it: `flutter pub add double_back_to_close_app:^3.0.0-dev.1`. For 2.1.0, see [its page](https://pub.dev/packages/double_back_to_close_app/versions/2.1.0).

Put `DoubleBackToCloseApp` once, around the whole app, in the `builder` of your `MaterialApp`:

```dart
import 'package:double_back_to_close_app/double_back_to_close_app.dart';
// Or package:material_ui/material_ui.dart, if your app uses that package.
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    builder: (context, child) => DoubleBackToCloseApp(
      onFirstBack: (context, timeout) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Press back again to close'),
            duration: timeout,
          ),
        ),
      child: child!,
    ),
    home: const Scaffold(body: Center(child: Text('Home'))),
  ),
);
```

It works the same with `MaterialApp.router` (such as `go_router`). It also works with `CupertinoApp` and `WidgetsApp`, which have no `ScaffoldMessenger`: show another kind of message there.

Coming from 2.x? See the [migration guide](https://github.com/hcbpassos/double_back_to_close_app/blob/master/MIGRATION.md).

## What it does

- **It only acts on a Back that would close the app.** Going back a page, closing a drawer or a dialog, and your own `PopScope`s come first, with nothing to set up.
- **The first Back calls `onFirstBack`,** where you show the message: a `SnackBar`, a toast or anything else that isn't a new page or a dialog.
- **A second Back within `timeout` closes the app.** It's 2 seconds by default, and at least 5 for people using a screen reader.
- **Opening or closing a page, or leaving the app, in between starts over.**
- **Only on Android,** and not in a browser. Elsewhere it does nothing.

To let a single Back close the app, for example on a sign-in page, set `enabled` to false.

## Tabs

To make Back go to the first tab before closing the app, use Flutter's `PopScope` in the page with the tabs:

```dart
PopScope(
  canPop: tab == 0,
  onPopInvokedWithResult: (didPop, _) {
    if (!didPop) setState(() => tab = 0);
  },
  child: ...,
)
```

## Compatibility

Flutter 3.24 or later. The tests run on Flutter 3.24 and on the latest stable release.

## Motivation 

I've implemented such solution when I answered [this question](https://stackoverflow.com/a/56344092/6696558) in Stack Overflow,
 and since this feature seems to be implemented very often, I decided to extract it in a lightweight library. 
