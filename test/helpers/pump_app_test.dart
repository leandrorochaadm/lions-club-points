import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_app.dart';

void main() {
  late BuildContext context;

  final screen = Builder(
    builder: (value) {
      context = value;
      return const SizedBox.shrink();
    },
  );

  testWidgets('defaults to light, normal text, motion on', (tester) async {
    await pumpApp(tester, screen, container: ProviderContainer());

    expect(Theme.of(context).brightness, Brightness.light);
    expect(MediaQuery.textScalerOf(context).scale(10), 10);
    expect(MediaQuery.disableAnimationsOf(context), isFalse);
  });

  testWidgets('applies dark brightness', (tester) async {
    await pumpApp(tester, screen, container: ProviderContainer(), brightness: Brightness.dark);

    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.platformBrightnessOf(context), Brightness.dark);
  });

  testWidgets('applies the text scale', (tester) async {
    await pumpApp(tester, screen, container: ProviderContainer(), textScale: 2);

    expect(MediaQuery.textScalerOf(context).scale(10), 20);
  });

  testWidgets('applies reduce motion', (tester) async {
    await pumpApp(tester, screen, container: ProviderContainer(), reduceMotion: true);

    expect(MediaQuery.disableAnimationsOf(context), isTrue);
  });

  testWidgets('applies the platform', (tester) async {
    await pumpApp(tester, screen, container: ProviderContainer(), platform: TargetPlatform.iOS);

    expect(Theme.of(context).platform, TargetPlatform.iOS);
  });

  testWidgets('pumpAppWithRouter applies the same settings', (tester) async {
    await pumpAppWithRouter(tester, screen, container: ProviderContainer(), brightness: Brightness.dark);

    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
