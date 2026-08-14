/// In-memory stopwatch per key, feeding the `duration_ms` property.
///
/// **It owns its clock, injectable through the constructor** — and not
/// `nowProvider`, which is a cached value rather than a clock: two reads inside
/// the same live scope return the same instant, and the `duration_ms` of funnel
/// B — the one number in this plan that compares against the "before" — would
/// come out as zero.
class FunnelTimer {
  FunnelTimer({Stopwatch Function()? clock}) : _clock = clock ?? Stopwatch.new;

  /// Key for the participation-logging funnel.
  static const String participation = 'participation';

  /// Key for the club sign-up funnel.
  static const String clubSignup = 'club_signup';

  final Stopwatch Function() _clock;
  final Map<String, Stopwatch> _running = {};

  /// Starts counting. Restarting the same key resets it — a user back at the
  /// top of the form is starting over, and that is what we want to measure.
  void start(String key) => _running[key] = _clock()..start();

  /// Stops and returns the elapsed time in milliseconds.
  ///
  /// Returns `null` for a key that never started, instead of throwing: the
  /// final event can be reached through a path that skipped the start (a direct
  /// link into the edit screen), and telemetry never takes a screen down.
  int? stop(String key) {
    final watch = _running.remove(key);
    if (watch == null) return null;
    watch.stop();
    return watch.elapsedMilliseconds;
  }

  /// Drops it without measuring — the user abandoned the task.
  void cancel(String key) => _running.remove(key);
}
