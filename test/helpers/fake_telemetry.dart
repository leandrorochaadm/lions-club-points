import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// One recorded call to [Telemetry.track].
typedef RecordedEvent = ({AppEvent event, Map<String, Object?> props});

/// Telemetry that keeps what it received, for the instrumentation tests to
/// read.
///
/// **Opt-in.** It does not go through `pump_app.dart`, which has no override
/// list — the container comes ready from the test —, and it does not need to:
/// with no DSN and no posthog-js loaded, `telemetryProvider` already returns
/// `NoopTelemetry`, so "no test touches the network" holds without any
/// override. This class is for the tests that need to **read** what was
/// emitted.
class FakeTelemetry extends BaseTelemetry {
  final List<RecordedEvent> events = [];
  final List<String> screens = [];
  final List<Map<String, Object?>> screenProps = [];
  final List<Object> errors = [];
  final List<({String? userId, String? clubId})> identities = [];

  /// The events of one kind, in the order they were emitted.
  List<RecordedEvent> of(AppEvent event) => events.where((recorded) => recorded.event == event).toList();

  /// How many times [event] was emitted — the shape most assertions want.
  int countOf(AppEvent event) => of(event).length;

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) =>
      events.add((event: event, props: withScreen(props)));

  @override
  void captureError(Object error, StackTrace? stack) => errors.add(error);

  @override
  void identify(String? userId, {String? clubId}) => identities.add((userId: userId, clubId: clubId));

  @override
  void onScreen(String routePattern, Map<String, Object?> props) {
    screens.add(routePattern);
    screenProps.add(props);
  }
}
