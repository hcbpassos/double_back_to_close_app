## 3.0.2 - 29/12/2026

- Fix the first Back showing the message when a widget added later, without a page change, listens for Back itself with `didPopRoute`: it now gets the Back first ([#34](https://github.com/hcbpassos/double_back_to_close_app/issues/34))

## 3.0.1 - 27/12/2026

- Fix Back never closing the app when a `Navigator` with `pages` is rebuilt after the first Back, such as to show the message ([#32](https://github.com/hcbpassos/double_back_to_close_app/issues/32))

## 3.0.0 - 25/12/2026

The API was designed again. See the [migration guide](https://github.com/hcbpassos/double_back_to_close_app/blob/master/MIGRATION.md).

- **Breaking change.** `DoubleBackToCloseApp` goes around the whole app, in the `builder` of `MaterialApp`, instead of inside a page. Pages, drawers, dialogs and tabs now use a Back before it does ([#20](https://github.com/hcbpassos/double_back_to_close_app/issues/20), [#21](https://github.com/hcbpassos/double_back_to_close_app/issues/21))
- **Breaking change.** `onFirstBack` replaces `snackBar`: show any message you like ([#12](https://github.com/hcbpassos/double_back_to_close_app/issues/12))
- **Breaking change.** Needs Flutter 3.24 or later
- **Breaking change.** The second Back counts for a fixed `timeout`, 2 seconds by default, instead of while the `SnackBar` is visible
- No longer use the deprecated `WillPopScope`, so it works in apps with Android's predictive back ([#23](https://github.com/hcbpassos/double_back_to_close_app/issues/23))
- Give people using a screen reader at least 5 seconds for the second Back
- Add `enabled`, to let a single Back close the app
- No longer act in Android browsers

## 3.0.0-dev.1 - 25/12/2026

- A preview of 3.0.0, with the same changes

## 2.1.0 - 01/12/2021

- Fix app closing if `SnackBar` got dismissed ([see #2](https://github.com/hcbpassos/double_back_to_close_app/issues/2))

## 2.0.1 - 20/12/2020

- Instantly close current `SnackBar` in order to show `DoubleBackToCloseApp`'s `SnackBar`

## 2.0.0 - 16/12/2020

- Migrate to NNBD
- Migrate live tests to `integration_test`

## 1.2.0 - 01/04/2020

- Lower SDK's upper constraint

## 1.1.0 - 01/04/2020

- Lower SDK constraint

## 1.0.0 - 01/04/2020

- Narrow members visibility 
- Throw `FlutterError` instead of `StateError` when there's no `Scaffold` **(may be breaking)** 

## 0.1.2 - 11/10/2019

- Consider route's local-history when showing snack-bar 

## 0.1.1 - 23/08/2019

- Fix `DoubleBackToCloseApp`s child widget not showing in platforms different from Android

## 0.1.0 - 11/08/2019

- Initial release
