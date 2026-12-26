# double_back_to_close_app

[![pub package](https://img.shields.io/pub/v/double_back_to_close_app.svg)](https://pub.dev/packages/double_back_to_close_app)
[![ci workflow](https://github.com/hcbpassos/double_back_to_close_app/workflows/CI/badge.svg)](https://github.com/hcbpassos/double_back_to_close_app/actions?workflow=CI)

Keeps people from closing your Flutter app by accident: on Android, the first Back shows a message, and a second one closes the app.

![The first Back shows a message, and the second one closes the app](https://raw.githubusercontent.com/hcbpassos/double_back_to_close_app/master/media/demo.gif)

- **One widget for the whole app.** It works with `Navigator`, and with routers such as `go_router`.
- **Only a Back that would close the app counts.** Pages, drawers, dialogs and your own `PopScope`s use theirs first, with nothing to set up.
- **Any message you like:** a `SnackBar`, a toast or your own widget.
- **Works with Android's predictive back.**

Coming from 2.x? See the [migration guide](https://github.com/hcbpassos/double_back_to_close_app/blob/master/MIGRATION.md).

## Usage

```sh
flutter pub add double_back_to_close_app
```

Put `DoubleBackToCloseApp` in the `builder` of your `MaterialApp` or `MaterialApp.router`, and show the message in `onFirstBack`:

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

That's all. Don't put it inside a page: it has to be above all of them to know whether one uses the Back.

## Options

| Parameter | Default | |
|---|---|---|
| `onFirstBack` | required | Shows the message. It receives a `context` and the `timeout`, which is how long the message should last. |
| `timeout` | 2 seconds | How long the user has for the second Back. With a screen reader on, it's at least 5 seconds, so that there's time to hear the message. |
| `enabled` | `true` | When false, a single Back closes the app. |

If the user opens or closes a page, or leaves the app, between the two presses, the next Back counts as the first again.

## Common cases

### Another kind of message

`onFirstBack` can show anything except a new page or a dialog: the second Back would close those instead of the app.

Its `context` is above your pages, so `Navigator.of(context)` doesn't work there. `ScaffoldMessenger.of(context)` does in a `MaterialApp`, as long as the page has a `Scaffold`. `CupertinoApp` and `WidgetsApp` have no `ScaffoldMessenger`, so show something else there, such as a toast.

### Going back to the first tab

To go to the first tab before closing the app, use Flutter's `PopScope` in the page with the tabs. It gets the Back first:

```dart
PopScope(
  canPop: tab == 0,
  onPopInvokedWithResult: (didPop, _) {
    if (!didPop) setState(() => tab = 0);
  },
  child: ...,
)
```

### Closing with a single Back sometimes

Set `enabled` to false while a single Back should be enough, such as before the user signs in:

```dart
DoubleBackToCloseApp(
  enabled: isSignedIn,
  onFirstBack: ...,
  child: child!,
)
```

## Compatibility

It acts only on Android apps. On other platforms and in browsers it does nothing, so you can leave it in.

It needs Flutter 3.24 or later. The tests run on Flutter 3.24 and on the latest stable release.

## Example

The [example app](https://github.com/hcbpassos/double_back_to_close_app/blob/master/example/lib/main.dart) has a drawer, a dialog, a second page and tabs, to try them all with Back. It needs a newer Flutter than the package does, 3.47 or later. From a checkout of the [repository](https://github.com/hcbpassos/double_back_to_close_app):

```sh
cd example
flutter create --platforms=android .
flutter run
```

## Origin

This package started as [an answer on Stack Overflow](https://stackoverflow.com/a/56344092/6696558).
