import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/observability/funnel_timer.dart';

/// Stopwatch that only moves when the test says so.
///
/// It is injected through [FunnelTimer]'s constructor — and not through the
/// Riverpod container — because `nowProvider` is a cached value rather than a
/// clock, and a duration read from it would always come out as zero.
class _FakeStopwatch implements Stopwatch {
  _FakeStopwatch(this._elapsed);

  final List<Duration> _elapsed;
  Duration _startedAt = Duration.zero;
  Duration _stoppedAt = Duration.zero;
  bool _running = false;

  Duration get _now => _elapsed.first;

  @override
  void start() {
    _startedAt = _now;
    _running = true;
  }

  @override
  void stop() {
    _stoppedAt = _now;
    _running = false;
  }

  @override
  Duration get elapsed => (_running ? _now : _stoppedAt) - _startedAt;

  @override
  int get elapsedMilliseconds => elapsed.inMilliseconds;

  @override
  int get elapsedMicroseconds => elapsed.inMicroseconds;

  @override
  int get elapsedTicks => elapsed.inMicroseconds;

  @override
  int get frequency => 1000000;

  @override
  bool get isRunning => _running;

  @override
  void reset() {
    _startedAt = _now;
    _stoppedAt = _now;
  }
}

void main() {
  /// Shared clock: every stopwatch handed to the timer reads from this list.
  late List<Duration> now;

  FunnelTimer build() => FunnelTimer(clock: () => _FakeStopwatch(now));

  void advance(Duration step) => now[0] = now.first + step;

  setUp(() => now = [Duration.zero]);

  group('FunnelTimer', () {
    test('measures the elapsed time between start and stop', () {
      final timer = build();

      timer.start(FunnelTimer.participation);
      advance(const Duration(seconds: 41, milliseconds: 200));

      expect(timer.stop(FunnelTimer.participation), 41200);
    });

    test('a key that never started returns null instead of throwing', () {
      final timer = build();

      // Reaching the final event through a path that skipped the start — a
      // direct link into the edit screen — must not take the screen down.
      expect(timer.stop(FunnelTimer.participation), isNull);
    });

    test('stopping twice returns null the second time', () {
      final timer = build();
      timer.start(FunnelTimer.clubSignup);

      expect(timer.stop(FunnelTimer.clubSignup), isNotNull);
      expect(timer.stop(FunnelTimer.clubSignup), isNull);
    });

    test('restarting the same key starts over', () {
      final timer = build();

      timer.start(FunnelTimer.participation);
      advance(const Duration(seconds: 30));
      // A user back at the top of the form is starting over.
      timer.start(FunnelTimer.participation);
      advance(const Duration(seconds: 5));

      expect(timer.stop(FunnelTimer.participation), 5000);
    });

    test('cancel drops the key without measuring', () {
      final timer = build();
      timer.start(FunnelTimer.participation);

      timer.cancel(FunnelTimer.participation);

      expect(timer.stop(FunnelTimer.participation), isNull);
    });

    test('the two keys are counted apart', () {
      final timer = build();

      timer.start(FunnelTimer.participation);
      advance(const Duration(seconds: 10));
      timer.start(FunnelTimer.clubSignup);
      advance(const Duration(seconds: 4));

      expect(timer.stop(FunnelTimer.participation), 14000);
      expect(timer.stop(FunnelTimer.clubSignup), 4000);
    });
  });
}
