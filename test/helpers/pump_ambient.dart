import 'package:flutter_test/flutter_test.dart';

const _frame = Duration(milliseconds: 100);

/// Pumps frames for [total], in place of `pumpAndSettle`.
///
/// Screens with an endless ambient loop (`MeshGradient(animate: true)`) never settle. The default covers route
/// transitions, the error shake, button loading and `Reveal`. It does not wait for real futures: the fakes answer
/// at once.
Future<void> pumpAmbient(WidgetTester tester, {Duration total = const Duration(seconds: 2)}) async {
  for (var elapsed = Duration.zero; elapsed < total; elapsed += _frame) {
    await tester.pump(_frame);
  }
}
