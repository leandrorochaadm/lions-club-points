import 'package:lions_club_points/core/error/failures.dart';

/// Event property keys.
///
/// Constants instead of loose strings, for the same reason as [AppEvent]: the
/// dashboard filters by exact name, and a `screen` spelled `tela` on a single
/// screen is a silent hole in the series.
abstract final class EventProps {
  /// Route pattern currently in view (`/c/:slug/:ano`). Injected by `Telemetry`
  /// itself into every event — no screen fills it in.
  static const String screen = 'screen';

  /// Named step inside a funnel, when the event alone does not say it.
  static const String step = 'step';

  /// Time to complete the task, in milliseconds. Comes from `FunnelTimer`.
  static const String durationMs = 'duration_ms';

  /// Why it failed — the short label from [failureReasonOf].
  static const String reason = 'reason';

  /// How many items were involved (members pasted, attendances marked).
  static const String count = 'count';

  /// Where it came from: [EventSources.public] or [EventSources.signedIn].
  static const String source = 'source';

  /// `production`, `demo` or `development`.
  static const String environment = 'environment';

  /// Club identifier (uuid). **Never the slug, never the tax id.**
  static const String clubId = 'club_id';

  /// How many members were marked present. **How many, never who.**
  static const String attendeeCount = 'attendee_count';

  /// `true` when the participation already existed — editing is a different
  /// funnel from logging a new one, and mixing them makes the median lie.
  static const String editing = 'editing';
}

/// Allowed values for [EventProps.source].
abstract final class EventSources {
  static const String public = 'public';
  static const String signedIn = 'signed_in';
}

/// Translates a [Failure] into the short label carried by `reason`.
///
/// The table is the one from the plan, and it separates three worlds:
///
/// - `unexpected` — a defect, and the number the quality metric is about;
/// - `network` — the secretary's phone out on the street, not our defect;
/// - `expected:<case>` — business rules working. A spike here signals
///   **usability**, not a bug.
///
/// The prefix exists so the dashboard can add up "every expected failure" with
/// a prefix filter, instead of listing ten values.
String failureReasonOf(Failure failure) => switch (failure) {
  UnexpectedFailure() => 'unexpected',
  NetworkFailure() => 'network',
  AuthFailure() => 'login_failed',
  YearClosed() => 'expected:year_closed',
  ClubBlocked() => 'expected:club_blocked',
  PermissionDenied() => 'expected:permission_denied',
  Duplicate() => 'expected:duplicate',
  ValidationFailure() => 'expected:invalid',
  NotFound() => 'expected:not_found',
  NoClubForAccount() => 'expected:no_club',
  AccountTaken() => 'expected:number_taken',
  AccountHasClub() => 'expected:account_has_club',
  InvalidInvite() => 'expected:invalid_invite',
  ActivityTypeLimitReached() => 'expected:type_limit',
  ZipCodeNotFound() => 'expected:zip_code_not_found',
  // Unreachable through the sealed hierarchy: every `Failure` subclass is
  // listed above. The analyzer still asks for it because `FieldFailure` is a
  // mixin on `Failure`, and a mixin application is not part of the sealed set.
  //
  // It is a distinct label, not `unexpected`: a new failure type reaching this
  // line is a catalog that fell behind the domain, and calling it a defect
  // would hide that inside the number the quality metric watches.
  _ => 'unclassified',
};
