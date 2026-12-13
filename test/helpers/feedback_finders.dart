import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show AppMotion;

/// The toast opened by `showAppToast` (any type). The package widget is private, so it is found by the public key of
/// the `Dismissible` that only the toast uses.
Finder get toastFinder => find.byKey(const ValueKey('app-toast'));

/// The dialog opened by `showAppConfirmDialog`. Matched by the private type name because the public Material
/// (or Cupertino) dialog it builds is also used by other dialogs of the app.
Finder get confirmDialogFinder => find.byWidgetPredicate((widget) => widget.runtimeType.toString() == '_ConfirmDialog');

Finder inToast(Finder matching) => find.descendant(of: toastFinder, matching: matching);

Finder inConfirmDialog(Finder matching) => find.descendant(of: confirmDialogFinder, matching: matching);

/// Holds the confirm button of a `HoldToConfirm` until it fills.
Future<void> holdToConfirm(WidgetTester tester, Finder finder) async {
  final gesture = await tester.startGesture(tester.getCenter(finder));
  await tester.pump(); // first frame of the fill: the ticker starts counting here
  await tester.pump(const AppMotion().hold + const Duration(milliseconds: 100));
  await gesture.up();
  await tester.pump();
}
