import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing;

import 'screen_guard.dart';

typedef _Settings = ({Brightness brightness, TargetPlatform platform, double scaledTen, bool reduceMotion});

void main() {
  testWidgets('applies the three device settings and passes on a well-behaved screen', (tester) async {
    final seen = <_Settings>[];

    await expectScreenGuards(tester, build: () => _GoodScreen(seen), container: ProviderContainer.new);

    expect(
      seen,
      containsAll(<_Settings>[
        (brightness: Brightness.dark, platform: TargetPlatform.android, scaledTen: 20, reduceMotion: false),
        (brightness: Brightness.light, platform: TargetPlatform.iOS, scaledTen: 20, reduceMotion: false),
        (brightness: Brightness.light, platform: TargetPlatform.android, scaledTen: 10, reduceMotion: true),
      ]),
    );
  });

  testWidgets('uses a fixed pump for screens with an ambient loop', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const _AmbientLoopScreen(),
      container: ProviderContainer.new,
      hasAmbientLoop: true,
    );
  });

  testWidgets('fails when the screen overflows at 200% text', (tester) async {
    await expectLater(
      () => expectScreenGuards(tester, build: () => const _OverflowScreen(), container: ProviderContainer.new),
      throwsA(isA<TestFailure>().having((failure) => failure.message, 'message', contains('dark + 200% text'))),
    );
  });

  testWidgets('fails when something animates with reduce motion on', (tester) async {
    await expectLater(
      () => expectScreenGuards(
        tester,
        build: () => const _AlwaysAnimatingScreen(),
        container: ProviderContainer.new,
        hasAmbientLoop: true,
      ),
      throwsA(isA<TestFailure>().having((failure) => failure.message, 'message', contains('nothing may animate'))),
    );
  });
}

class _GoodScreen extends StatelessWidget {
  const _GoodScreen(this.seen);

  final List<_Settings> seen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    seen.add((
      brightness: theme.brightness,
      platform: theme.platform,
      scaledTen: MediaQuery.textScalerOf(context).scale(10),
      reduceMotion: MediaQuery.disableAnimationsOf(context),
    ));
    return Scaffold(
      body: ListView.builder(
        itemCount: 40,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Text('Linha $index', style: theme.textTheme.bodyLarge),
        ),
      ),
    );
  }
}

class _AmbientLoopScreen extends StatefulWidget {
  const _AmbientLoopScreen();

  @override
  State<_AmbientLoopScreen> createState() => _AmbientLoopScreenState();
}

class _AmbientLoopScreenState extends State<_AmbientLoopScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  bool get _ignoresReduceMotion => false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ignoresReduceMotion || !MediaQuery.disableAnimationsOf(context)) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FadeTransition(
      opacity: _controller,
      child: Text('Ao vivo', style: Theme.of(context).textTheme.bodyLarge),
    ),
  );
}

class _AlwaysAnimatingScreen extends _AmbientLoopScreen {
  const _AlwaysAnimatingScreen();

  @override
  State<_AmbientLoopScreen> createState() => _AlwaysAnimatingScreenState();
}

class _AlwaysAnimatingScreenState extends _AmbientLoopScreenState {
  @override
  bool get _ignoresReduceMotion => true;
}

class _OverflowScreen extends StatelessWidget {
  const _OverflowScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SizedBox(
      width: 360,
      child: Row(
        children: [Text('Um texto longo que não cabe na linha', style: Theme.of(context).textTheme.bodyLarge)],
      ),
    ),
  );
}
