import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/tab_switcher.dart';

const _tabs = 3;

Key _tabKey(int index) => ValueKey('tab-$index');

/// A tab with a counter kept in its own state, to show that switching does not rebuild it from scratch.
class _CounterTab extends StatefulWidget {
  const _CounterTab(this.index);

  final int index;

  @override
  State<_CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<_CounterTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    key: _tabKey(widget.index),
    child: TextButton(onPressed: () => setState(() => _count++), child: Text('aba ${widget.index}: $_count')),
  );
}

/// Switcher with [_tabs] tabs; `select` changes the tab on screen.
Future<void Function(int)> _pump(WidgetTester tester, {bool reduceMotion = false}) async {
  late StateSetter setIndex;
  var index = 0;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: MaterialApp(
        theme: LionsTheme.light,
        home: StatefulBuilder(
          builder: (context, setState) {
            setIndex = setState;
            return TabSwitcher(
              currentIndex: index,
              children: [for (var i = 0; i < _tabs; i++) _CounterTab(i)],
            );
          },
        ),
      ),
    ),
  );
  return (int next) => setIndex(() => index = next);
}

/// Product of the opacities of every [FadeTransition] above the tab: what the user sees of it.
double _visible(WidgetTester tester, int index) => tester
    .widgetList<FadeTransition>(
      find.ancestor(of: find.byKey(_tabKey(index), skipOffstage: false), matching: find.byType(FadeTransition)),
    )
    .fold(1, (value, fade) => value * fade.opacity.value);

bool _onstage(int index) => find.byKey(_tabKey(index)).evaluate().isNotEmpty;

void main() {
  group('TabSwitcher', () {
    // The screen never shows the empty background: one of the two tabs stays solid during the change
    testWidgets('should keep one of the two tabs solid while cross-fading', (tester) async {
      final select = await _pump(tester);

      select(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(_onstage(0), isTrue);
      expect(_onstage(2), isTrue);
      expect(_visible(tester, 0), 1);
      expect(_visible(tester, 2), inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(_onstage(0), isFalse);
      expect(_visible(tester, 2), 1);
    });

    // Going to a tab below in the stack fades the old one out over it
    testWidgets('should fade the old tab out when it is drawn on top', (tester) async {
      final select = await _pump(tester);
      select(2);
      await tester.pumpAndSettle();

      select(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(_visible(tester, 1), 1);
      expect(_visible(tester, 2), inExclusiveRange(0, 1));
    });

    // Each tab keeps its state: the counter of the first tab survives a round trip
    testWidgets('should keep the state of a tab off screen', (tester) async {
      final select = await _pump(tester);
      await tester.tap(find.text('aba 0: 0'));
      await tester.pump();

      select(1);
      await tester.pumpAndSettle();
      select(0);
      await tester.pumpAndSettle();

      expect(find.text('aba 0: 1'), findsOneWidget);
    });

    // Only the tab on screen takes taps, also during the change
    testWidgets('should not let the leaving tab take taps', (tester) async {
      final select = await _pump(tester);
      select(1);
      await tester.pump();

      expect(
        find
            .ancestor(of: find.byKey(_tabKey(0)), matching: find.byType(IgnorePointer))
            .evaluate()
            .map(
              (element) => (element.widget as IgnorePointer).ignoring,
            ),
        contains(true),
      );
    });

    // Under reduce motion the new tab shows at once
    testWidgets('should switch at once under reduce motion', (tester) async {
      final select = await _pump(tester, reduceMotion: true);

      select(1);
      await tester.pump();

      expect(_onstage(0), isFalse);
      expect(_visible(tester, 1), 1);
    });
  });
}
